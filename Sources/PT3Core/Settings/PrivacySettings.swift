import Foundation

public struct PrivacySettings: Codable, Equatable, Sendable {
    public var useHealthDataLocallyOnly: Bool
    public var allowHealthDataSync: Bool
    public var allowWorkoutWriteToHealthKit: Bool
    public var allowAnalyticsExport: Bool

    public init(
        useHealthDataLocallyOnly: Bool = true,
        allowHealthDataSync: Bool = false,
        allowWorkoutWriteToHealthKit: Bool = false,
        allowAnalyticsExport: Bool = true
    ) {
        self.useHealthDataLocallyOnly = useHealthDataLocallyOnly
        self.allowHealthDataSync = allowHealthDataSync
        self.allowWorkoutWriteToHealthKit = allowWorkoutWriteToHealthKit
        self.allowAnalyticsExport = allowAnalyticsExport
    }
}

public struct DataExportManifest: Codable, Equatable, Sendable {
    public var userProfile: UserProfile?
    public var sessions: [WorkoutSession]
    public var recoveryMetrics: [RecoveryMetric]
    public var recommendations: [CoachRecommendation]
    public var generatedAt: Date

    public init(
        userProfile: UserProfile?,
        sessions: [WorkoutSession],
        recoveryMetrics: [RecoveryMetric],
        recommendations: [CoachRecommendation],
        generatedAt: Date = Date()
    ) {
        self.userProfile = userProfile
        self.sessions = sessions
        self.recoveryMetrics = recoveryMetrics
        self.recommendations = recommendations
        self.generatedAt = generatedAt
    }
}
