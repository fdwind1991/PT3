import Foundation
import PT3Core

public struct SupabaseSyncConfiguration: Codable, Equatable, Sendable {
    public var maxAttempts: Int
    public var baseRetryDelaySeconds: TimeInterval
    public var maxRetryDelaySeconds: TimeInterval
    public var workoutHighPriority: Int
    public var normalPriority: Int
    public var lowPriority: Int

    public init(
        maxAttempts: Int = 6,
        baseRetryDelaySeconds: TimeInterval = 30,
        maxRetryDelaySeconds: TimeInterval = 3_600,
        workoutHighPriority: Int = 100,
        normalPriority: Int = 50,
        lowPriority: Int = 10
    ) {
        self.maxAttempts = max(1, maxAttempts)
        self.baseRetryDelaySeconds = max(1, baseRetryDelaySeconds)
        self.maxRetryDelaySeconds = max(baseRetryDelaySeconds, maxRetryDelaySeconds)
        self.workoutHighPriority = workoutHighPriority
        self.normalPriority = normalPriority
        self.lowPriority = lowPriority
    }

    public static let standard = SupabaseSyncConfiguration()

    public func priority(for entityType: SupabaseSyncEntityType) -> Int {
        switch entityType {
        case .workoutSession, .workoutExercise, .workoutSet:
            workoutHighPriority
        case .profile, .bodyMetricSnapshot, .recoveryMetric, .coachRecommendation, .dailyTrainingDecision, .cardioPrescription:
            normalPriority
        case .muscleAnalyticsSnapshot, .personalizationModelState:
            lowPriority
        }
    }
}
