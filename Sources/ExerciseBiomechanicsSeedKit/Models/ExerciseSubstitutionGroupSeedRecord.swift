import Foundation

public struct ExerciseSubstitutionGroupSeedRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var displayName: String
    public var targetMuscles: [String]
    public var regionalBias: [MuscleRegion]
    public var defaultGoal: String
    public var exercises: [String]
    public var preferredForLowReadiness: [String]
    public var preferredForHighStimulus: [String]
    public var preferredForLowJointStress: [String]
    public var preferredForLengthenedStimulus: [String]
    public var preferredForShortenedStimulus: [String]
    public var avoidWhenPainJoint: [String]
    public var notes: String
    public var confidence: Double
    public var evidenceGrade: ExerciseSeedEvidenceGrade
    public var evidenceTags: [EvidenceTag]
    public var uncertaintyNotes: String
    public var lastReviewedYear: Int
    public var needsHumanReview: Bool

    public init(
        id: String,
        displayName: String,
        targetMuscles: [String],
        regionalBias: [MuscleRegion],
        defaultGoal: String,
        exercises: [String],
        preferredForLowReadiness: [String],
        preferredForHighStimulus: [String],
        preferredForLowJointStress: [String],
        preferredForLengthenedStimulus: [String],
        preferredForShortenedStimulus: [String],
        avoidWhenPainJoint: [String],
        notes: String,
        confidence: Double,
        evidenceGrade: ExerciseSeedEvidenceGrade,
        evidenceTags: [EvidenceTag],
        uncertaintyNotes: String,
        lastReviewedYear: Int,
        needsHumanReview: Bool
    ) {
        self.id = id
        self.displayName = displayName
        self.targetMuscles = targetMuscles.seedUniquedPreservingOrder()
        self.regionalBias = regionalBias.seedUniquedPreservingOrder()
        self.defaultGoal = defaultGoal
        self.exercises = exercises.seedUniquedPreservingOrder()
        self.preferredForLowReadiness = preferredForLowReadiness.seedUniquedPreservingOrder()
        self.preferredForHighStimulus = preferredForHighStimulus.seedUniquedPreservingOrder()
        self.preferredForLowJointStress = preferredForLowJointStress.seedUniquedPreservingOrder()
        self.preferredForLengthenedStimulus = preferredForLengthenedStimulus.seedUniquedPreservingOrder()
        self.preferredForShortenedStimulus = preferredForShortenedStimulus.seedUniquedPreservingOrder()
        self.avoidWhenPainJoint = avoidWhenPainJoint.seedUniquedPreservingOrder()
        self.notes = notes
        self.confidence = confidence.seedClamped01()
        self.evidenceGrade = evidenceGrade
        self.evidenceTags = evidenceTags
        self.uncertaintyNotes = uncertaintyNotes
        self.lastReviewedYear = lastReviewedYear
        self.needsHumanReview = needsHumanReview
    }
}

public struct RawSubstitutionGroupSeedFile: Codable, Equatable, Sendable {
    public var defaultPolicy: String
    public var overrides: [ExerciseSubstitutionGroupSeedRecord]

    public init(defaultPolicy: String, overrides: [ExerciseSubstitutionGroupSeedRecord]) {
        self.defaultPolicy = defaultPolicy
        self.overrides = overrides
    }
}
