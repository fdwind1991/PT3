import Foundation
import PT3Core

public struct ExerciseStimulusProfileSeedRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(exerciseId)-\(muscleId)-\(role.rawValue)" }
    public var exerciseId: String
    public var muscleId: String
    public var role: MuscleRole
    public var contributionCoefficient: Double
    public var directnessCoefficient: Double
    public var lengthenedStimulusCoefficient: Double
    public var shortenedStimulusCoefficient: Double
    public var regionalBias: MuscleRegion
    public var fatigueCostLocal: Double
    public var fatigueCostSystemic: Double
    public var limitingFactorRisk: SeedLimitingFactor
    public var confidence: Double
    public var evidenceGrade: ExerciseSeedEvidenceGrade
    public var evidenceTags: [EvidenceTag]
    public var uncertaintyNotes: String
    public var lastReviewedYear: Int
    public var needsHumanReview: Bool

    public init(
        exerciseId: String,
        muscleId: String,
        role: MuscleRole,
        contributionCoefficient: Double,
        directnessCoefficient: Double,
        lengthenedStimulusCoefficient: Double,
        shortenedStimulusCoefficient: Double,
        regionalBias: MuscleRegion,
        fatigueCostLocal: Double,
        fatigueCostSystemic: Double,
        limitingFactorRisk: SeedLimitingFactor,
        confidence: Double,
        evidenceGrade: ExerciseSeedEvidenceGrade,
        evidenceTags: [EvidenceTag],
        uncertaintyNotes: String,
        lastReviewedYear: Int,
        needsHumanReview: Bool
    ) {
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.role = role
        self.contributionCoefficient = contributionCoefficient.seedClamped01()
        self.directnessCoefficient = directnessCoefficient.seedClamped01()
        self.lengthenedStimulusCoefficient = lengthenedStimulusCoefficient.seedClamped01()
        self.shortenedStimulusCoefficient = shortenedStimulusCoefficient.seedClamped01()
        self.regionalBias = regionalBias
        self.fatigueCostLocal = fatigueCostLocal.seedClamped10()
        self.fatigueCostSystemic = fatigueCostSystemic.seedClamped10()
        self.limitingFactorRisk = limitingFactorRisk
        self.confidence = confidence.seedClamped01()
        self.evidenceGrade = evidenceGrade
        self.evidenceTags = evidenceTags
        self.uncertaintyNotes = uncertaintyNotes
        self.lastReviewedYear = lastReviewedYear
        self.needsHumanReview = needsHumanReview
    }
}

public struct RawStimulusProfileSeedFile: Codable, Equatable, Sendable {
    public var defaultsAreEstimates: Bool
    public var coefficientPolicy: String
    public var overrides: [ExerciseStimulusProfileSeedRecord]

    public init(
        defaultsAreEstimates: Bool,
        coefficientPolicy: String,
        overrides: [ExerciseStimulusProfileSeedRecord]
    ) {
        self.defaultsAreEstimates = defaultsAreEstimates
        self.coefficientPolicy = coefficientPolicy
        self.overrides = overrides
    }
}
