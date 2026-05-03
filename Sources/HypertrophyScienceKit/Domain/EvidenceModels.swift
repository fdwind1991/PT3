import Foundation

public enum EvidenceGrade: String, Codable, CaseIterable, Sendable {
    case strongMetaAnalysis
    case moderateMetaAnalysis
    case emergingHumanEvidence
    case mechanisticPlausibility
    case coachingHeuristic
    case insufficientEvidence
}

public struct EvidenceRule: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var description: String
    public var evidenceGrade: EvidenceGrade
    public var confidence: Double
    public var lastReviewedYear: Int
    public var sourceCategory: String
    public var isUserFacing: Bool

    public init(
        id: String,
        title: String,
        description: String,
        evidenceGrade: EvidenceGrade,
        confidence: Double,
        lastReviewedYear: Int,
        sourceCategory: String,
        isUserFacing: Bool
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.evidenceGrade = evidenceGrade
        self.confidence = confidence.hsClamped01()
        self.lastReviewedYear = lastReviewedYear
        self.sourceCategory = sourceCategory
        self.isUserFacing = isUserFacing
    }
}
