import XCTest
@testable import SupabaseSyncKit
@testable import PT3Core

final class ProductionWorkoutSyncLiveTests: XCTestCase {
    func testLiveProductionWorkoutBatchSyncWhenEnabled() async throws {
        let live = SupabaseLiveSmokeConfiguration()
        guard live.enabled else {
            throw XCTSkip("Live Supabase tests not enabled. Set PT3_ENABLE_LIVE_SUPABASE_TESTS=true.")
        }
        guard live.productionWorkoutBatchEnabled else {
            throw XCTSkip("Live production workout batch tests not enabled. Set PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true.")
        }
        guard live.hasPrimaryCredentials, let email = live.primaryEmail, let password = live.primaryPassword else {
            throw XCTSkip("Live production workout batch test skipped: primary credentials missing.")
        }

        let configuration = SupabaseConfigProvider().configuration()
        XCTAssertTrue(configuration.syncEnabled, "Live production workout batch tests require enabled local config.")

        let authService = SupabaseAuthSmokeTestService(configuration: configuration)
        let session = try await authService.signIn(email: email, password: password)
        defer {
            Task { await authService.signOut(session: session) }
        }

        let workout = makeProductionWorkout(userId: session.userId)
        let remote = SupabaseRemoteSyncRepository(client: SupabaseRESTClient(configuration: configuration))
        let batchService = WorkoutBatchSyncService(remoteRepository: remote)
        let payload = batchService.buildBatchPayload(session: workout, deviceId: "pt3-live-batch-test")
        let consent = SyncConsentState(workoutSyncEnabled: true)

        let first = try await batchService.syncWorkoutBatch(payload: payload, authState: session.authState, consent: consent, route: .edgeFunction)
        XCTAssertEqual(first.status, .succeeded)
        XCTAssertEqual(first.remoteMappings.count, 7)
        XCTAssertGreaterThanOrEqual(first.invalidationsCreated, 1)

        let firstCounts = try await remoteCounts(for: workout, batchId: payload.batchId, idempotencyKey: payload.idempotencyKey, accessToken: session.accessToken, configuration: configuration)
        XCTAssertEqual(firstCounts.sessions, 1)
        XCTAssertEqual(firstCounts.exercises, 2)
        XCTAssertEqual(firstCounts.sets, 4)
        XCTAssertEqual(firstCounts.batchRuns, 1)
        XCTAssertEqual(firstCounts.entityMappings, 7)
        XCTAssertGreaterThanOrEqual(firstCounts.mutationReceipts, 7)
        XCTAssertGreaterThanOrEqual(firstCounts.invalidations, 1)

        let second = try await batchService.syncWorkoutBatch(payload: payload, authState: session.authState, consent: consent, route: .edgeFunction)
        XCTAssertTrue(second.status == .duplicate || second.status == .succeeded)

        let secondCounts = try await remoteCounts(for: workout, batchId: payload.batchId, idempotencyKey: payload.idempotencyKey, accessToken: session.accessToken, configuration: configuration)
        XCTAssertEqual(secondCounts.sessions, firstCounts.sessions)
        XCTAssertEqual(secondCounts.exercises, firstCounts.exercises)
        XCTAssertEqual(secondCounts.sets, firstCounts.sets)
        XCTAssertEqual(secondCounts.entityMappings, firstCounts.entityMappings)
        XCTAssertEqual(secondCounts.mutationReceipts, firstCounts.mutationReceipts)

        let invalidBatchId = UUID().uuidString
        let invalidBody = Data("""
        {"batchId":"\(invalidBatchId)","idempotencyKey":"\(session.userId):workoutBatch:\(invalidBatchId):upsert","exercises":[],"sets":[]}
        """.utf8)
        let restClient = SupabaseRESTSmokeClient(configuration: configuration)
        let (invalidData, invalidResponse) = try await restClient.request(
            method: "POST",
            path: "functions/v1/sync-workout-batch",
            body: invalidBody,
            accessToken: session.accessToken
        )
        XCTAssertEqual(invalidResponse.statusCode, 400)
        let invalidResult = try JSONDecoder.pt3SupabaseLiveDecoder.decode(WorkoutBatchSyncResponse.self, from: invalidData)
        XCTAssertEqual(invalidResult.status, .failed)
        XCTAssertTrue(invalidResult.errors.contains { $0.code == "missing_session" })

        try await cleanup(workout: workout, accessToken: session.accessToken, configuration: configuration)
    }

    private func remoteCounts(
        for workout: WorkoutSession,
        batchId: EntityID,
        idempotencyKey: String,
        accessToken: String,
        configuration: SupabaseClientConfiguration
    ) async throws -> RemoteCounts {
        let restClient = SupabaseRESTSmokeClient(configuration: configuration)
        let sessionIds = [workout.syncMetadata.clientGeneratedId]
        let exerciseIds = workout.exercises.map(\.id)
        let setIds = workout.exercises.flatMap { $0.actualSets.map(\.syncMetadata.clientGeneratedId) }

        async let sessionCount = countRows(table: "workout_sessions", filterName: "client_generated_id", filterValue: "in.(\(sessionIds.joined(separator: ",")))", accessToken: accessToken, restClient: restClient)
        async let exerciseCount = countRows(table: "workout_exercises", filterName: "client_generated_id", filterValue: "in.(\(exerciseIds.joined(separator: ",")))", accessToken: accessToken, restClient: restClient)
        async let setCount = countRows(table: "workout_sets", filterName: "client_generated_id", filterValue: "in.(\(setIds.joined(separator: ",")))", accessToken: accessToken, restClient: restClient)
        async let batchRunCount = countRows(table: "sync_batch_runs", filterName: "idempotency_key", filterValue: "eq.\(idempotencyKey)", accessToken: accessToken, restClient: restClient)
        async let mappingCount = countRows(table: "sync_entity_mappings", filterName: "first_seen_batch_id", filterValue: "eq.\(batchId)", accessToken: accessToken, restClient: restClient)
        async let receiptCount = countRows(table: "sync_mutation_receipts", filterName: "entity_client_id", filterValue: "in.(\((sessionIds + exerciseIds + setIds).joined(separator: ",")))", accessToken: accessToken, restClient: restClient)
        async let invalidationCount = countRows(table: "analytics_invalidation_queue", filterName: "entity_client_id", filterValue: "eq.\(workout.syncMetadata.clientGeneratedId)", accessToken: accessToken, restClient: restClient)

        return try await RemoteCounts(
            sessions: sessionCount,
            exercises: exerciseCount,
            sets: setCount,
            batchRuns: batchRunCount,
            entityMappings: mappingCount,
            mutationReceipts: receiptCount,
            invalidations: invalidationCount
        )
    }

    private func countRows(table: String, filterName: String, filterValue: String, accessToken: String, restClient: SupabaseRESTSmokeClient) async throws -> Int {
        let (data, response) = try await restClient.request(
            method: "GET",
            path: "rest/v1/\(table)",
            queryItems: [
                URLQueryItem(name: filterName, value: filterValue),
                URLQueryItem(name: "select", value: "id")
            ],
            accessToken: accessToken
        )
        guard (200...299).contains(response.statusCode) else {
            throw SupabaseSyncError.remoteRejected("Live count failed for \(table) with status \(response.statusCode).")
        }
        let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        return rows?.count ?? 0
    }

    private func cleanup(workout: WorkoutSession, accessToken: String, configuration: SupabaseClientConfiguration) async throws {
        let restClient = SupabaseRESTSmokeClient(configuration: configuration)
        let deletedAt = ISO8601DateFormatter().string(from: Date())
        let body = try restClient.encodeJSON(["deleted_at": deletedAt])
        for (table, ids) in [
            ("workout_sets", workout.exercises.flatMap { $0.actualSets.map(\.syncMetadata.clientGeneratedId) }),
            ("workout_exercises", workout.exercises.map(\.id)),
            ("workout_sessions", [workout.syncMetadata.clientGeneratedId])
        ] {
            guard !ids.isEmpty else { continue }
            _ = try await restClient.request(
                method: "PATCH",
                path: "rest/v1/\(table)",
                queryItems: [URLQueryItem(name: "client_generated_id", value: "in.(\(ids.joined(separator: ",")))")],
                body: body,
                accessToken: accessToken
            )
        }
    }

    private func makeProductionWorkout(userId: EntityID) -> WorkoutSession {
        let sessionClientId = UUID().uuidString
        let exercise1Id = UUID().uuidString
        let exercise2Id = UUID().uuidString
        let now = Date()

        let exercise1 = WorkoutExercise(
            id: exercise1Id,
            sessionId: sessionClientId,
            exerciseId: "bench_press",
            order: 1,
            targetSets: 2,
            targetRepRangeMin: 6,
            targetRepRangeMax: 10,
            targetRIR: 2,
            actualSets: [
                makeSet(exerciseId: exercise1Id, setNumber: 1, load: 100, reps: 8),
                makeSet(exerciseId: exercise1Id, setNumber: 2, load: 100, reps: 7)
            ],
            notes: "pt3_production_batch_smoke_test"
        )

        let exercise2 = WorkoutExercise(
            id: exercise2Id,
            sessionId: sessionClientId,
            exerciseId: "lat_pulldown",
            order: 2,
            targetSets: 2,
            targetRepRangeMin: 8,
            targetRepRangeMax: 12,
            targetRIR: 2,
            actualSets: [
                makeSet(exerciseId: exercise2Id, setNumber: 1, load: 80, reps: 10),
                makeSet(exerciseId: exercise2Id, setNumber: 2, load: 80, reps: 9)
            ],
            notes: "pt3_production_batch_smoke_test"
        )

        return WorkoutSession(
            id: UUID().uuidString,
            userId: userId,
            dayType: .pushA,
            startedAt: now,
            endedAt: now.addingTimeInterval(2_400),
            notes: "pt3_production_batch_smoke_test",
            source: .iPhone,
            exercises: [exercise1, exercise2],
            syncMetadata: SyncMetadata(clientGeneratedId: sessionClientId, updatedAt: now)
        )
    }

    private func makeSet(exerciseId: EntityID, setNumber: Int, load: Double, reps: Int) -> WorkoutSet {
        WorkoutSet(
            id: UUID().uuidString,
            workoutExerciseId: exerciseId,
            setNumber: setNumber,
            setType: .working,
            loadKg: load,
            reps: reps,
            rir: 2,
            rpe: 8,
            restSeconds: 150,
            completedAt: Date(),
            syncMetadata: SyncMetadata(clientGeneratedId: UUID().uuidString, updatedAt: Date())
        )
    }
}

private struct RemoteCounts: Equatable {
    var sessions: Int
    var exercises: Int
    var sets: Int
    var batchRuns: Int
    var entityMappings: Int
    var mutationReceipts: Int
    var invalidations: Int
}

private extension JSONDecoder {
    static var pt3SupabaseLiveDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
