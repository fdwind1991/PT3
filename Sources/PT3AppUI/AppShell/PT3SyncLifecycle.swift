#if canImport(SwiftUI)
import SupabaseSyncKit

public protocol PT3SyncLifecycleHandling: Sendable {
    func registerBackgroundTasks() -> BackgroundSyncRegistrationStatus
    func recoverOnAppLaunch() async
    func recoverOnAppResume() async
    func prepareForAppBackground() async
    func handleAuthChanged() async
    func handleConsentChanged() async
}

public struct PT3NoOpSyncLifecycleHandler: PT3SyncLifecycleHandling {
    public init() {}

    public func registerBackgroundTasks() -> BackgroundSyncRegistrationStatus {
        .unavailable
    }

    public func recoverOnAppLaunch() async {}

    public func recoverOnAppResume() async {}

    public func prepareForAppBackground() async {}

    public func handleAuthChanged() async {}

    public func handleConsentChanged() async {}
}

public struct PT3RuntimeSyncLifecycleHandler: PT3SyncLifecycleHandling {
    private let sessionStore: SupabaseSessionStore
    private let consentStore: SyncConsentStateStore
    private let recoveryService: SyncRecoveryService
    private let orchestrator: SyncOrchestrator
    private let backgroundScheduler: any BackgroundSyncScheduling

    public init(
        sessionStore: SupabaseSessionStore,
        consentStore: SyncConsentStateStore,
        recoveryService: SyncRecoveryService,
        orchestrator: SyncOrchestrator,
        backgroundScheduler: any BackgroundSyncScheduling
    ) {
        self.sessionStore = sessionStore
        self.consentStore = consentStore
        self.recoveryService = recoveryService
        self.orchestrator = orchestrator
        self.backgroundScheduler = backgroundScheduler
    }

    public func registerBackgroundTasks() -> BackgroundSyncRegistrationStatus {
        backgroundScheduler.registerLaunchHandlers { reason in
            let result = await orchestrator.drainQueueNow(reason: reason)
            _ = await orchestrator.scheduleBackgroundSyncIfNeeded()
            return result.blockedReason == nil
        }
    }

    public func recoverOnAppLaunch() async {
        _ = await sessionStore.restoreSession()
        _ = await consentStore.restoreConsentState()
        let recovery = await recoveryService.recoverOnLaunch()
        guard recovery.pendingCount > 0 else { return }
        _ = await orchestrator.handleAppLaunch()
    }

    public func recoverOnAppResume() async {
        _ = await sessionStore.restoreSession()
        _ = await consentStore.restoreConsentState()
        _ = await orchestrator.syncDueRetries()
        let recovery = await recoveryService.recoverOnResume()
        guard recovery.pendingCount > 0 else { return }
        _ = await orchestrator.handleAppResume()
    }

    public func prepareForAppBackground() async {
        _ = await orchestrator.scheduleBackgroundSyncIfNeeded()
    }

    public func handleAuthChanged() async {
        _ = await orchestrator.handleAuthChanged()
    }

    public func handleConsentChanged() async {
        _ = await orchestrator.handleConsentChanged()
    }
}
#endif
