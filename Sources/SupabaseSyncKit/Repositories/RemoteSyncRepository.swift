import Foundation

public protocol RemoteSyncRepository: Sendable {
    func upsertQueueItems(_ items: [SyncQueueItem], authState: AuthSyncState) async throws -> RemoteUpsertResult
    func upsertWorkoutBatch(_ batch: WorkoutSyncBatch, authState: AuthSyncState) async throws -> RemoteUpsertResult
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
        case .unauthenticated:
            throw SupabaseSyncError.unauthenticated
        case .error(let message):
            throw SupabaseSyncError.remoteRejected(message)
        }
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
