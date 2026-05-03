import Foundation
import PT3Core

public struct MuscleSeedRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var group: SeedMuscleGroup
    public var region: MuscleRegion
    public var parentMuscleId: String?
    public var confidence: Double
    public var evidenceGrade: ExerciseSeedEvidenceGrade
    public var evidenceTags: [EvidenceTag]
    public var uncertaintyNotes: String
    public var lastReviewedYear: Int
    public var needsHumanReview: Bool

    public init(
        id: String,
        name: String,
        group: SeedMuscleGroup,
        region: MuscleRegion,
        parentMuscleId: String? = nil,
        confidence: Double,
        evidenceGrade: ExerciseSeedEvidenceGrade,
        evidenceTags: [EvidenceTag],
        uncertaintyNotes: String,
        lastReviewedYear: Int,
        needsHumanReview: Bool
    ) {
        self.id = id
        self.name = name
        self.group = group
        self.region = region
        self.parentMuscleId = parentMuscleId
        self.confidence = confidence.seedClamped01()
        self.evidenceGrade = evidenceGrade
        self.evidenceTags = evidenceTags
        self.uncertaintyNotes = uncertaintyNotes
        self.lastReviewedYear = lastReviewedYear
        self.needsHumanReview = needsHumanReview
    }

    public init(core: Muscle) {
        self.init(
            id: core.id,
            name: core.name,
            group: SeedMuscleGroup(core: core.group, muscleId: core.id),
            region: MuscleRegion.infer(from: core.id),
            parentMuscleId: core.parentMuscleId,
            confidence: 0.82,
            evidenceGrade: .biomechanicsModel,
            evidenceTags: [.anatomyModel, .biomechanicsModel],
            uncertaintyNotes: "Anatomical grouping is stable; individual regional response still needs personalization.",
            lastReviewedYear: 2026,
            needsHumanReview: false
        )
    }
}
