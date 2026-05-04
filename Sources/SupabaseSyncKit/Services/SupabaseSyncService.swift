import Foundation
import PT3Core

public struct SupabaseSyncService: Sendable {
    private let queueService: SyncQueueService
    private let remoteRepository: any RemoteSyncRepository
    private let authProvider: any SupabaseAuthStateProviding
    private let consentService: SyncConsentService
    private let mappingStore: (any RemoteEntityMappingStore)?

    public init(
        queueService: SyncQueueService,
        remoteRepository: any RemoteSyncRepository,
        authProvider: any SupabaseAuthStateProviding,
        consentService: SyncConsentService = SyncConsentService(),
        mappingStore: (any RemoteEntityMappingStore)? = nil
    ) {
        self.queueService = queueService
        self.remoteRepository = remoteRepository
        self.authProvider = authProvider
        self.consentService = consentService
        self.mappingStore = mappingStore
    }

    @discardableResult
    public func flushPending(consent: SyncConsentState, now: Date = Date()) async -> [SyncQueueMutationResult] {
        let authState = await authProvider.currentAuthState()
        let pending = await queueService.pendingItems(now: now)
        guard !pending.isEmpty else { return [] }

        var ready: [SyncQueueItem] = []
        var results: [SyncQueueMutationResult] = []

        for item in pending {
            let decision = consentService.decision(for: item, consent: consent)
            guard decision.allowed else {
                await queueService.markBlockedByConsent(item, reason: decision.reason ?? "Sync consent required.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: decision.reason))
                continue
            }

            switch authState {
            case .authenticated:
                ready.append(item)
            case .tokenExpired:
                await queueService.markBlockedByAuth(item, reason: "Supabase token expired.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase token expired."))
            case .unauthenticated:
                await queueService.markBlockedByAuth(item, reason: "Supabase user is not authenticated.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase user is not authenticated."))
            case .offlineOnly, .syncDisabled:
                await queueService.markBlockedByConfig(item, reason: "Remote sync is disabled.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Remote sync is disabled."))
            case .restoring:
                await queueService.markBlockedByAuth(item, reason: "Supabase session is restoring.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase session is restoring."))
            case .error(let message):
                await queueService.markBlockedByAuth(item, reason: message, now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: message))
            }
        }

        guard !ready.isEmpty else { return results }

        for item in ready {
            await queueService.markInFlight(item, now: now)
        }

        do {
            let result = try await remoteRepository.upsertQueueItems(ready, authState: authState)
            let accepted = Set(result.acceptedIdempotencyKeys)
            for item in ready {
                if accepted.isEmpty || accepted.contains(item.idempotencyKey) {
                    await queueService.markSucceeded(item, now: result.serverTime)
                    results.append(SyncQueueMutationResult(item: item))
                }
            }
        } catch {
            for item in ready {
                await queueService.markFailed(item, error: error, now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: String(describing: error)))
            }
        }

        return results
    }

    @discardableResult
    public func flushWorkoutBatch(
        for session: WorkoutSession,
        consent: SyncConsentState,
        route: WorkoutBatchSyncRoute = .edgeFunction,
        now: Date = Date()
    ) async -> [SyncQueueMutationResult] {
        let authState = await authProvider.currentAuthState()
        let batchItems = await queueService.batchableWorkoutItems(for: session, now: now)
        guard !batchItems.isEmpty else { return [] }

        var results: [SyncQueueMutationResult] = []
        var readyItems: [SyncQueueItem] = []
        for item in batchItems {
            let decision = consentService.decision(for: item, consent: consent)
            guard decision.allowed else {
                await queueService.markBlockedByConsent(item, reason: decision.reason ?? "Sync consent required.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: decision.reason))
                continue
            }
            readyItems.append(item)
        }
        guard !readyItems.isEmpty else { return results }

        switch authState {
        case .authenticated:
            break
        case .tokenExpired:
            for item in readyItems {
                await queueService.markBlockedByAuth(item, reason: "Supabase token expired.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase token expired."))
            }
            return results
        case .unauthenticated:
            for item in readyItems {
                await queueService.markBlockedByAuth(item, reason: "Supabase user is not authenticated.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase user is not authenticated."))
            }
            return results
        case .offlineOnly, .syncDisabled:
            for item in readyItems {
                await queueService.markBlockedByConfig(item, reason: "Remote sync is disabled.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Remote sync is disabled."))
            }
            return results
        case .restoring:
            for item in readyItems {
                await queueService.markBlockedByAuth(item, reason: "Supabase session is restoring.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase session is restoring."))
            }
            return results
        case .error(let message):
            for item in readyItems {
                await queueService.markBlockedByAuth(item, reason: message, now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: message))
            }
            return results
        }

        for item in readyItems {
            await queueService.markInFlight(item, now: now)
        }

        let batchService = WorkoutBatchSyncService(remoteRepository: remoteRepository, mappingStore: mappingStore)
        do {
            let payload = batchService.buildBatchPayload(session: session)
            let response = try await batchService.syncWorkoutBatch(payload: payload, authState: authState, consent: consent, route: route)
            await batchService.handleBatchResponse(response, queueItems: readyItems, queueService: queueService, now: now)
            results.append(contentsOf: readyItems.map { SyncQueueMutationResult(item: $0) })
        } catch SupabaseSyncError.unauthenticated, SupabaseSyncError.tokenExpired {
            for item in readyItems {
                await queueService.markBlockedByAuth(item, reason: "Supabase user is not authenticated.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase user is not authenticated."))
            }
        } catch SupabaseSyncError.remoteValidationFailed(let reason) {
            await queueService.markNonRetryableFailed(readyItems, reason: reason, now: now)
            results.append(contentsOf: readyItems.map { SyncQueueMutationResult(item: $0, blockedReason: reason) })
        } catch {
            await queueService.markFailed(readyItems, error: error, now: now)
            results.append(contentsOf: readyItems.map { SyncQueueMutationResult(item: $0, blockedReason: String(describing: error)) })
        }

        return results
    }
}
