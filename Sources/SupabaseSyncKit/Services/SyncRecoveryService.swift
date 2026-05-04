import Foundation

public struct SyncRecoveryResult: Equatable, Sendable {
    public var resetInFlightCount: Int
    public var coalescedDuplicateCount: Int
    public var pendingCount: Int
    public var shouldRunForegroundSync: Bool
    public var backgroundScheduleStatus: BackgroundSyncScheduleStatus

    public init(
        resetInFlightCount: Int,
        coalescedDuplicateCount: Int,
        pendingCount: Int,
        shouldRunForegroundSync: Bool,
        backgroundScheduleStatus: BackgroundSyncScheduleStatus
    ) {
        self.resetInFlightCount = resetInFlightCount
        self.coalescedDuplicateCount = coalescedDuplicateCount
        self.pendingCount = pendingCount
        self.shouldRunForegroundSync = shouldRunForegroundSync
        self.backgroundScheduleStatus = backgroundScheduleStatus
    }
}

public struct SyncRecoveryService: Sendable {
    private let queueRepository: any LocalSyncQueueRepository
    private let authProvider: any SupabaseAuthStateProviding
    private let consentProvider: @Sendable () async -> SyncConsentState
    private let syncEnabledProvider: @Sendable () async -> Bool
    private let backgroundScheduler: any BackgroundSyncScheduling
    private let staleInFlightAge: TimeInterval

    public init(
        queueRepository: any LocalSyncQueueRepository,
        authProvider: any SupabaseAuthStateProviding,
        consentProvider: @escaping @Sendable () async -> SyncConsentState,
        syncEnabledProvider: @escaping @Sendable () async -> Bool,
        backgroundScheduler: any BackgroundSyncScheduling = NoOpBackgroundSyncScheduler(),
        staleInFlightAge: TimeInterval = 5 * 60
    ) {
        self.queueRepository = queueRepository
        self.authProvider = authProvider
        self.consentProvider = consentProvider
        self.syncEnabledProvider = syncEnabledProvider
        self.backgroundScheduler = backgroundScheduler
        self.staleInFlightAge = staleInFlightAge
    }

    public func recoverOnLaunch(now: Date = Date()) async -> SyncRecoveryResult {
        await recover(now: now)
    }

    public func recoverOnResume(now: Date = Date()) async -> SyncRecoveryResult {
        await recover(now: now)
    }

    private func recover(now: Date) async -> SyncRecoveryResult {
        let reset = await queueRepository.resetInFlightOnLaunch(
            staleBefore: now.addingTimeInterval(-staleInFlightAge),
            now: now
        )
        let coalesced = await queueRepository.coalesceDuplicateItems()
        let pending = await queueRepository.pending(now: now)
        let auth = await authProvider.currentAuthState()
        let syncEnabled = await syncEnabledProvider()
        let consent = await consentProvider()
        let consentService = SyncConsentService()
        let eligiblePending = pending.filter { consentService.decision(for: $0, consent: consent).allowed }
        let shouldForegroundSync = syncEnabled && auth.userId != nil && !eligiblePending.isEmpty
        let scheduleStatus = await backgroundScheduler.scheduleIfNeeded(
            context: BackgroundSyncContext(
                pendingWorkCount: eligiblePending.count,
                syncEnabled: syncEnabled,
                authState: auth
            ),
            earliestBeginDate: now.addingTimeInterval(15 * 60)
        )

        return SyncRecoveryResult(
            resetInFlightCount: reset,
            coalescedDuplicateCount: coalesced,
            pendingCount: pending.count,
            shouldRunForegroundSync: shouldForegroundSync,
            backgroundScheduleStatus: scheduleStatus
        )
    }
}
