#if canImport(SwiftUI)
import Foundation
import PT3Core
import PT3HealthKitIntegration
import SupabaseSyncKit

#if canImport(SwiftData)
import SwiftData
#endif

public enum PT3AppMode: String, Codable, Equatable, Sendable {
    case preview
    case simulator
    case production

    public static var current: PT3AppMode {
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            return .preview
        }
        #if targetEnvironment(simulator)
        return .simulator
        #else
        return .production
        #endif
    }
}

public struct PT3RuntimeEnvironment: Sendable {
    public let appMode: PT3AppMode
    public let supabaseConfig: SupabaseClientConfiguration
    public let sessionStore: SupabaseSessionStore
    public let authService: any SupabaseAuthStateProviding
    public let syncConsentStore: SyncConsentStateStore
    public let syncQueueRepository: any LocalSyncQueueRepository
    public let remoteMappingStore: any RemoteEntityMappingStore
    public let syncBatchRunStore: any SyncBatchRunStore
    public let syncErrorLogStore: any SyncErrorLogStore
    public let syncOrchestrator: SyncOrchestrator
    public let backgroundSyncScheduler: any BackgroundSyncScheduling
    public let syncStatusProvider: any SyncStatusProviding
    public let accountSyncManager: any PT3AccountSyncManaging
    public let profileHealthKitImporter: any HealthKitProfileImporting
    public let syncLifecycleHandler: any PT3SyncLifecycleHandling
    public let workoutLoggingService: WorkoutLoggingService

    public init(
        appMode: PT3AppMode,
        supabaseConfig: SupabaseClientConfiguration,
        sessionStore: SupabaseSessionStore,
        authService: any SupabaseAuthStateProviding,
        syncConsentStore: SyncConsentStateStore,
        syncQueueRepository: any LocalSyncQueueRepository,
        remoteMappingStore: any RemoteEntityMappingStore,
        syncBatchRunStore: any SyncBatchRunStore,
        syncErrorLogStore: any SyncErrorLogStore,
        syncOrchestrator: SyncOrchestrator,
        backgroundSyncScheduler: any BackgroundSyncScheduling,
        syncStatusProvider: any SyncStatusProviding,
        accountSyncManager: any PT3AccountSyncManaging,
        profileHealthKitImporter: any HealthKitProfileImporting,
        syncLifecycleHandler: any PT3SyncLifecycleHandling,
        workoutLoggingService: WorkoutLoggingService
    ) {
        self.appMode = appMode
        self.supabaseConfig = supabaseConfig
        self.sessionStore = sessionStore
        self.authService = authService
        self.syncConsentStore = syncConsentStore
        self.syncQueueRepository = syncQueueRepository
        self.remoteMappingStore = remoteMappingStore
        self.syncBatchRunStore = syncBatchRunStore
        self.syncErrorLogStore = syncErrorLogStore
        self.syncOrchestrator = syncOrchestrator
        self.backgroundSyncScheduler = backgroundSyncScheduler
        self.syncStatusProvider = syncStatusProvider
        self.accountSyncManager = accountSyncManager
        self.profileHealthKitImporter = profileHealthKitImporter
        self.syncLifecycleHandler = syncLifecycleHandler
        self.workoutLoggingService = workoutLoggingService
    }

    public static func makeDefault(
        appMode: PT3AppMode = .current,
        bundleInfo: [String: Any] = Bundle.main.infoDictionary ?? [:],
        processEnvironment: [String: String] = ProcessInfo.processInfo.environment,
        initialConsent: SyncConsentState = .privacyFirstDefault,
        inMemorySyncStore: Bool = false
    ) -> PT3RuntimeEnvironment {
        let config = SupabaseConfigProvider(bundleInfo: bundleInfo, processEnvironment: processEnvironment).configuration()
        let consentStorage: (any SyncConsentStateStorage)? = inMemorySyncStore ? InMemorySyncConsentStateStorage(state: initialConsent) : UserDefaultsSyncConsentStateStorage()
        let consentStore = SyncConsentStateStore(initialState: initialConsent, storage: consentStorage)
        let sessionStore = SupabaseSessionStore.makeDefault(configuration: config)
        return makeRuntime(
            appMode: appMode,
            config: config,
            sessionStore: sessionStore,
            consentStore: consentStore,
            inMemorySyncStore: inMemorySyncStore
        )
    }

    public static func makePreview() -> PT3RuntimeEnvironment {
        makeDefault(appMode: .preview, bundleInfo: [:], processEnvironment: [:], inMemorySyncStore: true)
    }

    @MainActor
    public func makeAppEnvironment(seed: ExerciseLibrarySeed = ExerciseSeedData.makeSeed()) -> PT3AppEnvironment {
        PT3AppEnvironment(
            seed: seed,
            syncLifecycleHandler: syncLifecycleHandler,
            syncStatusProvider: syncStatusProvider,
            accountSyncManager: accountSyncManager,
            profileHealthKitImporter: profileHealthKitImporter,
            loggingService: workoutLoggingService
        )
    }

    @discardableResult
    public func registerBackgroundTasks() -> BackgroundSyncRegistrationStatus {
        syncLifecycleHandler.registerBackgroundTasks()
    }

    private static func makeRuntime(
        appMode: PT3AppMode,
        config: SupabaseClientConfiguration,
        sessionStore: SupabaseSessionStore,
        consentStore: SyncConsentStateStore,
        inMemorySyncStore: Bool
    ) -> PT3RuntimeEnvironment {
        let stores = makeStores(inMemorySyncStore: inMemorySyncStore)
        let queueService = SyncQueueService(repository: stores.queueRepository)
        let client = SupabaseClientFactory().createClient(configuration: config)
        let remoteRepository = SupabaseRemoteSyncRepository(client: client)
        let authService = SupabaseAuthService(
            sessionStore: sessionStore,
            emailAuthClient: SupabaseRESTEmailAuthClient(configuration: config)
        )
        let consentProvider: @Sendable () async -> SyncConsentState = {
            await consentStore.currentConsentState()
        }
        let syncEnabledProvider: @Sendable () async -> Bool = {
            config.syncEnabled
        }
        let syncService = SupabaseSyncService(
            queueService: queueService,
            remoteRepository: remoteRepository,
            authProvider: authService,
            mappingStore: stores.remoteMappingStore
        )
        let batchService = WorkoutBatchSyncService(
            remoteRepository: remoteRepository,
            mappingStore: stores.remoteMappingStore
        )
        let scheduler = makeBackgroundScheduler(appMode: appMode)
        let orchestrator = SyncOrchestrator(
            queueRepository: stores.queueRepository,
            queueService: queueService,
            syncService: syncService,
            authProvider: authService,
            consentProvider: consentProvider,
            syncEnabledProvider: syncEnabledProvider,
            backgroundScheduler: scheduler.scheduler,
            batchRunStore: stores.syncBatchRunStore,
            errorLogStore: stores.syncErrorLogStore,
            batchService: batchService
        )
        let recovery = SyncRecoveryService(
            queueRepository: stores.queueRepository,
            authProvider: authService,
            consentProvider: consentProvider,
            syncEnabledProvider: syncEnabledProvider,
            backgroundScheduler: scheduler.scheduler
        )
        let lifecycle = PT3RuntimeSyncLifecycleHandler(
            sessionStore: sessionStore,
            consentStore: consentStore,
            recoveryService: recovery,
            orchestrator: orchestrator,
            backgroundScheduler: scheduler.scheduler
        )
        let statusProvider = SyncStatusProvider(
            queueRepository: stores.queueRepository,
            batchRunStore: stores.syncBatchRunStore,
            errorLogStore: stores.syncErrorLogStore,
            authProvider: authService,
            syncEnabledProvider: syncEnabledProvider,
            backgroundSchedulingAvailableProvider: { scheduler.isAvailable }
        )
        let accountSyncManager = PT3AccountSyncManager(
            syncAvailableProvider: syncEnabledProvider,
            authService: authService,
            sessionStore: sessionStore,
            consentStore: consentStore,
            statusProvider: statusProvider,
            lifecycleHandler: lifecycle,
            orchestrator: orchestrator
        )
        let observer = SyncQueueWorkoutObserver(
            queueService: queueService,
            consentProvider: consentProvider,
            authStateProvider: {
                await authService.currentAuthState()
            }
        )
        let loggingService = WorkoutLoggingService(observers: [observer])

        return PT3RuntimeEnvironment(
            appMode: appMode,
            supabaseConfig: config,
            sessionStore: sessionStore,
            authService: authService,
            syncConsentStore: consentStore,
            syncQueueRepository: stores.queueRepository,
            remoteMappingStore: stores.remoteMappingStore,
            syncBatchRunStore: stores.syncBatchRunStore,
            syncErrorLogStore: stores.syncErrorLogStore,
            syncOrchestrator: orchestrator,
            backgroundSyncScheduler: scheduler.scheduler,
            syncStatusProvider: statusProvider,
            accountSyncManager: accountSyncManager,
            profileHealthKitImporter: HealthKitProfileImportService(),
            syncLifecycleHandler: lifecycle,
            workoutLoggingService: loggingService
        )
    }

    private static func makeStores(inMemorySyncStore: Bool) -> RuntimeStores {
        #if canImport(SwiftData)
        if let container = try? SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: inMemorySyncStore) {
            return RuntimeStores(
                queueRepository: SwiftDataLocalSyncQueueRepository(container: container),
                remoteMappingStore: SwiftDataRemoteEntityMappingStore(container: container),
                syncBatchRunStore: SwiftDataSyncBatchRunStore(container: container),
                syncErrorLogStore: SwiftDataSyncErrorLogStore(container: container)
            )
        }
        #endif
        return RuntimeStores(
            queueRepository: InMemoryLocalSyncQueueRepository(),
            remoteMappingStore: InMemoryRemoteEntityMappingStore(),
            syncBatchRunStore: InMemorySyncBatchRunStore(),
            syncErrorLogStore: InMemorySyncErrorLogStore()
        )
    }

    private static func makeBackgroundScheduler(appMode: PT3AppMode) -> (scheduler: any BackgroundSyncScheduling, isAvailable: Bool) {
        guard appMode != .preview else {
            return (NoOpBackgroundSyncScheduler(), false)
        }
        #if os(iOS) && canImport(BackgroundTasks)
        return (IOSBackgroundSyncScheduler(), true)
        #else
        return (NoOpBackgroundSyncScheduler(), false)
        #endif
    }
}

private struct RuntimeStores {
    var queueRepository: any LocalSyncQueueRepository
    var remoteMappingStore: any RemoteEntityMappingStore
    var syncBatchRunStore: any SyncBatchRunStore
    var syncErrorLogStore: any SyncErrorLogStore
}
#endif
