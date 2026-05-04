import XCTest
@testable import SupabaseSyncKit
@testable import PT3Core

final class SupabaseSyncKitTests: XCTestCase {
    func testMissingConfigDisablesSyncAndDoesNotExposeKey() {
        let provider = SupabaseConfigProvider(
            bundleInfo: [:],
            processEnvironment: [
                "SUPABASE_ENABLE_SYNC": "true",
                "SUPABASE_PUBLISHABLE_KEY": "test-publishable-key"
            ]
        )

        let config = provider.configuration()

        XCTAssertFalse(config.syncEnabled)
        XCTAssertFalse(provider.safeDiagnosticMessage().contains("test-publishable-key"))
        XCTAssertEqual(provider.safeDiagnosticMessage(), "Supabase config missing; sync disabled.")
    }

    func testSupabaseEnableSyncParsesSafeBooleanVariants() {
        let baseEnvironment = [
            "SUPABASE_URL": "https://example.supabase.co",
            "SUPABASE_PUBLISHABLE_KEY": "test-publishable-key"
        ]

        XCTAssertTrue(provider(with: "true", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertTrue(provider(with: "\"true\"", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertTrue(provider(with: "'true'", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertTrue(provider(with: " TRUE \n", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertFalse(provider(with: "false", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertFalse(provider(with: nil, baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertFalse(provider(with: "yes", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertFalse(provider(with: "1", baseEnvironment: baseEnvironment).configuration().syncEnabled)
        XCTAssertEqual(provider(with: "enabled", baseEnvironment: baseEnvironment).safeSyncEnablementDiagnosticMessage(), "SUPABASE_ENABLE_SYNC invalid boolean")
        XCTAssertEqual(provider(with: "true", baseEnvironment: baseEnvironment).safeSyncEnablementDiagnosticMessage(), "SUPABASE_ENABLE_SYNC parsed as enabled")
        XCTAssertFalse(provider(with: "test-publishable-key", baseEnvironment: baseEnvironment).safeSyncEnablementDiagnosticMessage().contains("test-publishable-key"))
    }

    func testExampleEnvFilesAndGitignoreRulesExist() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent(".env.example").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("supabase/.env.example").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("Config/Supabase.xcconfig.example").path))

        let gitignore = try String(contentsOf: root.appendingPathComponent(".gitignore"))
        XCTAssertTrue(gitignore.contains("Config/Local.xcconfig"))
        XCTAssertTrue(gitignore.contains("Config/Supabase.local.xcconfig"))
        XCTAssertTrue(gitignore.contains("*.secrets.xcconfig"))
        XCTAssertTrue(gitignore.contains("!.env.example"))
    }

    func testWorkoutSetWriteCreatesPendingQueueItem() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let set = makeWorkoutSet(clientId: "set-client-1")

        let result = try await queue.enqueueWorkoutSet(
            set,
            userId: "user-1",
            consent: SyncConsentState(workoutSyncEnabled: true),
            now: Date(timeIntervalSince1970: 100)
        )

        XCTAssertEqual(result.item.status, .pending)
        XCTAssertEqual(result.item.entityType, .workoutSet)
        XCTAssertEqual(result.item.priority, SupabaseSyncConfiguration.standard.workoutHighPriority)
        let pending = await queue.pendingItems()
        XCTAssertEqual(pending.count, 1)
    }

    func testWorkoutPersistenceObserverQueuesSessionSetAndBatchReadyState() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let observer = SyncQueueWorkoutObserver(
            queueService: queue,
            consentProvider: { SyncConsentState(workoutSyncEnabled: true) }
        )
        let session = makeWorkoutSession()
        let set = try XCTUnwrap(session.exercises.first?.actualSets.first)

        await observer.didPersist(event: .createWorkoutSession(session))
        await observer.didPersist(event: .createWorkoutSet(set, userId: session.userId))
        await observer.didPersist(event: .finishWorkoutSession(session))

        let items = await repository.allItems()
        let batchReady = await observer.hasBatchReadySession(session.syncMetadata.clientGeneratedId)
        XCTAssertEqual(items.count, 2)
        XCTAssertTrue(items.contains { $0.entityType == .workoutSession })
        XCTAssertTrue(items.contains { $0.entityType == .workoutSet })
        XCTAssertTrue(batchReady)
    }

    func testWorkoutPersistenceObserverMarksUnauthenticatedItemsBlockedByAuth() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let observer = SyncQueueWorkoutObserver(
            queueService: queue,
            consentProvider: { SyncConsentState(workoutSyncEnabled: true) },
            authStateProvider: { .unauthenticated }
        )
        let session = makeWorkoutSession()

        await observer.didPersist(event: .createWorkoutSession(session))

        let items = await repository.allItems()
        let item = try XCTUnwrap(items.first)
        XCTAssertEqual(item.status, .blockedByAuth)
        XCTAssertEqual(item.entityType, .workoutSession)
    }

    func testSyncDisabledDoesNotThrowFromWorkoutObserver() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let observer = SyncQueueWorkoutObserver(
            queueService: queue,
            consentProvider: { .privacyFirstDefault }
        )
        let session = makeWorkoutSession()

        await observer.didPersist(event: .createWorkoutSession(session))

        let allItems = await repository.allItems()
        let item = try XCTUnwrap(allItems.first)
        let warnings = await observer.warnings
        XCTAssertEqual(item.status, .blockedByConsent)
        XCTAssertTrue(warnings.isEmpty)
    }

    func testFileBackedQueueSurvivesRepositoryRecreation() async throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("pt3-sync-queue-\(UUID().uuidString)")
            .appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let firstRepository = FileBackedLocalSyncQueueRepository(fileURL: fileURL)
        let firstQueue = SyncQueueService(repository: firstRepository)
        _ = try await firstQueue.enqueueWorkoutSet(
            makeWorkoutSet(clientId: "set-client-1"),
            userId: "user-1",
            consent: SyncConsentState(workoutSyncEnabled: true)
        )

        let recreatedRepository = FileBackedLocalSyncQueueRepository(fileURL: fileURL)
        let items = await recreatedRepository.allItems()

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.entityClientId, "set-client-1")
        XCTAssertEqual(items.first?.status, .pending)
    }

    func testPendingItemsSortByPriorityAndDeduplicateIdempotencyKey() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let consent = SyncConsentState(workoutSyncEnabled: true, recommendationSyncEnabled: true)
        let now = Date(timeIntervalSince1970: 100)

        _ = try await queue.enqueuePayload(
            userId: "user-1",
            entityType: .coachRecommendation,
            entityClientId: "recommendation-1",
            payload: ["title": "Later"],
            consent: consent,
            now: now
        )
        _ = try await queue.enqueueWorkoutSet(makeWorkoutSet(clientId: "set-client-1"), userId: "user-1", consent: consent, now: now.addingTimeInterval(1))
        _ = try await queue.enqueueWorkoutSet(makeWorkoutSet(clientId: "set-client-1"), userId: "user-1", consent: consent, now: now.addingTimeInterval(2))

        let pending = await queue.pendingItems(now: now.addingTimeInterval(10))

        XCTAssertEqual(pending.count, 2)
        XCTAssertEqual(pending.first?.entityType, .workoutSet)
        XCTAssertEqual(pending.filter { $0.entityType == .workoutSet }.count, 1)
    }

    func testRetryBackoffKeepsFailedItemNonBlockingUntilMaxAttempts() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let configuration = SupabaseSyncConfiguration(maxAttempts: 3, baseRetryDelaySeconds: 10, maxRetryDelaySeconds: 60)
        let queue = SyncQueueService(
            repository: repository,
            retryScheduler: SyncRetryScheduler(configuration: configuration),
            configuration: configuration
        )
        let now = Date(timeIntervalSince1970: 100)
        let result = try await queue.enqueueWorkoutSet(makeWorkoutSet(clientId: "set-client-1"), userId: "user-1", consent: SyncConsentState(workoutSyncEnabled: true), now: now)

        await queue.markFailed(result.item, error: SupabaseSyncError.networkUnavailable, now: now)
        let firstFailureItem = await repository.item(id: result.item.id)
        let firstFailure = try XCTUnwrap(firstFailureItem)
        XCTAssertEqual(firstFailure.status, .waitingForRetry)
        XCTAssertEqual(firstFailure.attemptCount, 1)
        XCTAssertEqual(firstFailure.nextAttemptAt, now.addingTimeInterval(10))

        await queue.markFailed(firstFailure, error: SupabaseSyncError.networkUnavailable, now: now)
        let secondFailureItem = await repository.item(id: result.item.id)
        let secondFailure = try XCTUnwrap(secondFailureItem)
        XCTAssertEqual(secondFailure.nextAttemptAt, now.addingTimeInterval(20))
    }

    func testConsentDefaultsBlockHealthKitAndPersonalizationSync() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let consent = SyncConsentState.privacyFirstDefault

        let healthResult = try await queue.enqueuePayload(
            userId: "user-1",
            entityType: .recoveryMetric,
            entityClientId: "recovery-1",
            payload: ["healthkit_derived": true],
            consent: consent,
            requiresHealthDataConsent: true
        )
        let personalizationResult = try await queue.enqueuePayload(
            userId: "user-1",
            entityType: .personalizationModelState,
            entityClientId: "model-1",
            payload: ["state_json": "{}"],
            consent: consent,
            requiresPersonalizationCloudConsent: true
        )

        XCTAssertEqual(healthResult.item.status, .blockedByConsent)
        XCTAssertEqual(personalizationResult.item.status, .blockedByConsent)
    }

    func testWorkoutBatchContainsSessionExercisesSetsAndIdempotencyKeys() {
        let session = makeWorkoutSession()
        let mapper = WorkoutSyncMapper()

        let batch = mapper.batch(from: session)

        XCTAssertEqual(batch.session.clientGeneratedId, "session-client-1")
        XCTAssertEqual(batch.exercises.count, 1)
        XCTAssertEqual(batch.sets.count, 1)
        XCTAssertTrue(batch.idempotencyKeys.contains("user-1:workoutSession:session-client-1:upsert"))
        XCTAssertTrue(batch.idempotencyKeys.contains("user-1:workoutSet:set-client-1:upsert"))
    }

    func testProductionWorkoutBatchPayloadContainsParentChildIdsAndNoHealthKitData() throws {
        let session = makeWorkoutSession()
        let service = WorkoutBatchSyncService(remoteRepository: RecordingRemoteSyncRepository())

        let payload = service.buildBatchPayload(session: session, deviceId: "test-device", sentAt: Date(timeIntervalSince1970: 300))
        let encoded = try JSONEncoder.pt3SupabaseTestEncoder.encode(payload)
        let json = try XCTUnwrap(String(data: encoded, encoding: .utf8))

        XCTAssertEqual(payload.session.clientGeneratedId, "session-client-1")
        XCTAssertEqual(payload.exercises.first?.sessionClientId, "session-client-1")
        XCTAssertEqual(payload.sets.first?.workoutExerciseClientId, "exercise-row-1")
        XCTAssertEqual(payload.idempotencyKey, "user-1:workoutBatch:session-client-1:upsert")
        XCTAssertTrue(payload.entityIdempotencyKeys.contains("user-1:workoutSet:set-client-1:upsert"))
        XCTAssertFalse(json.contains("healthkit"))
        XCTAssertFalse(json.contains("rawSamples"))
    }

    func testWorkoutBatchSucceededAndDuplicateResponsesMarkQueueSucceededAndStoreMappings() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let mappingStore = InMemoryRemoteEntityMappingStore()
        let service = WorkoutBatchSyncService(remoteRepository: RecordingRemoteSyncRepository(), mappingStore: mappingStore)
        let session = makeWorkoutSession()
        let consent = SyncConsentState(workoutSyncEnabled: true)

        _ = try await queue.enqueueWorkoutSession(session, consent: consent)
        _ = try await queue.enqueueWorkoutExercise(session.exercises[0], userId: session.userId, sessionClientId: session.syncMetadata.clientGeneratedId, consent: consent)
        _ = try await queue.enqueueWorkoutSet(session.exercises[0].actualSets[0], userId: session.userId, consent: consent)
        let items = await queue.batchableWorkoutItems(for: session)

        let response = WorkoutBatchSyncResponse(
            status: .duplicate,
            batchId: "batch-1",
            remoteMappings: [
                RemoteEntityMapping(entityType: "workoutSession", clientGeneratedId: "session-client-1", remoteId: "remote-session-1")
            ]
        )
        await service.handleBatchResponse(response, queueItems: items, queueService: queue, now: Date(timeIntervalSince1970: 400))

        let stored = await repository.allItems()
        let mapping = await mappingStore.mapping(entityType: "workoutSession", clientGeneratedId: "session-client-1")
        XCTAssertTrue(stored.allSatisfy { $0.status == .succeeded })
        XCTAssertEqual(mapping?.remoteId, "remote-session-1")
    }

    func testWorkoutBatchValidationErrorMarksQueueFailedWithoutRetry() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let service = WorkoutBatchSyncService(remoteRepository: RecordingRemoteSyncRepository())
        let session = makeWorkoutSession()
        let consent = SyncConsentState(workoutSyncEnabled: true)

        let result = try await queue.enqueueWorkoutSet(session.exercises[0].actualSets[0], userId: session.userId, consent: consent)
        let response = WorkoutBatchSyncResponse(
            status: .failed,
            errors: [WorkoutBatchSyncIssue(scope: "validation", code: "negative_reps", message: "Invalid reps.", retryable: false)]
        )

        await service.handleBatchResponse(response, queueItems: [result.item], queueService: queue, now: Date(timeIntervalSince1970: 500))

        let storedItem = await repository.item(id: result.item.id)
        let stored = try XCTUnwrap(storedItem)
        XCTAssertEqual(stored.status, .failed)
        XCTAssertEqual(stored.attemptCount, 1)
        XCTAssertEqual(stored.lastError, "negative_reps")
    }

    func testWorkoutBatchNetworkErrorKeepsQueueRetryablePending() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let remote = RecordingRemoteSyncRepository(batchError: SupabaseSyncError.remoteRetryableFailure("server_500"))
        let auth = SupabaseAuthService(initialState: .authenticated(userId: "user-1", accessToken: "token"))
        let sync = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth)
        let session = makeWorkoutSession()
        let consent = SyncConsentState(workoutSyncEnabled: true)
        let now = Date(timeIntervalSince1970: 600)

        _ = try await queue.enqueueWorkoutSession(session, consent: consent, now: now)
        _ = await sync.flushWorkoutBatch(for: session, consent: consent, now: now)

        let storedItems = await repository.allItems()
        let stored = try XCTUnwrap(storedItems.first)
        XCTAssertEqual(stored.status, .waitingForRetry)
        XCTAssertEqual(stored.attemptCount, 1)
        XCTAssertGreaterThan(stored.nextAttemptAt, now)
    }

    func testWorkoutBatchUnauthenticatedMarksBatchItemsBlockedByAuth() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let remote = RecordingRemoteSyncRepository()
        let auth = SupabaseAuthService(initialState: .unauthenticated)
        let sync = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth)
        let session = makeWorkoutSession()
        let consent = SyncConsentState(workoutSyncEnabled: true)

        _ = try await queue.enqueueWorkoutSession(session, consent: consent)
        _ = await sync.flushWorkoutBatch(for: session, consent: consent)

        let storedItems = await repository.allItems()
        let stored = try XCTUnwrap(storedItems.first)
        XCTAssertEqual(stored.status, .blockedByAuth)
    }

    func testBatchableWorkoutItemsIncludeOnlySameSessionChildren() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let consent = SyncConsentState(workoutSyncEnabled: true)
        let session = makeWorkoutSession()

        _ = try await queue.enqueueWorkoutSession(session, consent: consent)
        _ = try await queue.enqueueWorkoutExercise(session.exercises[0], userId: session.userId, sessionClientId: session.syncMetadata.clientGeneratedId, consent: consent)
        _ = try await queue.enqueueWorkoutSet(session.exercises[0].actualSets[0], userId: session.userId, consent: consent)
        _ = try await queue.enqueueWorkoutSet(makeWorkoutSet(clientId: "other-set"), userId: session.userId, consent: consent)

        let batchItems = await queue.batchableWorkoutItems(for: session)

        XCTAssertEqual(batchItems.count, 3)
        XCTAssertFalse(batchItems.contains { $0.entityClientId == "other-set" })
    }

    func testFlushFailureLeavesQueuePendingWithRetry() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let remote = RecordingRemoteSyncRepository(shouldFail: true)
        let auth = SupabaseAuthService(initialState: .authenticated(userId: "user-1", accessToken: "token"))
        let service = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth)
        let now = Date(timeIntervalSince1970: 100)

        let result = try await queue.enqueueWorkoutSet(makeWorkoutSet(clientId: "set-client-1"), userId: "user-1", consent: SyncConsentState(workoutSyncEnabled: true), now: now)
        _ = await service.flushPending(consent: SyncConsentState(workoutSyncEnabled: true), now: now)

        let storedItem = await repository.item(id: result.item.id)
        let stored = try XCTUnwrap(storedItem)
        XCTAssertEqual(stored.status, .waitingForRetry)
        XCTAssertEqual(stored.attemptCount, 1)
        let immediatelyPending = await queue.pendingItems(now: now)
        XCTAssertFalse(immediatelyPending.contains(where: { $0.id == stored.id }))
    }

    func testUnauthenticatedStateBlocksSync() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let queue = SyncQueueService(repository: repository)
        let remote = RecordingRemoteSyncRepository()
        let auth = SupabaseAuthService(initialState: .unauthenticated)
        let service = SupabaseSyncService(queueService: queue, remoteRepository: remote, authProvider: auth)
        let result = try await queue.enqueueWorkoutSet(makeWorkoutSet(clientId: "set-client-1"), userId: "user-1", consent: SyncConsentState(workoutSyncEnabled: true))

        _ = await service.flushPending(consent: SyncConsentState(workoutSyncEnabled: true))

        let storedItem = await repository.item(id: result.item.id)
        let stored = try XCTUnwrap(storedItem)
        XCTAssertEqual(stored.status, .blockedByAuth)
    }

    func testConflictResolverKeepsLocalSetWhenRemoteMissingAndSoftDeleteWinsWhenNewer() {
        let resolver = SupabaseSyncConflictResolver()
        let localSet = makeWorkoutSet(clientId: "set-client-1", updatedAt: Date(timeIntervalSince1970: 100))

        let merge = resolver.mergeWorkoutSets(local: [localSet], remote: [])
        XCTAssertEqual(merge.value, [localSet])

        let local = SyncConflictRecord(value: "local", updatedAt: Date(timeIntervalSince1970: 100))
        let remote = SyncConflictRecord(value: "remote", updatedAt: Date(timeIntervalSince1970: 90), deletedAt: Date(timeIntervalSince1970: 110))
        let resolution = resolver.resolveScalar(local: local, remote: remote)
        XCTAssertEqual(resolution.value.value, "remote")
        XCTAssertFalse(resolution.warnings.isEmpty)
    }

    func testMigrationsContainRLSAuthPoliciesAndNoServiceRoleInAppSources() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let migrations = [
            "supabase/migrations/000001_init_pt3_schema.sql",
            "supabase/migrations/000002_rls_policies.sql",
            "supabase/migrations/000003_indexes.sql",
            "supabase/migrations/000004_sync_rpc.sql"
        ]

        for migration in migrations {
            XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent(migration).path))
        }

        let rls = try String(contentsOf: root.appendingPathComponent("supabase/migrations/000002_rls_policies.sql"))
        let schema = try String(contentsOf: root.appendingPathComponent("supabase/migrations/000001_init_pt3_schema.sql"))
        let indexes = try String(contentsOf: root.appendingPathComponent("supabase/migrations/000003_indexes.sql"))
        let rpc = try String(contentsOf: root.appendingPathComponent("supabase/migrations/000004_sync_rpc.sql"))
        let productionBatch = try String(contentsOf: root.appendingPathComponent("supabase/migrations/000010_production_workout_batch_sync.sql"))
        XCTAssertTrue(rls.contains("enable row level security"))
        XCTAssertTrue(rls.contains("auth.uid()"))
        XCTAssertTrue(rls.contains("profiles_select_own"))
        XCTAssertTrue(rls.contains("workout_sets_insert_own"))
        XCTAssertTrue(schema.contains("id uuid primary key default gen_random_uuid()"))
        XCTAssertTrue(schema.contains("unique(user_id, client_generated_id)"))
        XCTAssertTrue(schema.contains("deleted_at timestamptz null"))
        XCTAssertTrue(schema.contains("constraint recovery_healthkit_cloud_consent"))
        XCTAssertTrue(schema.contains("sync_mutation_receipts"))
        XCTAssertTrue(indexes.contains("workout_sessions_user_started_at_idx"))
        XCTAssertTrue(rpc.contains("pt3_record_sync_receipt"))
        XCTAssertTrue(productionBatch.contains("sync_batch_runs"))
        XCTAssertTrue(productionBatch.contains("sync_entity_mappings"))
        XCTAssertTrue(productionBatch.contains("sync_error_logs"))
        XCTAssertTrue(productionBatch.contains("sync_batch_entities"))
        XCTAssertTrue(productionBatch.contains("pt3_sync_workout_batch"))
        XCTAssertTrue(productionBatch.contains("auth.uid()"))
        XCTAssertTrue(productionBatch.contains("analytics_invalidation_queue"))

        let appSources = try shell("rg -n \"service[_ -]?role|SERVICE_ROLE\" Sources Config .env.example supabase/.env.example supabase/functions || true", at: root)
        XCTAssertTrue(appSources.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    func testRecoveryMapperDoesNotIncludeRawHealthKitSamples() throws {
        let metric = RecoveryMetric(
            id: "recovery-1",
            userId: "user-1",
            date: Date(timeIntervalSince1970: 100),
            hrvSDNN: 42,
            restingHeartRate: 58,
            sleepDurationHours: 7.5,
            notes: "User note"
        )
        let dto = RecoverySyncMapper().dto(from: metric, healthKitDerived: true, cloudSyncAllowed: false)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let json = try XCTUnwrap(String(data: encoder.encode(dto), encoding: .utf8))

        XCTAssertTrue(json.contains("healthkit_derived"))
        XCTAssertFalse(json.contains("heartRateSamples"))
        XCTAssertFalse(json.contains("rawSamples"))
    }

    func testPersonalizationMapperRequiresCloudSyncAllowedFlag() throws {
        struct ModelState: Codable, Sendable {
            var reward: Double
        }

        let dto = try PersonalizationSyncMapper().dto(
            userId: "user-1",
            modelType: "exerciseReward",
            modelVersion: "1",
            state: ModelState(reward: 0.4),
            featureSchemaVersion: "features-1",
            scienceRuleVersion: "science-1",
            guardrailVersion: "guardrails-1",
            cloudSyncAllowed: false
        )

        XCTAssertFalse(dto.cloudSyncAllowed)
        XCTAssertTrue(dto.stateJSON.contains("reward"))
    }

    private func provider(with enableSyncValue: String?, baseEnvironment: [String: String]) -> SupabaseConfigProvider {
        var environment = baseEnvironment
        if let enableSyncValue {
            environment["SUPABASE_ENABLE_SYNC"] = enableSyncValue
        }
        return SupabaseConfigProvider(bundleInfo: [:], processEnvironment: environment)
    }

    private func makeWorkoutSession() -> WorkoutSession {
        let set = makeWorkoutSet(clientId: "set-client-1")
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

    private func makeWorkoutSet(clientId: EntityID, updatedAt: Date = Date(timeIntervalSince1970: 100)) -> WorkoutSet {
        WorkoutSet(
            id: clientId,
            workoutExerciseId: "exercise-row-1",
            setNumber: 1,
            setType: .working,
            loadKg: 100,
            reps: 8,
            rir: 1,
            rpe: 9,
            restSeconds: 180,
            syncMetadata: SyncMetadata(clientGeneratedId: clientId, updatedAt: updatedAt)
        )
    }

    private func shell(_ command: String, at root: URL) throws -> String {
        let process = Process()
        process.currentDirectoryURL = root
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", command]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
}

private actor RecordingRemoteSyncRepository: RemoteSyncRepository {
    private let shouldFail: Bool
    private let batchError: SupabaseSyncError?
    private let batchResponse: WorkoutBatchSyncResponse?
    private(set) var receivedQueueItems: [SyncQueueItem] = []
    private(set) var receivedBatches: [WorkoutSyncBatch] = []
    private(set) var receivedProductionPayloads: [WorkoutBatchSyncPayload] = []

    init(
        shouldFail: Bool = false,
        batchError: SupabaseSyncError? = nil,
        batchResponse: WorkoutBatchSyncResponse? = nil
    ) {
        self.shouldFail = shouldFail
        self.batchError = batchError
        self.batchResponse = batchResponse
    }

    func upsertQueueItems(_ items: [SyncQueueItem], authState: AuthSyncState) async throws -> RemoteUpsertResult {
        if shouldFail { throw SupabaseSyncError.networkUnavailable }
        receivedQueueItems.append(contentsOf: items)
        return RemoteUpsertResult(acceptedIdempotencyKeys: items.map(\.idempotencyKey), serverTime: Date(timeIntervalSince1970: 200))
    }

    func upsertWorkoutBatch(_ batch: WorkoutSyncBatch, authState: AuthSyncState) async throws -> RemoteUpsertResult {
        if shouldFail { throw SupabaseSyncError.networkUnavailable }
        receivedBatches.append(batch)
        return RemoteUpsertResult(acceptedIdempotencyKeys: batch.idempotencyKeys, serverTime: Date(timeIntervalSince1970: 200))
    }

    func syncWorkoutBatch(_ payload: WorkoutBatchSyncPayload, authState: AuthSyncState, route: WorkoutBatchSyncRoute) async throws -> WorkoutBatchSyncResponse {
        if let batchError { throw batchError }
        receivedProductionPayloads.append(payload)
        if let batchResponse { return batchResponse }
        return WorkoutBatchSyncResponse(
            status: .succeeded,
            batchId: payload.batchId,
            remoteMappings: [
                RemoteEntityMapping(entityType: "workoutSession", clientGeneratedId: payload.session.clientGeneratedId, remoteId: "remote-session-1")
            ]
        )
    }
}

private extension JSONEncoder {
    static var pt3SupabaseTestEncoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
}
