import Foundation
import PT3Core

public enum AuthSyncState: Equatable, Sendable {
    case offlineOnly
    case unauthenticated
    case authenticated(userId: EntityID, accessToken: String)
    case tokenExpired
    case syncDisabled
    case error(String)

    public var userId: EntityID? {
        if case .authenticated(let userId, _) = self { return userId }
        return nil
    }
}

public enum SupabaseSyncError: Error, Equatable, Sendable {
    case syncDisabled
    case unauthenticated
    case tokenExpired
    case missingConfiguration
    case consentRequired(String)
    case encodingFailed
    case networkUnavailable
    case remoteRejected(String)
}

public struct SupabaseRemoteIDMapping: Codable, Equatable, Sendable {
    public var entityType: SupabaseSyncEntityType
    public var clientGeneratedId: EntityID
    public var remoteId: EntityID
    public var serverUpdatedAt: Date?

    public init(entityType: SupabaseSyncEntityType, clientGeneratedId: EntityID, remoteId: EntityID, serverUpdatedAt: Date? = nil) {
        self.entityType = entityType
        self.clientGeneratedId = clientGeneratedId
        self.remoteId = remoteId
        self.serverUpdatedAt = serverUpdatedAt
    }
}

public struct RemoteUpsertResult: Codable, Equatable, Sendable {
    public var acceptedIdempotencyKeys: [String]
    public var remoteIDMappings: [SupabaseRemoteIDMapping]
    public var serverTime: Date

    public init(acceptedIdempotencyKeys: [String], remoteIDMappings: [SupabaseRemoteIDMapping] = [], serverTime: Date = Date()) {
        self.acceptedIdempotencyKeys = acceptedIdempotencyKeys
        self.remoteIDMappings = remoteIDMappings
        self.serverTime = serverTime
    }
}

public struct WorkoutSyncBatch: Codable, Equatable, Sendable {
    public var session: SupabaseWorkoutSessionDTO
    public var exercises: [SupabaseWorkoutExerciseDTO]
    public var sets: [SupabaseWorkoutSetDTO]
    public var idempotencyKeys: [String]

    public init(session: SupabaseWorkoutSessionDTO, exercises: [SupabaseWorkoutExerciseDTO], sets: [SupabaseWorkoutSetDTO], idempotencyKeys: [String]) {
        self.session = session
        self.exercises = exercises
        self.sets = sets
        self.idempotencyKeys = idempotencyKeys
    }
}
