import Foundation
import PT3Core

public struct WorkoutSyncSmokeTestService: Sendable {
    private let configuration: SupabaseClientConfiguration
    private let restClient: SupabaseRESTSmokeClient

    public init(configuration: SupabaseClientConfiguration) {
        self.configuration = configuration
        self.restClient = SupabaseRESTSmokeClient(configuration: configuration)
    }

    public func run(session authSession: SupabaseAuthenticatedSession) async throws -> SupabaseLiveSmokeResult {
        let workout = makeSmokeWorkout(userId: authSession.userId)
        let localRepository = InMemoryLocalSyncQueueRepository()
        let queueService = SyncQueueService(repository: localRepository)
        let consent = SyncConsentState(workoutSyncEnabled: true)

        _ = try await queueService.enqueueWorkoutSession(workout, consent: consent)
        for exercise in workout.exercises {
            _ = try await queueService.enqueueWorkoutExercise(
                exercise,
                userId: workout.userId,
                sessionClientId: workout.syncMetadata.clientGeneratedId,
                consent: consent
            )
            for set in exercise.actualSets {
                _ = try await queueService.enqueueWorkoutSet(set, userId: workout.userId, consent: consent)
            }
        }

        let pendingBeforeSync = await queueService.pendingItems()
        let remote = SupabaseRemoteSyncRepository(client: SupabaseRESTClient(configuration: configuration))
        let batchService = WorkoutBatchSyncService(remoteRepository: remote)
        let firstResult = try await batchService.sync(session: workout, authState: authSession.authState, consent: consent)
        let secondResult = try await batchService.sync(session: workout, authState: authSession.authState, consent: consent)

        let sessionRows = try await selectRows(
            table: "workout_sessions",
            clientIds: [workout.syncMetadata.clientGeneratedId],
            accessToken: authSession.accessToken
        )
        let exerciseRows = try await selectRows(
            table: "workout_exercises",
            clientIds: workout.exercises.map(\.id),
            accessToken: authSession.accessToken
        )
        let setRows = try await selectRows(
            table: "workout_sets",
            clientIds: workout.exercises.flatMap { $0.actualSets.map(\.syncMetadata.clientGeneratedId) },
            accessToken: authSession.accessToken
        )
        let receiptCount = try await receiptCount(
            forClientIds: [workout.syncMetadata.clientGeneratedId]
                + workout.exercises.map(\.id)
                + workout.exercises.flatMap { $0.actualSets.map(\.syncMetadata.clientGeneratedId) },
            accessToken: authSession.accessToken
        )

        try await cleanup(workout: workout, accessToken: authSession.accessToken)

        let duplicateSafe = sessionRows.count == 1
            && exerciseRows.count == workout.exercises.count
            && setRows.count == workout.exercises.flatMap(\.actualSets).count
        let hasRemoteMetadata = sessionRows.first?.id?.isEmpty == false && sessionRows.first?.updatedAt != nil
        let passed = pendingBeforeSync.count == 7
            && duplicateSafe
            && hasRemoteMetadata
            && receiptCount >= firstResult.acceptedIdempotencyKeys.count
            && firstResult.acceptedIdempotencyKeys == secondResult.acceptedIdempotencyKeys

        return SupabaseLiveSmokeResult(
            name: "Workout batch sync",
            passed: passed,
            details: [
                "Queue items before sync \(pendingBeforeSync.count).",
                "Remote sessions \(sessionRows.count), exercises \(exerciseRows.count), sets \(setRows.count).",
                "Mutation receipts \(receiptCount).",
                "Idempotency keys stable on retry \(firstResult.acceptedIdempotencyKeys == secondResult.acceptedIdempotencyKeys)."
            ]
        )
    }

    private func selectRows(table: String, clientIds: [EntityID], accessToken: String) async throws -> [SupabaseRemoteRow] {
        guard !clientIds.isEmpty else { return [] }
        let ids = clientIds.joined(separator: ",")
        let (data, response) = try await restClient.request(
            method: "GET",
            path: "rest/v1/\(table)",
            queryItems: [
                URLQueryItem(name: "client_generated_id", value: "in.(\(ids))"),
                URLQueryItem(name: "select", value: "id,user_id,client_generated_id,updated_at,deleted_at")
            ],
            accessToken: accessToken
        )
        guard (200...299).contains(response.statusCode) else {
            throw SupabaseSyncError.remoteRejected("Smoke select failed for \(table) with status \(response.statusCode).")
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([SupabaseRemoteRow].self, from: data)
    }

    private func receiptCount(forClientIds clientIds: [EntityID], accessToken: String) async throws -> Int {
        guard !clientIds.isEmpty else { return 0 }
        let (data, response) = try await restClient.request(
            method: "GET",
            path: "rest/v1/sync_mutation_receipts",
            queryItems: [
                URLQueryItem(name: "entity_client_id", value: "in.(\(clientIds.joined(separator: ",")))"),
                URLQueryItem(name: "select", value: "id,user_id")
            ],
            accessToken: accessToken
        )
        guard (200...299).contains(response.statusCode) else {
            throw SupabaseSyncError.remoteRejected("Receipt select failed with status \(response.statusCode).")
        }
        let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        return rows?.count ?? 0
    }

    private func cleanup(workout: WorkoutSession, accessToken: String) async throws {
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

    private func makeSmokeWorkout(userId: EntityID) -> WorkoutSession {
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
            notes: "pt3_sync_smoke_test"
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
            notes: "pt3_sync_smoke_test"
        )

        return WorkoutSession(
            id: UUID().uuidString,
            userId: userId,
            dayType: .pushA,
            startedAt: now,
            endedAt: now.addingTimeInterval(2_400),
            notes: "pt3_sync_smoke_test",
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
