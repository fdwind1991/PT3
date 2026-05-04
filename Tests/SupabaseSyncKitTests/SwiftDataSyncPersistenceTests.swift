import XCTest
import PT3Core
@testable import SupabaseSyncKit

#if canImport(SwiftData)
import SwiftData

final class SwiftDataSyncPersistenceTests: XCTestCase {
    func testSwiftDataQueuePersistsItemAcrossRepositoryReinit() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let firstRepository = SwiftDataLocalSyncQueueRepository(container: container)
        let item = makeQueueItem(entityClientId: "set-1")

        await firstRepository.upsert(item)

        let recreatedRepository = SwiftDataLocalSyncQueueRepository(container: container)
        let stored = await recreatedRepository.item(id: item.id)

        XCTAssertEqual(stored?.entityClientId, "set-1")
        XCTAssertEqual(stored?.status, .pending)
    }

    func testSwiftDataQueueStatusTransitionsAndDueRetry() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let repository = SwiftDataLocalSyncQueueRepository(container: container)
        let configuration = SupabaseSyncConfiguration(maxAttempts: 3, baseRetryDelaySeconds: 10, maxRetryDelaySeconds: 60)
        let queue = SyncQueueService(
            repository: repository,
            retryScheduler: SyncRetryScheduler(configuration: configuration),
            configuration: configuration
        )
        let now = Date(timeIntervalSince1970: 1_000)
        let item = makeQueueItem(createdAt: now)
        await repository.upsert(item)

        await queue.markFailed(item, error: SupabaseSyncError.networkUnavailable, now: now)
        let failedItem = await repository.item(id: item.id)
        let failed = try XCTUnwrap(failedItem)
        XCTAssertEqual(failed.status, .waitingForRetry)
        XCTAssertEqual(failed.attemptCount, 1)
        XCTAssertEqual(failed.nextAttemptAt, now.addingTimeInterval(10))
        let immediateRetries = await repository.dueRetryItems(now: now, limit: 10)
        let dueRetries = await repository.dueRetryItems(now: now.addingTimeInterval(11), limit: 10)
        XCTAssertTrue(immediateRetries.isEmpty)
        XCTAssertEqual(dueRetries.count, 1)

        await queue.markSucceeded(failed, now: now.addingTimeInterval(20))
        let succeededItem = await repository.item(id: item.id)
        let succeeded = try XCTUnwrap(succeededItem)
        XCTAssertEqual(succeeded.status, .succeeded)
        XCTAssertEqual(succeeded.completedAt, now.addingTimeInterval(20))
    }

    func testSwiftDataQueueCoalescesDuplicateIdempotencyKey() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let repository = SwiftDataLocalSyncQueueRepository(container: container)
        let old = makeQueueItem(id: "old", entityClientId: "set-1", createdAt: Date(timeIntervalSince1970: 1))
        var newer = makeQueueItem(id: "new", entityClientId: "set-1", createdAt: Date(timeIntervalSince1970: 2))
        newer.updatedAt = Date(timeIntervalSince1970: 3)

        await repository.upsert(old)
        await repository.upsert(newer)

        let items = await repository.allItems()
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.id, "new")
    }

    func testBlockedItemsAreExcludedFromPending() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let now = Date(timeIntervalSince1970: 1_000)
        await repository.upsert(makeQueueItem(id: "auth", entityClientId: "set-auth", status: .blockedByAuth, createdAt: now))
        await repository.upsert(makeQueueItem(id: "config", entityClientId: "set-config", status: .blockedByConfig, createdAt: now))
        await repository.upsert(makeQueueItem(id: "pending", entityClientId: "set-pending", status: .pending, createdAt: now))

        let pending = await repository.pending(now: now)

        XCTAssertEqual(pending.map(\.id), ["pending"])
    }

    func testSwiftDataRemoteEntityMappingPersistsAndUpdates() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let store = SwiftDataRemoteEntityMappingStore(container: container)
        let mapping = RemoteEntityMapping(entityType: "workoutSet", clientGeneratedId: "set-1", remoteId: "remote-1")

        await store.upsert([mapping], userId: "user-1", batchId: "batch-1", now: Date(timeIntervalSince1970: 1))
        await store.upsert([RemoteEntityMapping(entityType: "workoutSet", clientGeneratedId: "set-1", remoteId: "remote-1b")], userId: "user-1", batchId: "batch-2", now: Date(timeIntervalSince1970: 2))

        let recreated = SwiftDataRemoteEntityMappingStore(container: container)
        let stored = await recreated.mapping(userId: "user-1", entityType: "workoutSet", clientGeneratedId: "set-1")
        let batchMappings = await recreated.mappings(userId: "user-1", batchId: "batch-2")

        XCTAssertEqual(stored?.remoteId, "remote-1b")
        XCTAssertEqual(batchMappings.count, 1)
    }

    func testSwiftDataBatchRunAndErrorLogPersist() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let runs = SwiftDataSyncBatchRunStore(container: container)
        let errors = SwiftDataSyncErrorLogStore(container: container)
        let now = Date(timeIntervalSince1970: 1_000)
        let run = LocalSyncBatchRun(userId: "user-1", batchId: "batch-1", idempotencyKey: "key-1", startedAt: now, createdAt: now, updatedAt: now)

        _ = await runs.createBatchRun(run)
        await runs.markSucceeded(id: run.id, finishedAt: now.addingTimeInterval(2), responseHash: "ok")
        await errors.recordError(LocalSyncErrorLog(userId: "user-1", batchId: "batch-1", errorScope: .network, errorCode: "timeout", retryable: true, createdAt: now))

        let storedRunValue = await runs.findByIdempotencyKey("key-1", userId: "user-1")
        let storedRun = try XCTUnwrap(storedRunValue)
        let recentErrors = await errors.recentErrors(userId: "user-1", limit: 10)

        XCTAssertEqual(storedRun.status, .succeeded)
        XCTAssertEqual(storedRun.durationMs, 2_000)
        XCTAssertEqual(recentErrors.first?.errorCode, "timeout")
    }

    func testRecoveryServiceResetsStaleInFlightAndPlansForegroundSync() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let now = Date(timeIntervalSince1970: 1_000)
        var item = makeQueueItem(status: .inFlight, createdAt: now.addingTimeInterval(-600))
        item.updatedAt = now.addingTimeInterval(-600)
        await repository.upsert(item)
        let auth = SupabaseAuthService(initialState: .authenticated(userId: "user-1", accessToken: "token"))
        let scheduler = RecordingBackgroundSyncScheduler()
        let recovery = SyncRecoveryService(
            queueRepository: repository,
            authProvider: auth,
            consentProvider: { SyncConsentState(workoutSyncEnabled: true) },
            syncEnabledProvider: { true },
            backgroundScheduler: scheduler,
            staleInFlightAge: 300
        )

        let result = await recovery.recoverOnLaunch(now: now)

        XCTAssertEqual(result.resetInFlightCount, 1)
        XCTAssertTrue(result.shouldRunForegroundSync)
        XCTAssertEqual(result.backgroundScheduleStatus, .scheduled)
        let recoveredItem = await repository.item(id: item.id)
        XCTAssertEqual(recoveredItem?.status, .pending)
    }

    func testBackgroundSchedulerSkipsWhenDisabledOrUnauthenticated() async {
        let scheduler = NoOpBackgroundSyncScheduler()
        let disabled = await scheduler.scheduleIfNeeded(
            context: BackgroundSyncContext(pendingWorkCount: 1, syncEnabled: false, authState: .authenticated(userId: "user-1", accessToken: "token")),
            earliestBeginDate: nil
        )
        let unauthenticated = await scheduler.scheduleIfNeeded(
            context: BackgroundSyncContext(pendingWorkCount: 1, syncEnabled: true, authState: .unauthenticated),
            earliestBeginDate: nil
        )

        XCTAssertEqual(disabled, .skippedSyncDisabled)
        XCTAssertEqual(unauthenticated, .skippedUnauthenticated)
    }

    func testOrchestratorSuccessfulBatchPersistsMappingsAndMarksSucceeded() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let repository = SwiftDataLocalSyncQueueRepository(container: container)
        let queue = SyncQueueService(repository: repository)
        let mappingStore = SwiftDataRemoteEntityMappingStore(container: container)
        let remote = RecordingProductionRemoteRepository()
        let auth = SupabaseAuthService(initialState: .authenticated(userId: "user-1", accessToken: "token"))
        let syncService = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth, mappingStore: mappingStore)
        let batchService = WorkoutBatchSyncService(remoteRepository: remote, mappingStore: mappingStore)
        let orchestrator = makeOrchestrator(repository: repository, queue: queue, syncService: syncService, auth: auth, batchService: batchService)
        let session = makeWorkoutSession()
        let consent = SyncConsentState(workoutSyncEnabled: true)
        try await enqueueWorkout(session, queue: queue, consent: consent)

        let result = await orchestrator.syncWorkoutBatch(sessionClientId: session.syncMetadata.clientGeneratedId, now: Date().addingTimeInterval(10))

        let items = await repository.allItems()
        let mapping = await mappingStore.mapping(userId: "user-1", entityType: "workoutSession", clientGeneratedId: "session-client-1")
        XCTAssertTrue(result.attemptedRemoteSync)
        XCTAssertTrue(items.allSatisfy { $0.status == .succeeded })
        XCTAssertEqual(mapping?.remoteId, "remote-session-1")
    }

    func testOrchestratorHandlesDuplicateValidationAuthAndRetryableFailures() async throws {
        let session = makeWorkoutSession()
        let now = Date().addingTimeInterval(10)

        let duplicateHarness = try await makeOrchestratorHarness(response: WorkoutBatchSyncResponse(status: .duplicate, batchId: "batch-1"))
        try await enqueueWorkout(session, queue: duplicateHarness.queue, consent: SyncConsentState(workoutSyncEnabled: true))
        _ = await duplicateHarness.orchestrator.syncWorkoutBatch(sessionClientId: session.syncMetadata.clientGeneratedId, now: now)
        let duplicateItems = await duplicateHarness.repository.allItems()
        XCTAssertTrue(duplicateItems.allSatisfy { $0.status == .succeeded })

        let validationHarness = try await makeOrchestratorHarness(response: WorkoutBatchSyncResponse(status: .failed, errors: [WorkoutBatchSyncIssue(scope: "validation", code: "missing_session", retryable: false)]))
        try await enqueueWorkout(session, queue: validationHarness.queue, consent: SyncConsentState(workoutSyncEnabled: true))
        _ = await validationHarness.orchestrator.syncWorkoutBatch(sessionClientId: session.syncMetadata.clientGeneratedId, now: now)
        let validationItems = await validationHarness.repository.allItems()
        XCTAssertTrue(validationItems.allSatisfy { $0.status == .failed })

        let retryHarness = try await makeOrchestratorHarness(error: SupabaseSyncError.remoteRetryableFailure("server_500"))
        try await enqueueWorkout(session, queue: retryHarness.queue, consent: SyncConsentState(workoutSyncEnabled: true))
        _ = await retryHarness.orchestrator.syncWorkoutBatch(sessionClientId: session.syncMetadata.clientGeneratedId, now: now)
        let retryItems = await retryHarness.repository.allItems()
        XCTAssertTrue(retryItems.allSatisfy { $0.status == .waitingForRetry })

        let unauthenticatedHarness = try await makeOrchestratorHarness(authState: .unauthenticated)
        try await enqueueWorkout(session, queue: unauthenticatedHarness.queue, consent: SyncConsentState(workoutSyncEnabled: true))
        _ = await unauthenticatedHarness.orchestrator.syncWorkoutBatch(sessionClientId: session.syncMetadata.clientGeneratedId, now: now)
        let unauthenticatedItems = await unauthenticatedHarness.repository.allItems()
        XCTAssertTrue(unauthenticatedItems.allSatisfy { $0.status == .blockedByAuth })
    }

    func testOrchestratorConsentBlocksHealthKitAndPersonalizationButAllowsWorkoutFlagAlone() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let remote = RecordingProductionRemoteRepository()
        let auth = SupabaseAuthService(initialState: .authenticated(userId: "user-1", accessToken: "token"))
        let syncService = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth)
        let orchestrator = makeOrchestrator(
            repository: repository,
            queue: queue,
            syncService: syncService,
            auth: auth,
            batchService: WorkoutBatchSyncService(remoteRepository: remote),
            consent: .privacyFirstDefault,
            syncEnabled: true
        )
        let now = Date(timeIntervalSince1970: 4_000)
        _ = try await queue.enqueuePayload(
            userId: "user-1",
            entityType: .recoveryMetric,
            entityClientId: "recovery-1",
            payload: ["healthkit_derived": true],
            consent: SyncConsentState(workoutSyncEnabled: true),
            requiresHealthDataConsent: true,
            now: now
        )

        _ = await orchestrator.drainQueueNow(reason: .appResume, now: now)

        let storedItems = await repository.allItems()
        let stored = try XCTUnwrap(storedItems.first)
        let didReceiveQueueItems = await remote.didReceiveQueueItemsValue()
        XCTAssertEqual(stored.status, .blockedByConsent)
        XCTAssertFalse(didReceiveQueueItems)
    }

    func testAppEnvironmentCanCreateSyncContainerAndNoOpScheduler() async throws {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let repository = SwiftDataLocalSyncQueueRepository(container: container)
        await repository.upsert(makeQueueItem(entityClientId: "set-app"))

        let scheduler = NoOpBackgroundSyncScheduler()
        let status = await scheduler.scheduleIfNeeded(
            context: BackgroundSyncContext(pendingWorkCount: 1, syncEnabled: true, authState: .authenticated(userId: "user-1", accessToken: "token")),
            earliestBeginDate: nil
        )

        let items = await repository.allItems()
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(status, .unavailable)
    }

    private func makeOrchestratorHarness(
        authState: AuthSyncState = .authenticated(userId: "user-1", accessToken: "token"),
        response: WorkoutBatchSyncResponse? = nil,
        error: SupabaseSyncError? = nil
    ) async throws -> (repository: SwiftDataLocalSyncQueueRepository, queue: SyncQueueService, orchestrator: SyncOrchestrator) {
        let container = try SwiftDataSyncModelContainerFactory.makeModelContainer(inMemory: true)
        let repository = SwiftDataLocalSyncQueueRepository(container: container)
        let queue = SyncQueueService(repository: repository)
        let mappingStore = SwiftDataRemoteEntityMappingStore(container: container)
        let remote = RecordingProductionRemoteRepository(response: response, error: error)
        let auth = SupabaseAuthService(initialState: authState)
        let syncService = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth, mappingStore: mappingStore)
        let batchService = WorkoutBatchSyncService(remoteRepository: remote, mappingStore: mappingStore)
        return (repository, queue, makeOrchestrator(repository: repository, queue: queue, syncService: syncService, auth: auth, batchService: batchService))
    }

    private func makeOrchestrator(
        repository: any LocalSyncQueueRepository,
        queue: SyncQueueService,
        syncService: SupabaseSyncService,
        auth: SupabaseAuthService,
        batchService: WorkoutBatchSyncService,
        consent: SyncConsentState = SyncConsentState(workoutSyncEnabled: true),
        syncEnabled: Bool = true
    ) -> SyncOrchestrator {
        SyncOrchestrator(
            queueRepository: repository,
            queueService: queue,
            syncService: syncService,
            authProvider: auth,
            consentProvider: { consent },
            syncEnabledProvider: { syncEnabled },
            networkProvider: StaticNetworkReachabilityProvider(state: .available),
            backgroundScheduler: RecordingBackgroundSyncScheduler(),
            batchRunStore: InMemorySyncBatchRunStore(),
            errorLogStore: InMemorySyncErrorLogStore(),
            batchService: batchService
        )
    }

    private func enqueueWorkout(_ session: WorkoutSession, queue: SyncQueueService, consent: SyncConsentState) async throws {
        _ = try await queue.enqueueWorkoutSession(session, consent: consent)
        _ = try await queue.enqueueWorkoutExercise(session.exercises[0], userId: session.userId, sessionClientId: session.syncMetadata.clientGeneratedId, consent: consent)
        _ = try await queue.enqueueWorkoutSet(session.exercises[0].actualSets[0], userId: session.userId, consent: consent)
        await queue.markBatchReady(sessionClientId: session.syncMetadata.clientGeneratedId, userId: session.userId, batchId: "batch-1")
    }

    private func makeQueueItem(
        id: EntityID = UUID().uuidString,
        entityClientId: EntityID = "set-1",
        status: SyncQueueStatus = .pending,
        createdAt: Date = Date(timeIntervalSince1970: 100)
    ) -> SyncQueueItem {
        SyncQueueItem(
            id: id,
            userId: "user-1",
            entityType: .workoutSet,
            entityClientId: entityClientId,
            operation: .upsert,
            payloadJSON: Data("{}".utf8),
            priority: SupabaseSyncConfiguration.standard.workoutHighPriority,
            createdAt: createdAt,
            updatedAt: createdAt,
            nextAttemptAt: createdAt,
            status: status
        )
    }

    private func makeWorkoutSession() -> WorkoutSession {
        let set = WorkoutSet(
            id: "set-client-1",
            workoutExerciseId: "exercise-row-1",
            setNumber: 1,
            setType: .working,
            loadKg: 100,
            reps: 8,
            rir: 1,
            rpe: 9,
            restSeconds: 180,
            syncMetadata: SyncMetadata(clientGeneratedId: "set-client-1", updatedAt: Date(timeIntervalSince1970: 100))
        )
        let exercise = WorkoutExercise(
            id: "exercise-row-1",
            sessionId: "session-1",
            exerciseId: "bench_press",
            order: 1,
            targetSets: 3,
            targetRepRangeMin: 6,
            targetRepRangeMax: 10,
            targetRIR: 2,
            actualSets: [set]
        )
        return WorkoutSession(
            id: "session-1",
            userId: "user-1",
            dayType: .pushA,
            startedAt: Date(timeIntervalSince1970: 50),
            exercises: [exercise],
            syncMetadata: SyncMetadata(clientGeneratedId: "session-client-1", updatedAt: Date(timeIntervalSince1970: 100))
        )
    }
}

private actor RecordingProductionRemoteRepository: RemoteSyncRepository {
    private let response: WorkoutBatchSyncResponse?
    private let error: SupabaseSyncError?
    private(set) var didReceiveQueueItems = false

    init(response: WorkoutBatchSyncResponse? = nil, error: SupabaseSyncError? = nil) {
        self.response = response
        self.error = error
    }

    func upsertQueueItems(_ items: [SyncQueueItem], authState: AuthSyncState) async throws -> RemoteUpsertResult {
        didReceiveQueueItems = true
        return RemoteUpsertResult(acceptedIdempotencyKeys: items.map(\.idempotencyKey))
    }

    func didReceiveQueueItemsValue() async -> Bool {
        didReceiveQueueItems
    }

    func upsertWorkoutBatch(_ batch: WorkoutSyncBatch, authState: AuthSyncState) async throws -> RemoteUpsertResult {
        RemoteUpsertResult(acceptedIdempotencyKeys: batch.idempotencyKeys)
    }

    func syncWorkoutBatch(_ payload: WorkoutBatchSyncPayload, authState: AuthSyncState, route: WorkoutBatchSyncRoute) async throws -> WorkoutBatchSyncResponse {
        if let error { throw error }
        if let response { return response }
        return WorkoutBatchSyncResponse(
            status: .succeeded,
            batchId: payload.batchId,
            remoteMappings: [
                RemoteEntityMapping(entityType: "workoutSession", clientGeneratedId: payload.session.clientGeneratedId, remoteId: "remote-session-1"),
                RemoteEntityMapping(entityType: "workoutExercise", clientGeneratedId: payload.exercises[0].clientGeneratedId, remoteId: "remote-exercise-1"),
                RemoteEntityMapping(entityType: "workoutSet", clientGeneratedId: payload.sets[0].clientGeneratedId, remoteId: "remote-set-1")
            ],
            invalidationsCreated: 1
        )
    }
}

private actor RecordingBackgroundSyncScheduler: BackgroundSyncScheduling {
    private(set) var scheduledContexts: [BackgroundSyncContext] = []

    func scheduleIfNeeded(context: BackgroundSyncContext, earliestBeginDate: Date?) async -> BackgroundSyncScheduleStatus {
        guard context.pendingWorkCount > 0 else { return .skippedNoPendingWork }
        guard context.syncEnabled else { return .skippedSyncDisabled }
        guard context.authState.userId != nil else { return .skippedUnauthenticated }
        scheduledContexts.append(context)
        return .scheduled
    }

    func cancelAll() async {}
}
#endif
