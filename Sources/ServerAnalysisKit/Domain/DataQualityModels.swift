import Foundation
import PT3Core

public enum DataQualitySeverity: String, Codable, Sendable {
    case info
    case warning
    case blocking
}

public enum DataQualityStatus: String, Codable, Sendable {
    case clean
    case warnings
    case blockingIssues = "blocking_issues"
    case needsReview = "needs_review"
}

public struct ServerWorkoutSessionRecord: Codable, Equatable, Sendable {
    public var id: EntityID
    public var clientGeneratedId: EntityID
    public var startedAt: Date?
    public var endedAt: Date?
    public var source: String?

    public init(id: EntityID, clientGeneratedId: EntityID, startedAt: Date?, endedAt: Date? = nil, source: String? = nil) {
        self.id = id
        self.clientGeneratedId = clientGeneratedId
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.source = source
    }
}

public struct ServerWorkoutExerciseRecord: Codable, Equatable, Sendable {
    public var id: EntityID
    public var clientGeneratedId: EntityID
    public var sessionClientId: EntityID
    public var exerciseId: EntityID?
    public var exerciseOrder: Int

    public init(id: EntityID, clientGeneratedId: EntityID, sessionClientId: EntityID, exerciseId: EntityID?, exerciseOrder: Int) {
        self.id = id
        self.clientGeneratedId = clientGeneratedId
        self.sessionClientId = sessionClientId
        self.exerciseId = exerciseId
        self.exerciseOrder = exerciseOrder
    }
}

public struct ServerWorkoutSetRecord: Codable, Equatable, Sendable {
    public var id: EntityID
    public var clientGeneratedId: EntityID
    public var workoutExerciseClientId: EntityID
    public var setNumber: Int
    public var loadKg: Double?
    public var reps: Int?
    public var rir: Double?
    public var rpe: Double?
    public var completedAt: Date?
    public var estimatedOneRepMax: Double?
    public var painScore: Double?

    public init(
        id: EntityID,
        clientGeneratedId: EntityID,
        workoutExerciseClientId: EntityID,
        setNumber: Int,
        loadKg: Double? = nil,
        reps: Int? = nil,
        rir: Double? = nil,
        rpe: Double? = nil,
        completedAt: Date? = nil,
        estimatedOneRepMax: Double? = nil,
        painScore: Double? = nil
    ) {
        self.id = id
        self.clientGeneratedId = clientGeneratedId
        self.workoutExerciseClientId = workoutExerciseClientId
        self.setNumber = setNumber
        self.loadKg = loadKg
        self.reps = reps
        self.rir = rir
        self.rpe = rpe
        self.completedAt = completedAt
        self.estimatedOneRepMax = estimatedOneRepMax
        self.painScore = painScore
    }
}

public struct ServerBodyMetricRecord: Codable, Equatable, Sendable {
    public var id: EntityID
    public var clientGeneratedId: EntityID
    public var measuredAt: Date
    public var bodyMassKg: Double?
    public var heightCm: Double?

    public init(id: EntityID, clientGeneratedId: EntityID, measuredAt: Date, bodyMassKg: Double? = nil, heightCm: Double? = nil) {
        self.id = id
        self.clientGeneratedId = clientGeneratedId
        self.measuredAt = measuredAt
        self.bodyMassKg = bodyMassKg
        self.heightCm = heightCm
    }
}

public struct ServerRecoveryMetricRecord: Codable, Equatable, Sendable {
    public var id: EntityID
    public var clientGeneratedId: EntityID
    public var hrvSDNN: Double?
    public var restingHeartRate: Double?
    public var sleepDurationMinutes: Int?
    public var healthKitDerived: Bool
    public var cloudSyncAllowed: Bool

    public init(
        id: EntityID,
        clientGeneratedId: EntityID,
        hrvSDNN: Double? = nil,
        restingHeartRate: Double? = nil,
        sleepDurationMinutes: Int? = nil,
        healthKitDerived: Bool = false,
        cloudSyncAllowed: Bool = false
    ) {
        self.id = id
        self.clientGeneratedId = clientGeneratedId
        self.hrvSDNN = hrvSDNN
        self.restingHeartRate = restingHeartRate
        self.sleepDurationMinutes = sleepDurationMinutes
        self.healthKitDerived = healthKitDerived
        self.cloudSyncAllowed = cloudSyncAllowed
    }
}

public struct DataQualityIssue: Codable, Equatable, Sendable {
    public var entityType: String
    public var entityClientId: EntityID?
    public var issueType: String
    public var severity: DataQualitySeverity
    public var fieldName: String?
    public var message: String

    public init(
        entityType: String,
        entityClientId: EntityID? = nil,
        issueType: String,
        severity: DataQualitySeverity,
        fieldName: String? = nil,
        message: String
    ) {
        self.entityType = entityType
        self.entityClientId = entityClientId
        self.issueType = issueType
        self.severity = severity
        self.fieldName = fieldName
        self.message = message
    }
}

public struct DataQualityReport: Codable, Equatable, Sendable {
    public var issues: [DataQualityIssue]
    public var score: Double
    public var status: DataQualityStatus

    public init(issues: [DataQualityIssue], score: Double, status: DataQualityStatus) {
        self.issues = issues
        self.score = score
        self.status = status
    }
}

public struct DataQualityInput: Codable, Equatable, Sendable {
    public var sessions: [ServerWorkoutSessionRecord]
    public var exercises: [ServerWorkoutExerciseRecord]
    public var sets: [ServerWorkoutSetRecord]
    public var bodyMetrics: [ServerBodyMetricRecord]
    public var recoveryMetrics: [ServerRecoveryMetricRecord]

    public init(
        sessions: [ServerWorkoutSessionRecord] = [],
        exercises: [ServerWorkoutExerciseRecord] = [],
        sets: [ServerWorkoutSetRecord] = [],
        bodyMetrics: [ServerBodyMetricRecord] = [],
        recoveryMetrics: [ServerRecoveryMetricRecord] = []
    ) {
        self.sessions = sessions
        self.exercises = exercises
        self.sets = sets
        self.bodyMetrics = bodyMetrics
        self.recoveryMetrics = recoveryMetrics
    }
}
