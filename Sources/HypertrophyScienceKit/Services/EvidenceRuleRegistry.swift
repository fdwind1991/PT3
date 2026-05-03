import Foundation

public struct EvidenceRuleRegistry: Sendable {
    public let rules: [EvidenceRule]

    public init(rules: [EvidenceRule] = EvidenceRuleRegistry.defaultRules) {
        self.rules = rules
    }

    public func rule(id: String) -> EvidenceRule? {
        rules.first { $0.id == id }
    }

    public func userFacingRules() -> [EvidenceRule] {
        rules.filter(\.isUserFacing)
    }

    public static let defaultRules: [EvidenceRule] = [
        EvidenceRule(
            id: "indirect-compound-sets-fractional",
            title: "Indirect compound sets count fractionally",
            description: "Secondary muscles in compound lifts receive meaningful but not full direct-set credit.",
            evidenceGrade: .moderateMetaAnalysis,
            confidence: 0.75,
            lastReviewedYear: 2026,
            sourceCategory: "hypertrophy volume modeling",
            isUserFacing: true
        ),
        EvidenceRule(
            id: "lengthened-stimulus-tracking",
            title: "Track lengthened-biased stimulus separately",
            description: "Long-muscle-length loading is tracked as a separate hypertrophy signal instead of blindly inflating total volume.",
            evidenceGrade: .emergingHumanEvidence,
            confidence: 0.70,
            lastReviewedYear: 2026,
            sourceCategory: "exercise biomechanics and hypertrophy",
            isUserFacing: true
        ),
        EvidenceRule(
            id: "hrv-not-deload-alone",
            title: "HRV alone cannot trigger deload",
            description: "HRV is supportive context. Deload decisions require multiple converging recovery or performance signals.",
            evidenceGrade: .moderateMetaAnalysis,
            confidence: 0.85,
            lastReviewedYear: 2026,
            sourceCategory: "autoregulation",
            isUserFacing: true
        ),
        EvidenceRule(
            id: "failure-fatigue-natural",
            title: "Repeated failure has a higher recovery cost for natural lifters",
            description: "Failure exposure is useful selectively, especially on stable isolations, but repeated failure raises local and systemic fatigue.",
            evidenceGrade: .moderateMetaAnalysis,
            confidence: 0.78,
            lastReviewedYear: 2026,
            sourceCategory: "natural bodybuilding programming",
            isUserFacing: true
        ),
        EvidenceRule(
            id: "pain-substitute-not-push-through",
            title: "Pain above threshold shifts the decision toward substitution",
            description: "Pain reduces usable stimulus confidence and raises joint-stress risk; pushing through is not a hypertrophy default.",
            evidenceGrade: .coachingHeuristic,
            confidence: 0.80,
            lastReviewedYear: 2026,
            sourceCategory: "injury risk management",
            isUserFacing: true
        ),
        EvidenceRule(
            id: "volume-not-alone",
            title: "Volume is interpreted with recovery and performance",
            description: "Effective sets are not treated as truth without trend, soreness, pain, and recovery context.",
            evidenceGrade: .moderateMetaAnalysis,
            confidence: 0.82,
            lastReviewedYear: 2026,
            sourceCategory: "programming decision model",
            isUserFacing: true
        ),
        EvidenceRule(
            id: "deficit-lowers-mrv",
            title: "Energy deficit lowers recoverable volume",
            description: "During meaningful weight loss, progression expectations, failure exposure, and MRV estimates are reduced.",
            evidenceGrade: .coachingHeuristic,
            confidence: 0.72,
            lastReviewedYear: 2026,
            sourceCategory: "contest prep and cutting constraints",
            isUserFacing: true
        )
    ]
}
