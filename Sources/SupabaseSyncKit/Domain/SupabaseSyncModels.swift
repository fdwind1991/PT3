import Foundation
import PT3Core

public enum AuthSyncState: Equatable, Sendable {
    case offlineOnly
    case unauthenticated
    case authenticated(userId: EntityID, accessToken: String)
    case tokenExpired
    case syncDisabled
    case restoring
    case error(String)

    public var userId: EntityID? {
        if case .authenticated(let userId, _) = self { return userId }
        return nil
    }

    public var accessToken: String? {
        if case .authenticated(_, let accessToken) = self { return accessToken }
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
    case remoteValidationFailed(String)
    case remoteRetryableFailure(String)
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

public enum WorkoutBatchSyncRoute: String, Codable, Equatable, Sendable {
    case edgeFunction
    case rpc
    case directUpsertFallback
}

public enum WorkoutBatchSyncResponseStatus: String, Codable, Equatable, Sendable {
    case succeeded
    case duplicate
    case failed
}

public struct RemoteEntityMapping: Codable, Equatable, Sendable {
    public var entityType: String
    public var clientGeneratedId: EntityID
    public var remoteId: EntityID
    public var updatedAt: Date?

    public init(entityType: String, clientGeneratedId: EntityID, remoteId: EntityID, updatedAt: Date? = nil) {
        self.entityType = entityType
        self.clientGeneratedId = clientGeneratedId
        self.remoteId = remoteId
        self.updatedAt = updatedAt
    }
}

public struct WorkoutBatchSyncIssue: Codable, Equatable, Sendable {
    public var scope: String?
    public var code: String?
    public var message: String?
    public var retryable: Bool?

    public init(scope: String? = nil, code: String? = nil, message: String? = nil, retryable: Bool? = nil) {
        self.scope = scope
        self.code = code
        self.message = message
        self.retryable = retryable
    }
}

public struct WorkoutBatchSyncWarning: Codable, Equatable, Sendable {
    public var code: String?
    public var message: String?

    public init(code: String? = nil, message: String? = nil) {
        self.code = code
        self.message = message
    }
}

public struct WorkoutBatchSyncPayload: Codable, Equatable, Sendable {
    public var batchId: EntityID
    public var idempotencyKey: String
    public var deviceId: String?
    public var sentAt: Date
    public var session: SupabaseWorkoutSessionDTO
    public var exercises: [SupabaseWorkoutExerciseDTO]
    public var sets: [SupabaseWorkoutSetDTO]

    public init(
        batchId: EntityID,
        idempotencyKey: String,
        deviceId: String? = nil,
        sentAt: Date = Date(),
        session: SupabaseWorkoutSessionDTO,
        exercises: [SupabaseWorkoutExerciseDTO],
        sets: [SupabaseWorkoutSetDTO]
    ) {
        self.batchId = batchId
        self.idempotencyKey = idempotencyKey
        self.deviceId = deviceId
        self.sentAt = sentAt
        self.session = session
        self.exercises = exercises
        self.sets = sets
    }

    public var entityIdempotencyKeys: [String] {
        [entityIdempotencyKey(userId: session.userId, entityType: "workoutSession", clientGeneratedId: session.clientGeneratedId)]
            + exercises.map { entityIdempotencyKey(userId: session.userId, entityType: "workoutExercise", clientGeneratedId: $0.clientGeneratedId) }
            + sets.map { entityIdempotencyKey(userId: session.userId, entityType: "workoutSet", clientGeneratedId: $0.clientGeneratedId) }
    }

    private func entityIdempotencyKey(userId: EntityID, entityType: String, clientGeneratedId: EntityID) -> String {
        "\(userId):\(entityType):\(clientGeneratedId):upsert"
    }
}

public struct WorkoutBatchSyncResponse: Codable, Equatable, Sendable {
    public var status: WorkoutBatchSyncResponseStatus
    public var batchId: EntityID?
    public var remoteMappings: [RemoteEntityMapping]
    public var invalidationsCreated: Int
    public var warnings: [WorkoutBatchSyncWarning]
    public var errors: [WorkoutBatchSyncIssue]

    public init(
        status: WorkoutBatchSyncResponseStatus,
        batchId: EntityID? = nil,
        remoteMappings: [RemoteEntityMapping] = [],
        invalidationsCreated: Int = 0,
        warnings: [WorkoutBatchSyncWarning] = [],
        errors: [WorkoutBatchSyncIssue] = []
    ) {
        self.status = status
        self.batchId = batchId
        self.remoteMappings = remoteMappings
        self.invalidationsCreated = invalidationsCreated
        self.warnings = warnings
        self.errors = errors
    }

    public var isSuccessful: Bool {
        status == .succeeded || status == .duplicate
    }

    public var isRetryableFailure: Bool {
        errors.contains { $0.retryable == true }
    }
}

public struct SyncBatchRunDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var batchId: EntityID
    public var idempotencyKey: String
    public var status: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case batchId = "batch_id"
        case idempotencyKey = "idempotency_key"
        case status
    }
}

public struct SyncErrorLogDTO: Codable, Equatable, Sendable {
    public var userId: EntityID?
    public var batchId: EntityID?
    public var errorScope: String
    public var errorCode: String?
    public var retryable: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case batchId = "batch_id"
        case errorScope = "error_scope"
        case errorCode = "error_code"
        case retryable
    }
}

public struct SyncBatchEntityDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var batchId: EntityID
    public var entityType: String
    public var entityClientId: EntityID
    public var operation: String
    public var status: String
    public var remoteId: EntityID?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case batchId = "batch_id"
        case entityType = "entity_type"
        case entityClientId = "entity_client_id"
        case operation
        case status
        case remoteId = "remote_id"
    }
}
