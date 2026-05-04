import Foundation
import PT3Core

public enum SyncDrainReason: String, Codable, Equatable, Sendable {
    case appLaunch
    case appResume
    case userAction
    case backgroundRefresh
    case networkAvailable
    case authChanged
    case consentChanged
    case retry
}

public struct SyncOrchestratorResult: Equatable, Sendable {
    public var reason: SyncDrainReason
    public var attemptedRemoteSync: Bool
    public var processedItemCount: Int
    public var blockedReason: String?

    public init(reason: SyncDrainReason, attemptedRemoteSync: Bool, processedItemCount: Int, blockedReason: String? = nil) {
        self.reason = reason
        self.attemptedRemoteSync = attemptedRemoteSync
        self.processedItemCount = processedItemCount
        self.blockedReason = blockedReason
    }
}

public struct SyncOrchestrator: Sendable {
    private let queueRepository: any LocalSyncQueueRepository
    private let queueService: SyncQueueService
    private let syncService: SupabaseSyncService
    private let authProvider: any SupabaseAuthStateProviding
    private let consentProvider: @Sendable () async -> SyncConsentState
    private let syncEnabledProvider: @Sendable () async -> Bool
    private let networkProvider: any NetworkReachabilityProviding
    private let backgroundScheduler: any BackgroundSyncScheduling
    private let batchRunStore: (any SyncBatchRunStore)?
    private let errorLogStore: (any SyncErrorLogStore)?
    private let batchService: WorkoutBatchSyncService

    public init(
        queueRepository: any LocalSyncQueueRepository,
        queueService: SyncQueueService,
        syncService: SupabaseSyncService,
        authProvider: any SupabaseAuthStateProviding,
        consentProvider: @escaping @Sendable () async -> SyncConsentState,
        syncEnabledProvider: @escaping @Sendable () async -> Bool,
        networkProvider: any NetworkReachabilityProviding = StaticNetworkReachabilityProvider(),
        backgroundScheduler: any BackgroundSyncScheduling = NoOpBackgroundSyncScheduler(),
        batchRunStore: (any SyncBatchRunStore)? = nil,
        errorLogStore: (any SyncErrorLogStore)? = nil,
        batchService: WorkoutBatchSyncService
    ) {
        self.queueRepository = queueRepository
        self.queueService = queueService
        self.syncService = syncService
        self.authProvider = authProvider
        self.consentProvider = consentProvider
        self.syncEnabledProvider = syncEnabledProvider
        self.networkProvider = networkProvider
        self.backgroundScheduler = backgroundScheduler
        self.batchRunStore = batchRunStore
        self.errorLogStore = errorLogStore
        self.batchService = batchService
    }

    @discardableResult
    public func drainQueueNow(reason: SyncDrainReason, now: Date = Date()) async -> SyncOrchestratorResult {
        guard await syncEnabledProvider() else {
            await markEligibleItemsBlockedByConfig(now: now)
            return SyncOrchestratorResult(reason: reason, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Sync config disabled or missing.")
        }

        let authState = await authProvider.currentAuthState()
        guard authState.userId != nil else {
            await markEligibleItemsBlockedByAuth(authState: authState, now: now)
            return SyncOrchestratorResult(reason: reason, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Authentication required.")
        }

        let network = await networkProvider.currentState()
        guard network != .unavailable else {
            return SyncOrchestratorResult(reason: reason, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Network unavailable.")
        }

        let consent = await consentProvider()
        let results = await syncService.flushPending(consent: consent, now: now)
        return SyncOrchestratorResult(reason: reason, attemptedRemoteSync: true, processedItemCount: results.count)
    }

    @discardableResult
    public func syncWorkoutBatch(sessionClientId: EntityID, route: WorkoutBatchSyncRoute = .edgeFunction, now: Date = Date()) async -> SyncOrchestratorResult {
        guard await syncEnabledProvider() else {
            await markEligibleItemsBlockedByConfig(now: now)
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Sync config disabled or missing.")
        }

        let authState = await authProvider.currentAuthState()
        guard let userId = authState.userId else {
            await markEligibleItemsBlockedByAuth(authState: authState, now: now)
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Authentication required.")
        }

        let consent = await consentProvider()
        guard consent.workoutSyncEnabled else {
            await markConsentBlockedWorkoutItems(sessionClientId: sessionClientId, now: now)
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Workout sync is disabled.")
        }

        guard await networkProvider.currentState() != .unavailable else {
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "Network unavailable.")
        }

        let items = await queueService.batchableWorkoutItems(sessionClientId: sessionClientId, now: now)
        guard !items.isEmpty else {
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: false, processedItemCount: 0, blockedReason: "No batchable workout items.")
        }

        for item in items {
            await queueService.markInFlight(item, now: now)
        }

        do {
            let payload = try batchService.buildBatchPayload(from: items, sessionClientId: sessionClientId, sentAt: now)
            let run = LocalSyncBatchRun(
                userId: userId,
                batchId: payload.batchId,
                idempotencyKey: payload.idempotencyKey,
                entityCount: 1 + payload.exercises.count + payload.sets.count,
                sessionCount: 1,
                exerciseCount: payload.exercises.count,
                setCount: payload.sets.count,
                startedAt: now,
                createdAt: now,
                updatedAt: now
            )
            let storedRun = await batchRunStore?.createBatchRun(run) ?? run
            await batchRunStore?.markProcessing(id: storedRun.id, startedAt: now)

            let response = try await batchService.syncWorkoutBatch(payload: payload, authState: authState, consent: consent, route: route)
            await batchService.handleBatchResponse(response, queueItems: items, queueService: queueService, now: now)

            if response.isSuccessful {
                await batchRunStore?.markSucceeded(id: storedRun.id, finishedAt: now, responseHash: response.status.rawValue)
            } else {
                let code = response.errors.first?.code ?? "batch_failed"
                await batchRunStore?.markFailed(id: storedRun.id, finishedAt: now, errorCode: code, errorMessage: response.errors.first?.message, retryable: response.isRetryableFailure)
                await recordError(userId: userId, batchId: payload.batchId, scope: response.isRetryableFailure ? .network : .validation, code: code, message: response.errors.first?.message, retryable: response.isRetryableFailure, now: now)
            }

            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: true, processedItemCount: items.count)
        } catch SupabaseSyncError.unauthenticated, SupabaseSyncError.tokenExpired {
            for item in items {
                await queueService.markBlockedByAuth(item, reason: "Authentication required.", now: now)
            }
            await recordError(userId: userId, batchId: nil, scope: .auth, code: "auth_required", message: "Authentication required.", retryable: true, now: now)
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: false, processedItemCount: items.count, blockedReason: "Authentication required.")
        } catch SupabaseSyncError.remoteValidationFailed(let reason) {
            await queueService.markNonRetryableFailed(items, reason: reason, now: now)
            await recordError(userId: userId, batchId: nil, scope: .validation, code: reason, message: reason, retryable: false, now: now)
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: true, processedItemCount: items.count, blockedReason: reason)
        } catch {
            await queueService.markFailed(items, error: error, now: now)
            await recordError(userId: userId, batchId: nil, scope: .network, code: "retryable_sync_error", message: String(describing: error), retryable: true, now: now)
            return SyncOrchestratorResult(reason: .userAction, attemptedRemoteSync: true, processedItemCount: items.count, blockedReason: String(describing: error))
        }
    }

    @discardableResult
    public func syncDueRetries(now: Date = Date(), limit: Int = 50) async -> SyncOrchestratorResult {
        let due = await queueRepository.dueRetryItems(now: now, limit: limit)
        guard !due.isEmpty else {
            return SyncOrchestratorResult(reason: .retry, attemptedRemoteSync: false, processedItemCount: 0)
        }
        for var item in due {
            item.status = .pending
            item.nextAttemptAt = now
            item.updatedAt = now
            await queueRepository.upsert(item)
        }
        return await drainQueueNow(reason: .retry, now: now)
    }

    public func scheduleBackgroundSyncIfNeeded(now: Date = Date()) async -> BackgroundSyncScheduleStatus {
        let pendingCount = await queueRepository.pending(now: now).count
        let context = BackgroundSyncContext(
            pendingWorkCount: pendingCount,
            syncEnabled: await syncEnabledProvider(),
            authState: await authProvider.currentAuthState()
        )
        return await backgroundScheduler.scheduleIfNeeded(context: context, earliestBeginDate: now.addingTimeInterval(15 * 60))
    }

    public func pauseSync() async {
        await backgroundScheduler.cancelAll()
    }

    @discardableResult public func resumeSync(now: Date = Date()) async -> SyncOrchestratorResult {
        await drainQueueNow(reason: .appResume, now: now)
    }

    @discardableResult public func handleAuthChanged(now: Date = Date()) async -> SyncOrchestratorResult {
        await reenableEligibleBlockedItems(now: now)
        return await drainQueueNow(reason: .authChanged, now: now)
    }

    @discardableResult public func handleConsentChanged(now: Date = Date()) async -> SyncOrchestratorResult {
        await reenableEligibleBlockedItems(now: now)
        return await drainQueueNow(reason: .consentChanged, now: now)
    }

    @discardableResult public func handleNetworkAvailable(now: Date = Date()) async -> SyncOrchestratorResult {
        await syncDueRetries(now: now)
    }

    @discardableResult public func handleAppLaunch(now: Date = Date()) async -> SyncOrchestratorResult {
        await drainQueueNow(reason: .appLaunch, now: now)
    }

    @discardableResult public func handleAppResume(now: Date = Date()) async -> SyncOrchestratorResult {
        await drainQueueNow(reason: .appResume, now: now)
    }

    private func markEligibleItemsBlockedByConfig(now: Date) async {
        let items = await queueRepository.pending(now: now)
        for item in items {
            await queueService.markBlockedByConfig(item, reason: "Sync config disabled or missing.", now: now)
        }
    }

    private func markEligibleItemsBlockedByAuth(authState: AuthSyncState, now: Date) async {
        let items = await queueRepository.pending(now: now)
        for item in items {
            await queueService.markBlockedByAuth(item, reason: blockedAuthReason(authState), now: now)
        }
    }

    private func markConsentBlockedWorkoutItems(sessionClientId: EntityID, now: Date) async {
        let items = await queueService.batchableWorkoutItems(sessionClientId: sessionClientId, now: now)
        for item in items {
            await queueService.markBlockedByConsent(item, reason: "Workout sync is disabled.", now: now)
        }
    }

    private func reenableEligibleBlockedItems(now: Date) async {
        let consent = await consentProvider()
        let auth = await authProvider.currentAuthState()
        let syncEnabled = await syncEnabledProvider()
        let consentService = SyncConsentService()
        let items = await queueRepository.allItems()

        for item in items where item.status == .blockedByAuth || item.status == .blockedByConsent || item.status == .blockedByConfig {
            guard syncEnabled else { continue }
            guard auth.userId != nil else { continue }
            guard consentService.decision(for: item, consent: consent).allowed else { continue }
            await queueService.markPending(item, now: now)
        }
    }

    private func blockedAuthReason(_ authState: AuthSyncState) -> String {
        switch authState {
        case .tokenExpired: return "Supabase token expired."
        case .syncDisabled, .offlineOnly: return "Remote sync is disabled."
        case .restoring: return "Supabase session is restoring."
        case .error(let message): return message
        case .unauthenticated: return "Supabase user is not authenticated."
        case .authenticated: return ""
        }
    }

    private func recordError(userId: EntityID?, batchId: EntityID?, scope: SyncErrorScope, code: String?, message: String?, retryable: Bool, now: Date) async {
        await errorLogStore?.recordError(LocalSyncErrorLog(
            userId: userId,
            batchId: batchId,
            errorScope: scope,
            errorCode: code,
            errorMessage: message,
            retryable: retryable,
            createdAt: now
        ))
    }
}
