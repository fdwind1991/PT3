import Foundation
import PT3Core

public struct WorkoutBatchSyncService: Sendable {
    private let mapper: WorkoutSyncMapper
    private let remoteRepository: any RemoteSyncRepository
    private let mappingStore: (any RemoteEntityMappingStore)?

    public init(
        mapper: WorkoutSyncMapper = WorkoutSyncMapper(),
        remoteRepository: any RemoteSyncRepository,
        mappingStore: (any RemoteEntityMappingStore)? = nil
    ) {
        self.mapper = mapper
        self.remoteRepository = remoteRepository
        self.mappingStore = mappingStore
    }

    public func makeBatch(from session: WorkoutSession) -> WorkoutSyncBatch {
        mapper.batch(from: session)
    }

    public func buildBatchPayload(session: WorkoutSession, deviceId: String? = nil, sentAt: Date = Date()) -> WorkoutBatchSyncPayload {
        let batch = mapper.batch(from: session)
        let batchId = UUID(uuidString: session.syncMetadata.clientGeneratedId)?.uuidString ?? UUID().uuidString
        return WorkoutBatchSyncPayload(
            batchId: batchId,
            idempotencyKey: "\(session.userId):workoutBatch:\(session.syncMetadata.clientGeneratedId):upsert",
            deviceId: deviceId,
            sentAt: sentAt,
            session: batch.session,
            exercises: batch.exercises,
            sets: batch.sets
        )
    }

    public func buildBatchPayload(
        from queueItems: [SyncQueueItem],
        sessionClientId: EntityID,
        deviceId: String? = nil,
        sentAt: Date = Date()
    ) throws -> WorkoutBatchSyncPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let sessionItem = queueItems.first(where: { $0.entityType == .workoutSession && $0.entityClientId == sessionClientId }),
              let session = try? decoder.decode(SupabaseWorkoutSessionDTO.self, from: sessionItem.payloadJSON)
        else {
            throw SupabaseSyncError.remoteValidationFailed("missing_session_payload")
        }

        let exercises = queueItems
            .filter { $0.entityType == .workoutExercise && $0.sessionClientId == sessionClientId }
            .compactMap { try? decoder.decode(SupabaseWorkoutExerciseDTO.self, from: $0.payloadJSON) }
            .sorted { $0.exerciseOrder < $1.exerciseOrder }
        let exerciseIds = Set(exercises.map(\.clientGeneratedId))
        let sets = queueItems
            .filter { $0.entityType == .workoutSet }
            .compactMap { try? decoder.decode(SupabaseWorkoutSetDTO.self, from: $0.payloadJSON) }
            .filter { exerciseIds.contains($0.workoutExerciseClientId) }
            .sorted {
                if $0.workoutExerciseClientId != $1.workoutExerciseClientId {
                    return $0.workoutExerciseClientId < $1.workoutExerciseClientId
                }
                return $0.setNumber < $1.setNumber
            }

        let batchId = sessionItem.batchId ?? UUID().uuidString
        return WorkoutBatchSyncPayload(
            batchId: batchId,
            idempotencyKey: "\(session.userId):workoutBatch:\(session.clientGeneratedId):upsert",
            deviceId: deviceId,
            sentAt: sentAt,
            session: session,
            exercises: exercises,
            sets: sets
        )
    }

    public func sync(session: WorkoutSession, authState: AuthSyncState, consent: SyncConsentState) async throws -> RemoteUpsertResult {
        try await sync(
            session: session,
            authState: authState,
            consent: consent,
            route: .edgeFunction
        )
    }

    public func sync(
        session: WorkoutSession,
        authState: AuthSyncState,
        consent: SyncConsentState,
        route: WorkoutBatchSyncRoute
    ) async throws -> RemoteUpsertResult {
        guard consent.workoutSyncEnabled else {
            throw SupabaseSyncError.consentRequired("Workout sync is disabled.")
        }
        let payload = buildBatchPayload(session: session)
        let response = try await syncWorkoutBatch(payload: payload, authState: authState, consent: consent, route: route)
        guard response.isSuccessful else {
            if response.isRetryableFailure {
                throw SupabaseSyncError.remoteRetryableFailure(response.errors.first?.code ?? "retryable_batch_failure")
            }
            throw SupabaseSyncError.remoteValidationFailed(response.errors.first?.code ?? "batch_validation_failed")
        }

        return RemoteUpsertResult(
            acceptedIdempotencyKeys: payload.entityIdempotencyKeys,
            remoteIDMappings: response.remoteMappings.compactMap { mapping in
                guard let entityType = SupabaseSyncEntityType(rawValue: mapping.entityType) else { return nil }
                return SupabaseRemoteIDMapping(
                    entityType: entityType,
                    clientGeneratedId: mapping.clientGeneratedId,
                    remoteId: mapping.remoteId,
                    serverUpdatedAt: mapping.updatedAt
                )
            },
            serverTime: Date()
        )
    }

    public func syncWorkoutBatch(
        payload: WorkoutBatchSyncPayload,
        authState: AuthSyncState,
        consent: SyncConsentState,
        route: WorkoutBatchSyncRoute = .edgeFunction
    ) async throws -> WorkoutBatchSyncResponse {
        guard consent.workoutSyncEnabled else {
            throw SupabaseSyncError.consentRequired("Workout sync is disabled.")
        }
        let response = try await remoteRepository.syncWorkoutBatch(payload, authState: authState, route: route)
        try await persistRemoteMappings(from: response, userId: payload.session.userId, batchId: response.batchId ?? payload.batchId)
        return response
    }

    public func handleBatchResponse(
        _ response: WorkoutBatchSyncResponse,
        queueItems: [SyncQueueItem],
        queueService: SyncQueueService,
        now: Date = Date()
    ) async {
        if response.isSuccessful {
            try? await persistRemoteMappings(from: response)
            await queueService.markSucceeded(queueItems, now: now)
        } else if response.isRetryableFailure {
            await queueService.markFailed(queueItems, error: SupabaseSyncError.remoteRetryableFailure(response.errors.first?.code ?? "retryable_batch_failure"), now: now)
        } else {
            await queueService.markNonRetryableFailed(queueItems, reason: response.errors.first?.code ?? "batch_validation_failed", now: now)
        }
    }

    public func persistRemoteMappings(from response: WorkoutBatchSyncResponse) async throws {
        guard let mappingStore else { return }
        await mappingStore.upsert(response.remoteMappings)
    }

    public func persistRemoteMappings(from response: WorkoutBatchSyncResponse, userId: EntityID, batchId: EntityID?, now: Date = Date()) async throws {
        guard let mappingStore else { return }
        await mappingStore.upsert(response.remoteMappings, userId: userId, batchId: batchId, now: now)
    }
}
