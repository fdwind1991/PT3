import Foundation
import PT3Core

public enum SupabaseSyncEntityType: String, Codable, CaseIterable, Sendable {
    case profile
    case bodyMetricSnapshot
    case workoutSession
    case workoutExercise
    case workoutSet
    case recoveryMetric
    case muscleAnalyticsSnapshot
    case coachRecommendation
    case dailyTrainingDecision
    case cardioPrescription
    case personalizationModelState
}

public enum SupabaseSyncOperation: String, Codable, CaseIterable, Sendable {
    case create
    case update
    case delete
    case upsert
}

public enum SyncQueueStatus: String, Codable, CaseIterable, Sendable {
    case pending
    case inFlight
    case succeeded
    case failed
    case blockedByConsent
    case blockedByAuth
    case blockedByConfig
    case waitingForRetry
}

public struct SyncQueueItem: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var entityType: SupabaseSyncEntityType
    public var entityClientId: EntityID
    public var operation: SupabaseSyncOperation
    public var payloadJSON: Data
    public var idempotencyKey: String
    public var batchId: EntityID?
    public var sessionClientId: EntityID?
    public var priority: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var nextAttemptAt: Date
    public var attemptCount: Int
    public var lastError: String?
    public var lastErrorCode: String?
    public var lastErrorMessage: String?
    public var status: SyncQueueStatus
    public var requiresHealthDataConsent: Bool
    public var requiresPersonalizationCloudConsent: Bool
    public var retryable: Bool
    public var sourceDeviceId: EntityID?
    public var completedAt: Date?

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        entityType: SupabaseSyncEntityType,
        entityClientId: EntityID,
        operation: SupabaseSyncOperation,
        payloadJSON: Data,
        idempotencyKey: String? = nil,
        batchId: EntityID? = nil,
        sessionClientId: EntityID? = nil,
        priority: Int,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        nextAttemptAt: Date = Date(),
        attemptCount: Int = 0,
        lastError: String? = nil,
        lastErrorCode: String? = nil,
        lastErrorMessage: String? = nil,
        status: SyncQueueStatus = .pending,
        requiresHealthDataConsent: Bool = false,
        requiresPersonalizationCloudConsent: Bool = false,
        retryable: Bool = true,
        sourceDeviceId: EntityID? = nil,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.userId = userId
        self.entityType = entityType
        self.entityClientId = entityClientId
        self.operation = operation
        self.payloadJSON = payloadJSON
        self.idempotencyKey = idempotencyKey ?? "\(userId):\(entityType.rawValue):\(entityClientId):\(operation.rawValue)"
        self.batchId = batchId
        self.sessionClientId = sessionClientId
        self.priority = priority
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.nextAttemptAt = nextAttemptAt
        self.attemptCount = max(0, attemptCount)
        self.lastError = lastError
        self.lastErrorCode = lastErrorCode
        self.lastErrorMessage = lastErrorMessage ?? lastError
        self.status = status
        self.requiresHealthDataConsent = requiresHealthDataConsent
        self.requiresPersonalizationCloudConsent = requiresPersonalizationCloudConsent
        self.retryable = retryable
        self.sourceDeviceId = sourceDeviceId
        self.completedAt = completedAt
    }
}

public struct SyncQueueMutationResult: Codable, Equatable, Sendable {
    public var item: SyncQueueItem
    public var blockedReason: String?

    public init(item: SyncQueueItem, blockedReason: String? = nil) {
        self.item = item
        self.blockedReason = blockedReason
    }
}
