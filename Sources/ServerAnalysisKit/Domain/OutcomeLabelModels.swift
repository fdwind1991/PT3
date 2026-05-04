import Foundation

public enum PerformanceOutcome: String, Codable, Sendable {
    case improved
    case maintained
    case declined
    case insufficientData = "insufficient_data"
}

public enum FatigueOutcome: String, Codable, Sendable {
    case low
    case normal
    case high
    case excessive
    case insufficientData = "insufficient_data"
}

public enum PainOutcome: String, Codable, Sendable {
    case none
    case mild
    case concerning
    case severe
    case unknown
}

public enum AdherenceOutcome: String, Codable, Sendable {
    case completed
    case partiallyCompleted = "partially_completed"
    case skipped
    case modified
    case unknown
}

public struct ServerOutcomeEvidence: Codable, Equatable, Sendable {
    public var baselineE1RM: Double?
    public var nextE1RM: Double?
    public var nextSessionRPE: Double?
    public var maxPainScore: Double?
    public var accepted: Bool
    public var completed: Bool

    public init(
        baselineE1RM: Double? = nil,
        nextE1RM: Double? = nil,
        nextSessionRPE: Double? = nil,
        maxPainScore: Double? = nil,
        accepted: Bool = false,
        completed: Bool = false
    ) {
        self.baselineE1RM = baselineE1RM
        self.nextE1RM = nextE1RM
        self.nextSessionRPE = nextSessionRPE
        self.maxPainScore = maxPainScore
        self.accepted = accepted
        self.completed = completed
    }
}

public struct RecommendationOutcomeLabel: Codable, Equatable, Sendable {
    public var performanceOutcome: PerformanceOutcome
    public var fatigueOutcome: FatigueOutcome
    public var painOutcome: PainOutcome
    public var adherenceOutcome: AdherenceOutcome
    public var compositeRewardScore: Double
    public var confidence: Double
    public var explanation: String

    public init(
        performanceOutcome: PerformanceOutcome,
        fatigueOutcome: FatigueOutcome,
        painOutcome: PainOutcome,
        adherenceOutcome: AdherenceOutcome,
        compositeRewardScore: Double,
        confidence: Double,
        explanation: String
    ) {
        self.performanceOutcome = performanceOutcome
        self.fatigueOutcome = fatigueOutcome
        self.painOutcome = painOutcome
        self.adherenceOutcome = adherenceOutcome
        self.compositeRewardScore = compositeRewardScore
        self.confidence = confidence
        self.explanation = explanation
    }
}
