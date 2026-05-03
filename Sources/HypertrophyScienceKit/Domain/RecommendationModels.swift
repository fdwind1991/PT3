import Foundation
import PT3Core

public enum HypertrophyRecommendationType: String, Codable, CaseIterable, Sendable {
    case volumeAdjustment
    case exerciseSubstitution
    case deload
    case lightDay
    case restTimerAdjustment
    case techniqueFocus
    case frequencyAdjustment
    case lengthenedStimulusAdjustment
    case advancedMethodPolicy
}

public enum RecommendationRisk: String, Codable, CaseIterable, Sendable {
    case low
    case moderate
    case high
}

public struct HypertrophyCoachAction: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var label: String
    public var payload: [String: String]

    public init(id: String = UUID().uuidString, label: String, payload: [String: String] = [:]) {
        self.id = id
        self.label = label
        self.payload = payload
    }
}

public struct CoachRecommendation: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var type: HypertrophyRecommendationType
    public var priority: Int
    public var targetMuscle: MuscleId?
    public var targetExercise: EntityID?
    public var title: String
    public var shortExplanation: String
    public var detectedSignals: [String]
    public var recommendedAction: HypertrophyCoachAction
    public var expectedEffect: String
    public var risk: RecommendationRisk
    public var confidence: Double
    public var evidenceGrade: EvidenceGrade
    public var userCanAccept: Bool
    public var userCanDismiss: Bool
    public var alternativeActions: [HypertrophyCoachAction]

    public init(
        id: String = UUID().uuidString,
        type: HypertrophyRecommendationType,
        priority: Int,
        targetMuscle: MuscleId? = nil,
        targetExercise: EntityID? = nil,
        title: String,
        shortExplanation: String,
        detectedSignals: [String],
        recommendedAction: HypertrophyCoachAction,
        expectedEffect: String,
        risk: RecommendationRisk,
        confidence: Double,
        evidenceGrade: EvidenceGrade,
        userCanAccept: Bool = true,
        userCanDismiss: Bool = true,
        alternativeActions: [HypertrophyCoachAction] = []
    ) {
        self.id = id
        self.type = type
        self.priority = priority
        self.targetMuscle = targetMuscle
        self.targetExercise = targetExercise
        self.title = title
        self.shortExplanation = shortExplanation
        self.detectedSignals = detectedSignals
        self.recommendedAction = recommendedAction
        self.expectedEffect = expectedEffect
        self.risk = risk
        self.confidence = confidence.hsClamped01()
        self.evidenceGrade = evidenceGrade
        self.userCanAccept = userCanAccept
        self.userCanDismiss = userCanDismiss
        self.alternativeActions = alternativeActions
    }
}
