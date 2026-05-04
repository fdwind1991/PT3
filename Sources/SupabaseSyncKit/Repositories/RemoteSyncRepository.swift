import Foundation

public protocol RemoteSyncRepository: Sendable {
    func upsertQueueItems(_ items: [SyncQueueItem], authState: AuthSyncState) async throws -> RemoteUpsertResult
    func upsertWorkoutBatch(_ batch: WorkoutSyncBatch, authState: AuthSyncState) async throws -> RemoteUpsertResult
    func syncWorkoutBatch(_ payload: WorkoutBatchSyncPayload, authState: AuthSyncState, route: WorkoutBatchSyncRoute) async throws -> WorkoutBatchSyncResponse
}

public struct SupabaseRemoteSyncRepository: RemoteSyncRepository {
    private let client: any SupabaseClientProtocol
    private let encoder: JSONEncoder

    public init(client: any SupabaseClientProtocol) {
        self.client = client
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder
    }

    public func upsertQueueItems(_ items: [SyncQueueItem], authState: AuthSyncState) async throws -> RemoteUpsertResult {
        guard client.isEnabled else { throw SupabaseSyncError.syncDisabled }
        let token = try accessToken(from: authState)
        let grouped = Dictionary(grouping: items, by: { $0.entityType.tableName })

        for (table, tableItems) in grouped {
            _ = try await client.upsertRawJSON(tableItems.map(\.payloadJSON), table: table, authToken: token)
        }
        try await upsertReceipts(for: items, authToken: token)

        return RemoteUpsertResult(acceptedIdempotencyKeys: items.map(\.idempotencyKey))
    }

    public func upsertWorkoutBatch(_ batch: WorkoutSyncBatch, authState: AuthSyncState) async throws -> RemoteUpsertResult {
        guard client.isEnabled else { throw SupabaseSyncError.syncDisabled }
        let token = try accessToken(from: authState)
        _ = try await client.upsertRawJSON([try encoder.encode(batch.session)], table: SupabaseSyncEntityType.workoutSession.tableName, authToken: token)
        if !batch.exercises.isEmpty {
            _ = try await client.upsertRawJSON(try batch.exercises.map { try encoder.encode($0) }, table: SupabaseSyncEntityType.workoutExercise.tableName, authToken: token)
        }
        if !batch.sets.isEmpty {
            _ = try await client.upsertRawJSON(try batch.sets.map { try encoder.encode($0) }, table: SupabaseSyncEntityType.workoutSet.tableName, authToken: token)
        }
        let receipts = batch.idempotencyKeys.compactMap { SupabaseSyncMutationReceiptDTO(idempotencyKey: $0, appliedAt: Date()) }
        if !receipts.isEmpty {
            _ = try await client.upsertRawJSON(try receipts.map { try encoder.encode($0) }, table: SupabaseSyncEntityType.syncMutationReceiptTableName, authToken: token)
        }
        return RemoteUpsertResult(acceptedIdempotencyKeys: batch.idempotencyKeys)
    }

    public func syncWorkoutBatch(_ payload: WorkoutBatchSyncPayload, authState: AuthSyncState, route: WorkoutBatchSyncRoute = .edgeFunction) async throws -> WorkoutBatchSyncResponse {
        guard client.isEnabled else { throw SupabaseSyncError.syncDisabled }
        let token = try accessToken(from: authState)

        switch route {
        case .edgeFunction:
            return try decodeWorkoutBatchResponse(
                try await client.invokeFunction("sync-workout-batch", payload: encoder.encode(payload), authToken: token)
            )
        case .rpc:
            return try decodeWorkoutBatchResponse(
                try await client.callRPC("pt3_sync_workout_batch", payload: encoder.encode(payload), authToken: token)
            )
        case .directUpsertFallback:
            let batch = WorkoutSyncBatch(
                session: payload.session,
                exercises: payload.exercises,
                sets: payload.sets,
                idempotencyKeys: payload.entityIdempotencyKeys
            )
            let result = try await upsertWorkoutBatch(batch, authState: authState)
            return WorkoutBatchSyncResponse(
                status: .succeeded,
                batchId: payload.batchId,
                remoteMappings: result.remoteIDMappings.map {
                    RemoteEntityMapping(
                        entityType: $0.entityType.rawValue,
                        clientGeneratedId: $0.clientGeneratedId,
                        remoteId: $0.remoteId,
                        updatedAt: $0.serverUpdatedAt
                    )
                }
            )
        }
    }

    private func upsertReceipts(for items: [SyncQueueItem], authToken: String) async throws {
        let receipts = items.map {
            SupabaseSyncMutationReceiptDTO(
                userId: $0.userId,
                clientMutationId: $0.id,
                idempotencyKey: $0.idempotencyKey,
                entityType: $0.entityType.rawValue,
                entityClientId: $0.entityClientId,
                operation: $0.operation.rawValue,
                appliedAt: Date(),
                resultStatus: "applied",
                resultHash: nil
            )
        }
        guard !receipts.isEmpty else { return }
        _ = try await client.upsertRawJSON(try receipts.map { try encoder.encode($0) }, table: SupabaseSyncEntityType.syncMutationReceiptTableName, authToken: authToken)
    }

    private func accessToken(from authState: AuthSyncState) throws -> String {
        switch authState {
        case .authenticated(_, let accessToken):
            return accessToken
        case .tokenExpired:
            throw SupabaseSyncError.tokenExpired
        case .syncDisabled, .offlineOnly:
            throw SupabaseSyncError.syncDisabled
        case .restoring:
            throw SupabaseSyncError.unauthenticated
        case .unauthenticated:
            throw SupabaseSyncError.unauthenticated
        case .error(let message):
            throw SupabaseSyncError.remoteRejected(message)
        }
    }

    private func decodeWorkoutBatchResponse(_ http: SupabaseHTTPResult) throws -> WorkoutBatchSyncResponse {
        if http.statusCode == 401 || http.statusCode == 403 {
            throw SupabaseSyncError.unauthenticated
        }
        if (500...599).contains(http.statusCode) {
            throw SupabaseSyncError.remoteRetryableFailure("Workout batch server error \(http.statusCode).")
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let response = try decoder.decode(WorkoutBatchSyncResponse.self, from: http.data)

        if (200...299).contains(http.statusCode) || http.statusCode == 400 {
            return response
        }

        throw SupabaseSyncError.remoteRejected("Workout batch sync rejected with status \(http.statusCode).")
    }
}

private extension SupabaseSyncMutationReceiptDTO {
    init?(idempotencyKey: String, appliedAt: Date) {
        let parts = idempotencyKey.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 4 else { return nil }
        self.init(
            userId: parts[0],
            clientMutationId: UUID().uuidString,
            idempotencyKey: idempotencyKey,
            entityType: parts[1],
            entityClientId: parts[2],
            operation: parts[3],
            appliedAt: appliedAt,
            resultStatus: "applied",
            resultHash: nil
        )
    }
}

extension SupabaseSyncEntityType {
    public var tableName: String {
        switch self {
        case .profile: "profiles"
        case .bodyMetricSnapshot: "body_metric_snapshots"
        case .workoutSession: "workout_sessions"
        case .workoutExercise: "workout_exercises"
        case .workoutSet: "workout_sets"
        case .recoveryMetric: "recovery_metrics"
        case .muscleAnalyticsSnapshot: "muscle_analytics_snapshots"
        case .coachRecommendation: "coach_recommendations"
        case .dailyTrainingDecision: "daily_training_decisions"
        case .cardioPrescription: "cardio_prescriptions"
        case .personalizationModelState: "personalization_model_states"
        }
    }

    static var syncMutationReceiptTableName: String {
        "sync_mutation_receipts"
    }
}
