import Foundation

public struct ServerOutcomeLabelingEngine: Sendable {
    public init() {}

    public func label(_ evidence: ServerOutcomeEvidence) -> RecommendationOutcomeLabel {
        let performance: PerformanceOutcome
        if let baseline = evidence.baselineE1RM, let next = evidence.nextE1RM {
            if next > baseline * 1.01 {
                performance = .improved
            } else if next < baseline * 0.97 {
                performance = .declined
            } else {
                performance = .maintained
            }
        } else {
            performance = .insufficientData
        }

        let fatigue: FatigueOutcome
        if let rpe = evidence.nextSessionRPE {
            fatigue = rpe >= 9 ? .high : rpe <= 6 ? .low : .normal
        } else {
            fatigue = .insufficientData
        }

        let pain: PainOutcome
        if let painScore = evidence.maxPainScore {
            if painScore > 7 {
                pain = .severe
            } else if painScore > 4 {
                pain = .concerning
            } else if painScore > 0 {
                pain = .mild
            } else {
                pain = .none
            }
        } else {
            pain = .unknown
        }

        let adherence: AdherenceOutcome = evidence.completed ? .completed : evidence.accepted ? .modified : .unknown
        var reward: Double = 0
        switch performance {
        case .improved: reward += 35
        case .maintained: reward += 15
        case .declined: reward -= 20
        case .insufficientData: reward -= 5
        }
        switch fatigue {
        case .low, .normal: reward += 10
        case .high: reward -= 10
        case .excessive: reward -= 30
        case .insufficientData: reward -= 5
        }
        switch pain {
        case .severe: reward -= 60
        case .concerning: reward -= 30
        case .mild: reward -= 8
        case .none: reward += 5
        case .unknown: reward -= 5
        }
        if adherence == .completed { reward += 10 }

        let knownSignals = [
            evidence.baselineE1RM != nil && evidence.nextE1RM != nil,
            evidence.nextSessionRPE != nil,
            evidence.maxPainScore != nil,
            evidence.accepted || evidence.completed
        ].filter { $0 }.count

        return RecommendationOutcomeLabel(
            performanceOutcome: performance,
            fatigueOutcome: fatigue,
            painOutcome: pain,
            adherenceOutcome: adherence,
            compositeRewardScore: min(100, max(-100, reward)),
            confidence: Double(knownSignals) / 4.0,
            explanation: knownSignals == 0
                ? "Insufficient subsequent data for outcome labeling."
                : "Outcome label uses rule-based performance, fatigue, pain and adherence proxies."
        )
    }
}
