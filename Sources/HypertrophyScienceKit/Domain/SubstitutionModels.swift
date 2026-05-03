import Foundation
import PT3Core

public struct ExerciseResponseHistory: Codable, Equatable, Sendable {
    public var exerciseId: EntityID
    public var performanceTrend: PerformanceTrend
    public var averagePainScore: Double
    public var averageTechniqueScore: Double
    public var adherenceScore: Double
    public var userPreferenceScore: Double

    public init(
        exerciseId: EntityID,
        performanceTrend: PerformanceTrend = .insufficientData,
        averagePainScore: Double = 0,
        averageTechniqueScore: Double = 0.8,
        adherenceScore: Double = 1,
        userPreferenceScore: Double = 0.7
    ) {
        self.exerciseId = exerciseId
        self.performanceTrend = performanceTrend
        self.averagePainScore = averagePainScore.hsClamped(to: 0...10)
        self.averageTechniqueScore = averageTechniqueScore.hsClamped01()
        self.adherenceScore = adherenceScore.hsClamped01()
        self.userPreferenceScore = userPreferenceScore.hsClamped01()
    }
}

public struct ExerciseSubstitutionRequest: Sendable {
    public var currentExerciseId: EntityID
    public var targetMuscleId: MuscleId
    public var candidateExerciseIds: [EntityID]
    public var availableEquipment: [Equipment]
    public var injuryConstraints: [String]
    public var reason: PlateauLikelyCause?
    public var currentMuscleVolume: MuscleVolumeSummary?
    public var currentBiomechanics: ExerciseBiomechanics?
    public var responseHistory: [EntityID: ExerciseResponseHistory]
    public var userCanPerform: Set<EntityID>
    public var preferLengthenedStimulus: Bool
    public var preferLowerJointStress: Bool
    public var preferLowerStabilityDemand: Bool

    public init(
        currentExerciseId: EntityID,
        targetMuscleId: MuscleId,
        candidateExerciseIds: [EntityID],
        availableEquipment: [Equipment],
        injuryConstraints: [String] = [],
        reason: PlateauLikelyCause? = nil,
        currentMuscleVolume: MuscleVolumeSummary? = nil,
        currentBiomechanics: ExerciseBiomechanics? = nil,
        responseHistory: [EntityID: ExerciseResponseHistory] = [:],
        userCanPerform: Set<EntityID> = [],
        preferLengthenedStimulus: Bool = false,
        preferLowerJointStress: Bool = false,
        preferLowerStabilityDemand: Bool = false
    ) {
        self.currentExerciseId = currentExerciseId
        self.targetMuscleId = targetMuscleId
        self.candidateExerciseIds = candidateExerciseIds
        self.availableEquipment = availableEquipment
        self.injuryConstraints = injuryConstraints
        self.reason = reason
        self.currentMuscleVolume = currentMuscleVolume
        self.currentBiomechanics = currentBiomechanics
        self.responseHistory = responseHistory
        self.userCanPerform = userCanPerform
        self.preferLengthenedStimulus = preferLengthenedStimulus
        self.preferLowerJointStress = preferLowerJointStress
        self.preferLowerStabilityDemand = preferLowerStabilityDemand
    }
}

public struct ExerciseSubstitutionCandidate: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID { exerciseId }
    public var exerciseId: EntityID
    public var score: Double
    public var detectedSignals: [String]
    public var expectedEffect: String
    public var risk: RecommendationRisk
    public var evidenceGrade: EvidenceGrade

    public init(
        exerciseId: EntityID,
        score: Double,
        detectedSignals: [String],
        expectedEffect: String,
        risk: RecommendationRisk,
        evidenceGrade: EvidenceGrade
    ) {
        self.exerciseId = exerciseId
        self.score = score.hsClamped01()
        self.detectedSignals = detectedSignals
        self.expectedEffect = expectedEffect
        self.risk = risk
        self.evidenceGrade = evidenceGrade
    }
}
