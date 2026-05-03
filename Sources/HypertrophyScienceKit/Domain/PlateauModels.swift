import Foundation
import PT3Core

public enum PlateauScope: String, Codable, CaseIterable, Sendable {
    case exercise
    case muscle
    case movementPattern
}

public enum PlateauLikelyCause: String, Codable, CaseIterable, Sendable {
    case underdosed
    case overdosed
    case recoveryLimited
    case exerciseMismatch
    case techniqueLimited
    case jointStressLimited
    case nutritionLimited
    case normalVariation
    case insufficientData
}

public struct PerformanceExposure: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var date: Date
    public var exerciseId: EntityID
    public var muscleIds: [MuscleId]
    public var loadKg: Double
    public var reps: Int
    public var estimatedOneRepMax: Double
    public var averageRIR: Double?
    public var sessionRPE: Double?
    public var adherenceScore: Double
    public var hadDeloadConfounder: Bool
    public var techniqueScore: Double?
    public var painScore: Double?

    public init(
        id: String = UUID().uuidString,
        date: Date,
        exerciseId: EntityID,
        muscleIds: [MuscleId],
        loadKg: Double,
        reps: Int,
        estimatedOneRepMax: Double,
        averageRIR: Double?,
        sessionRPE: Double? = nil,
        adherenceScore: Double = 1,
        hadDeloadConfounder: Bool = false,
        techniqueScore: Double? = nil,
        painScore: Double? = nil
    ) {
        self.id = id
        self.date = date
        self.exerciseId = exerciseId
        self.muscleIds = muscleIds
        self.loadKg = loadKg
        self.reps = reps
        self.estimatedOneRepMax = estimatedOneRepMax
        self.averageRIR = averageRIR
        self.sessionRPE = sessionRPE
        self.adherenceScore = adherenceScore.hsClamped01()
        self.hadDeloadConfounder = hadDeloadConfounder
        self.techniqueScore = techniqueScore?.hsClamped01()
        self.painScore = painScore?.hsClamped(to: 0...10)
    }
}

public struct PlateauEvent: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var scope: PlateauScope
    public var confidence: Double
    public var exposuresWithoutProgress: Int
    public var performanceTrend: PerformanceTrend
    public var e1RMTrend: Double
    public var repsAtLoadTrend: Double
    public var rirReliability: Double
    public var volumeContext: MuscleTargetStatus
    public var recoveryContext: ReadinessClassification
    public var likelyCause: PlateauLikelyCause
    public var recommendedActions: [HypertrophyCoachAction]
    public var targetExercise: EntityID?
    public var targetMuscle: MuscleId?
    public var explanation: String

    public init(
        id: String = UUID().uuidString,
        scope: PlateauScope,
        confidence: Double,
        exposuresWithoutProgress: Int,
        performanceTrend: PerformanceTrend,
        e1RMTrend: Double,
        repsAtLoadTrend: Double,
        rirReliability: Double,
        volumeContext: MuscleTargetStatus,
        recoveryContext: ReadinessClassification,
        likelyCause: PlateauLikelyCause,
        recommendedActions: [HypertrophyCoachAction],
        targetExercise: EntityID? = nil,
        targetMuscle: MuscleId? = nil,
        explanation: String
    ) {
        self.id = id
        self.scope = scope
        self.confidence = confidence.hsClamped01()
        self.exposuresWithoutProgress = exposuresWithoutProgress
        self.performanceTrend = performanceTrend
        self.e1RMTrend = e1RMTrend
        self.repsAtLoadTrend = repsAtLoadTrend
        self.rirReliability = rirReliability.hsClamped01()
        self.volumeContext = volumeContext
        self.recoveryContext = recoveryContext
        self.likelyCause = likelyCause
        self.recommendedActions = recommendedActions
        self.targetExercise = targetExercise
        self.targetMuscle = targetMuscle
        self.explanation = explanation
    }
}
