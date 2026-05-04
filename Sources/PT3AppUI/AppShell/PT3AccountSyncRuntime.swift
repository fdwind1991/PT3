#if canImport(SwiftUI)
import Foundation
import SupabaseSyncKit

public struct PT3AccountSyncRuntimeState: Equatable, Sendable {
    public var syncAvailable: Bool
    public var authState: SafeAuthSyncStatus
    public var consent: SyncConsentState
    public var status: SyncStatusSnapshot?

    public init(
        syncAvailable: Bool,
        authState: SafeAuthSyncStatus,
        consent: SyncConsentState,
        status: SyncStatusSnapshot? = nil
    ) {
        self.syncAvailable = syncAvailable
        self.authState = authState
        self.consent = consent
        self.status = status
    }

    public var isAuthenticated: Bool {
        authState == .authenticated
    }
}

public protocol PT3AccountSyncManaging: Sendable {
    func loadState() async -> PT3AccountSyncRuntimeState
    func signIn(email: String, password: String) async throws -> PT3AccountSyncRuntimeState
    func signOut() async -> PT3AccountSyncRuntimeState
    func setWorkoutSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState
    func setHealthKitDerivedSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState
    func setPersonalizationCloudSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState
}

public struct PT3NoOpAccountSyncManager: PT3AccountSyncManaging {
    public init() {}

    public func loadState() async -> PT3AccountSyncRuntimeState {
        PT3AccountSyncRuntimeState(syncAvailable: false, authState: .syncDisabled, consent: .privacyFirstDefault)
    }

    public func signIn(email: String, password: String) async throws -> PT3AccountSyncRuntimeState {
        throw AccountSyncRuntimeError.syncUnavailable
    }

    public func signOut() async -> PT3AccountSyncRuntimeState {
        await loadState()
    }

    public func setWorkoutSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        await loadState()
    }

    public func setHealthKitDerivedSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        await loadState()
    }

    public func setPersonalizationCloudSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        await loadState()
    }
}

public enum AccountSyncRuntimeError: Error, Equatable, Sendable {
    case syncUnavailable
}

public struct PT3AccountSyncManager: PT3AccountSyncManaging {
    private let syncAvailableProvider: @Sendable () async -> Bool
    private let authService: SupabaseAuthService
    private let sessionStore: SupabaseSessionStore
    private let consentStore: SyncConsentStateStore
    private let statusProvider: any SyncStatusProviding
    private let lifecycleHandler: any PT3SyncLifecycleHandling
    private let orchestrator: SyncOrchestrator

    public init(
        syncAvailableProvider: @escaping @Sendable () async -> Bool,
        authService: SupabaseAuthService,
        sessionStore: SupabaseSessionStore,
        consentStore: SyncConsentStateStore,
        statusProvider: any SyncStatusProviding,
        lifecycleHandler: any PT3SyncLifecycleHandling,
        orchestrator: SyncOrchestrator
    ) {
        self.syncAvailableProvider = syncAvailableProvider
        self.authService = authService
        self.sessionStore = sessionStore
        self.consentStore = consentStore
        self.statusProvider = statusProvider
        self.lifecycleHandler = lifecycleHandler
        self.orchestrator = orchestrator
    }

    public func loadState() async -> PT3AccountSyncRuntimeState {
        _ = await sessionStore.restoreSession()
        _ = await consentStore.restoreConsentState()
        return await makeState()
    }

    public func signIn(email: String, password: String) async throws -> PT3AccountSyncRuntimeState {
        guard await syncAvailableProvider() else {
            throw AccountSyncRuntimeError.syncUnavailable
        }
        _ = try await authService.signInWithEmail(email, password: password)
        await lifecycleHandler.handleAuthChanged()
        return await makeState()
    }

    public func signOut() async -> PT3AccountSyncRuntimeState {
        await authService.signOut()
        await orchestrator.pauseSync()
        await lifecycleHandler.handleAuthChanged()
        return await makeState()
    }

    public func setWorkoutSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        await consentStore.updateConsentState { state in
            state.workoutSyncEnabled = enabled
        }
        await lifecycleHandler.handleConsentChanged()
        return await makeState()
    }

    public func setHealthKitDerivedSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        await consentStore.updateConsentState { state in
            state.healthKitDerivedSyncEnabled = enabled
        }
        await lifecycleHandler.handleConsentChanged()
        return await makeState()
    }

    public func setPersonalizationCloudSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        await consentStore.updateConsentState { state in
            state.personalizationCloudSyncEnabled = enabled
        }
        await lifecycleHandler.handleConsentChanged()
        return await makeState()
    }

    private func makeState() async -> PT3AccountSyncRuntimeState {
        let auth = await authService.currentAuthState()
        return PT3AccountSyncRuntimeState(
            syncAvailable: await syncAvailableProvider(),
            authState: SafeAuthSyncStatus(authState: auth),
            consent: await consentStore.currentConsentState(),
            status: await statusProvider.snapshot(now: Date())
        )
    }
}
#endif
