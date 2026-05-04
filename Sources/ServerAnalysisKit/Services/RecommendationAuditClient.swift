import Foundation

public struct ServerRecommendationAuditEngine: Sendable {
    private let configuration: ServerAnalysisConfiguration

    public init(configuration: ServerAnalysisConfiguration = .standard) {
        self.configuration = configuration
    }

    public func audit(_ recommendation: ServerRecommendationRecord, now: Date = Date()) -> RecommendationAuditResult {
        var guardrails: [RecommendationGuardrailAudit] = []
        if recommendation.title?.isEmpty != false {
            guardrails.append(.init(key: "title_present", status: .warning, message: "Recommendation title is missing."))
        }
        if recommendation.explanation?.isEmpty != false {
            guardrails.append(.init(key: "explanation_present", status: .warning, message: "Recommendation explanation is missing."))
        }
        if recommendation.action?.isEmpty != false {
            guardrails.append(.init(key: "action_present", status: .warning, message: "Recommendation action is missing."))
        }
        if recommendation.confidence == nil || recommendation.confidence.map({ $0 < 0 || $0 > 1 }) == true {
            guardrails.append(.init(key: "confidence_present", status: .warning, message: "Recommendation confidence is missing or outside 0...1."))
        }
        if recommendation.evidenceGrade?.isEmpty != false {
            guardrails.append(.init(key: "evidence_grade_present", status: .warning, message: "Evidence grade is missing."))
        }

        let combined = [
            recommendation.title,
            recommendation.explanation,
            recommendation.action
        ]
            .compactMap { $0?.lowercased() }
            .joined(separator: " ")

        if isHRVOnlyDeload(combined) {
            guardrails.append(.init(key: "no_hrv_only_deload", status: .blocked, message: "Deload cannot be based on HRV alone."))
        }
        if containsHighRiskHingeFailure(combined) {
            guardrails.append(.init(key: "no_failure_on_high_risk_hinge", status: .blocked, message: "High-risk hinge/squat failure recommendation needs blocking review."))
        }
        if combined.contains("recovery limited") && containsAny(combined, ["add volume", "extra volume", "volume verhogen", "+ sets"]) {
            guardrails.append(.init(key: "no_volume_increase_when_recovery_limited", status: .blocked, message: "Volume increase conflicts with recovery-limited signal."))
        }
        if combined.contains("hiit") && containsAny(combined, ["legs", "quads", "lower-body", "benen", "fatigue", "vermoeid"]) {
            guardrails.append(.init(key: "no_hiit_near_heavy_legs_when_fatigued", status: .blocked, message: "HIIT near fatigued heavy legs should be blocked."))
        }
        if recommendation.confidence ?? 0 > 0.8 && combined.contains("insufficient data") {
            guardrails.append(.init(key: "no_high_confidence_without_minimum_data", status: .blocked, message: "High confidence conflicts with insufficient data."))
        }

        let staleInterval = TimeInterval(configuration.staleRecommendationDays * 24 * 60 * 60)
        let isStale = now.timeIntervalSince(recommendation.createdAt) > staleInterval && !recommendation.accepted
        let status: RecommendationAuditStatus
        if isStale {
            status = .stale
        } else if guardrails.contains(where: { $0.status == .blocked }) {
            status = .guardrailViolation
        } else if guardrails.contains(where: { $0.status == .warning }) {
            status = .warning
        } else {
            status = .valid
            guardrails.append(.init(key: "recommendation_audit_baseline", status: .passed, message: "Baseline recommendation audit checks passed."))
        }

        return RecommendationAuditResult(
            auditStatus: status,
            guardrails: guardrails,
            confidence: min(1, max(0, recommendation.confidence ?? 0.3))
        )
    }

    private func isHRVOnlyDeload(_ text: String) -> Bool {
        text.contains("hrv")
            && text.contains("deload")
            && !containsAny(text, ["sleep", "slaap", "rhr", "rusthartslag", "performance", "prestatie", "soreness", "readiness", "herstel"])
    }

    private func containsHighRiskHingeFailure(_ text: String) -> Bool {
        containsAny(text, ["deadlift", "rdl", "hinge", "squat"])
            && containsAny(text, ["rir 0", "failure", "falen"])
    }

    private func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.contains($0) }
    }
}
