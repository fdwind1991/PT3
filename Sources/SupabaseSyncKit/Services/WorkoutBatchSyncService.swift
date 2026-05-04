import Foundation
import PT3Core

public struct WorkoutBatchSyncService: Sendable {
    private let mapper: WorkoutSyncMapper
    private let remoteRepository: any RemoteSyncRepository

    public init(mapper: WorkoutSyncMapper = WorkoutSyncMapper(), remoteRepository: any RemoteSyncRepository) {
        self.mapper = mapper
        self.remoteRepository = remoteRepository
    }

    public func makeBatch(from session: WorkoutSession) -> WorkoutSyncBatch {
        mapper.batch(from: session)
    }

    public func sync(session: WorkoutSession, authState: AuthSyncState, consent: SyncConsentState) async throws -> RemoteUpsertResult {
        guard consent.workoutSyncEnabled else {
            throw SupabaseSyncError.consentRequired("Workout sync is disabled.")
        }
        let batch = mapper.batch(from: session)
        return try await remoteRepository.upsertWorkoutBatch(batch, authState: authState)
    }
}
