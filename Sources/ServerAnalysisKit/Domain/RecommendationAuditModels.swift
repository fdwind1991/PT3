import Foundation
import PT3Core

public enum RecommendationAuditStatus: String, Codable, Sendable {
    case valid
    case warning
    case guardrailViolation = "guardrail_violation"
    case insufficientData = "insufficient_data"
    case stale
}

public enum GuardrailAuditStatus: String, Codable, Sendable {
    case passed
    case warning
    case blocked
}

public struct ServerRecommendationRecord: Codable, Equatable, Sendable {
    public var id: EntityID?
    public var clientGeneratedId: EntityID
    public var recommendationType: String?
    public var title: String?
    public var explanation: String?
    public var action: String?
    public var confidence: Double?
    public var evidenceGrade: String?
    public var accepted: Bool
    public var dismissed: Bool
    public var createdAt: Date

    public init(
        id: EntityID? = nil,
        clientGeneratedId: EntityID,
        recommendationType: String? = nil,
        title: String? = nil,
        explanation: String? = nil,
        action: String? = nil,
        confidence: Double? = nil,
        evidenceGrade: String? = nil,
        accepted: Bool = false,
        dismissed: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.clientGeneratedId = clientGeneratedId
        self.recommendationType = recommendationType
        self.title = title
        self.explanation = explanation
        self.action = action
        self.confidence = confidence
        self.evidenceGrade = evidenceGrade
        self.accepted = accepted
        self.dismissed = dismissed
        self.createdAt = createdAt
    }
}

public struct RecommendationGuardrailAudit: Codable, Equatable, Sendable {
    public var key: String
    public var status: GuardrailAuditStatus
    public var message: String

    public init(key: String, status: GuardrailAuditStatus, message: String) {
        self.key = key
        self.status = status
        self.message = message
    }
}

public struct RecommendationAuditResult: Codable, Equatable, Sendable {
    public var auditStatus: RecommendationAuditStatus
    public var guardrails: [RecommendationGuardrailAudit]
    public var confidence: Double

    public init(auditStatus: RecommendationAuditStatus, guardrails: [RecommendationGuardrailAudit], confidence: Double) {
        self.auditStatus = auditStatus
        self.guardrails = guardrails
        self.confidence = confidence
    }
}
