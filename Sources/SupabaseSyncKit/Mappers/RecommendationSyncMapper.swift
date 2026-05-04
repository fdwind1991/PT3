import Foundation
import PT3Core
import AdaptiveTrainingOS

public struct RecommendationSyncMapper: Sendable {
    private let encoder: JSONEncoder

    public init() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
    }

    public func dto(from recommendation: CoachRecommendation, confidence: Double? = nil, evidenceGrade: String? = nil) -> SupabaseCoachRecommendationDTO {
        let actionJSON = (try? String(data: encoder.encode(recommendation.action), encoding: .utf8)) ?? "{}"
        return SupabaseCoachRecommendationDTO(
            userId: recommendation.userId,
            clientGeneratedId: recommendation.id,
            recommendationType: recommendation.type.rawValue,
            priority: "\(recommendation.priority)",
            title: recommendation.title,
            explanation: recommendation.explanation,
            action: actionJSON,
            confidence: confidence,
            evidenceGrade: evidenceGrade,
            accepted: recommendation.accepted,
            dismissed: recommendation.dismissed
        )
    }

    public func dto(from decision: DailyTrainingDecision) -> SupabaseDailyTrainingDecisionDTO {
        SupabaseDailyTrainingDecisionDTO(
            userId: decision.userId,
            clientGeneratedId: decision.id,
            decisionDate: decision.date,
            selectedTrainingType: decision.selectedTrainingType.rawValue,
            priority: decision.priority.rawValue,
            confidence: decision.confidence.syncNumericValue,
            readinessClassification: decision.readinessClassification.rawValue,
            expectedStimulus: decision.expectedStimulus,
            expectedFatigueCost: decision.expectedFatigueCost,
            interferenceRisk: decision.interferenceRisk,
            explanation: decision.explanation,
            acceptedByUser: decision.acceptedByUser,
            completed: decision.completed
        )
    }

    public func dto(from prescription: CardioPrescription) -> SupabaseCardioPrescriptionDTO {
        SupabaseCardioPrescriptionDTO(
            userId: prescription.userId,
            clientGeneratedId: prescription.id,
            prescriptionDate: prescription.date,
            cardioType: prescription.type.rawValue,
            goal: prescription.goal.rawValue,
            durationMinutes: prescription.durationMinutes,
            targetHeartRateMin: prescription.targetHeartRateMin,
            targetHeartRateMax: prescription.targetHeartRateMax,
            targetZone: prescription.targetZone,
            targetRPE: Double(prescription.targetRPE.min + prescription.targetRPE.max) / 2,
            preferredTiming: prescription.preferredTiming.rawValue,
            interferenceRisk: prescription.interferenceRisk,
            lowerBodyFatigueRisk: prescription.lowerBodyFatigueRisk,
            explanation: prescription.explanation,
            completed: prescription.completed
        )
    }
}

private extension TrainingDecisionConfidence {
    var syncNumericValue: Double {
        switch self {
        case .low: 0.33
        case .moderate: 0.66
        case .high: 0.9
        }
    }
}
