import Foundation
import PT3Core

public enum AnalysisRunType: String, Codable, Sendable {
    case muscleAnalytics = "muscle_analytics"
    case dataQuality = "data_quality"
    case recommendationAudit = "recommendation_audit"
    case outcomeLabeling = "outcome_labeling"
    case featureExtraction = "feature_extraction"
    case fullUserRecompute = "full_user_recompute"
}

public enum AnalysisRunStatus: String, Codable, Sendable {
    case queued
    case running
    case succeeded
    case failed
    case cancelled
}

public enum AnalysisTrigger: String, Codable, Sendable {
    case userAction = "user_action"
    case workoutSync = "workout_sync"
    case scheduledJob = "scheduled_job"
    case manualAdmin = "manual_admin"
    case migration
    case test
}

public struct AnalysisEngineVersion: Codable, Equatable, Sendable {
    public var engineName: String
    public var engineVersion: String
    public var scienceRuleVersion: String
    public var exerciseSeedVersion: String?
    public var personalizationModelVersion: String?
    public var active: Bool

    public init(
        engineName: String = "server-analysis",
        engineVersion: String = "server-analysis-v1",
        scienceRuleVersion: String = "pt3-science-v1",
        exerciseSeedVersion: String? = "pt3-seed-v1",
        personalizationModelVersion: String? = nil,
        active: Bool = true
    ) {
        self.engineName = engineName
        self.engineVersion = engineVersion
        self.scienceRuleVersion = scienceRuleVersion
        self.exerciseSeedVersion = exerciseSeedVersion
        self.personalizationModelVersion = personalizationModelVersion
        self.active = active
    }
}

public struct AnalysisRunSummary: Codable, Equatable, Sendable {
    public var id: EntityID?
    public var runType: AnalysisRunType
    public var status: AnalysisRunStatus
    public var triggeredBy: AnalysisTrigger
    public var engineVersion: String
    public var scienceRuleVersion: String
    public var confidence: Double?

    public init(
        id: EntityID? = nil,
        runType: AnalysisRunType,
        status: AnalysisRunStatus,
        triggeredBy: AnalysisTrigger,
        engineVersion: String,
        scienceRuleVersion: String,
        confidence: Double? = nil
    ) {
        self.id = id
        self.runType = runType
        self.status = status
        self.triggeredBy = triggeredBy
        self.engineVersion = engineVersion
        self.scienceRuleVersion = scienceRuleVersion
        self.confidence = confidence
    }
}

public struct ServerAnalysisConfiguration: Codable, Equatable, Sendable {
    public var featureSchemaVersion: String
    public var engineVersion: AnalysisEngineVersion
    public var staleRecommendationDays: Int

    public init(
        featureSchemaVersion: String = "pt3-feature-schema-v1",
        engineVersion: AnalysisEngineVersion = AnalysisEngineVersion(),
        staleRecommendationDays: Int = 14
    ) {
        self.featureSchemaVersion = featureSchemaVersion
        self.engineVersion = engineVersion
        self.staleRecommendationDays = staleRecommendationDays
    }

    public static let standard = ServerAnalysisConfiguration()
}
