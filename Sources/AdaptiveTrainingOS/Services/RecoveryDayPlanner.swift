import Foundation
import HypertrophyScienceKit

public struct RecoveryDayPlan: Codable, Equatable, Sendable {
    public var trainingType: DailyTrainingType
    public var recoveryAction: RecoveryAction
    public var priority: TrainingDayPriority
    public var explanation: String
    public var allowLightCardio: Bool

    public init(
        trainingType: DailyTrainingType,
        recoveryAction: RecoveryAction,
        priority: TrainingDayPriority,
        explanation: String,
        allowLightCardio: Bool
    ) {
        self.trainingType = trainingType
        self.recoveryAction = recoveryAction
        self.priority = priority
        self.explanation = explanation
        self.allowLightCardio = allowLightCardio
    }
}

public struct RecoveryDayPlanner: Sendable {
    public var configuration: AdaptiveTrainingConfiguration

    public init(configuration: AdaptiveTrainingConfiguration = .standard) {
        self.configuration = configuration
    }

    public func plan(context: AdaptiveTrainingContext) -> RecoveryDayPlan {
        let fatigue = context.neuromuscularProfile
        let readiness = context.readinessDecision.classification
        let soreness = context.recoveryContext?.sorenessGlobal ?? 0
        let pain = context.recoveryContext?.painScore ?? 0
        let biomarkersStacked = context.readinessDecision.blockingSignals.count >= 3
        let multiMuscleDrop = fatigue.detectedSignals.contains("prestatiedaling in meerdere spiergroepen")

        if fatigue.globalNeuromuscularFatigueScore >= configuration.decision.excessiveNeuromuscularScore
            || (readiness == .deloadRecommended && biomarkersStacked && (multiMuscleDrop || pain > configuration.decision.painBlock))
            || (soreness >= 8.5 && pain > configuration.decision.painBlock) {
            return RecoveryDayPlan(
                trainingType: .fullRest,
                recoveryAction: .fullRest,
                priority: .mustDo,
                explanation: "Volledige rust is vandaag de meest productieve keuze: meerdere herstelsignalen staan ongunstig en zware training levert waarschijnlijk weinig extra spiergroei op.",
                allowLightCardio: false
            )
        }

        if readiness == .low || fatigue.globalNeuromuscularFatigueScore >= configuration.decision.highNeuromuscularScore {
            return RecoveryDayPlan(
                trainingType: .cardioRecovery,
                recoveryAction: .recoveryWalk,
                priority: .recommended,
                explanation: "Zware hypertrofie heeft lage verwachte opbrengst, maar rustige beweging kan herstel en routine ondersteunen.",
                allowLightCardio: true
            )
        }

        if readiness == .caution || soreness >= 6 {
            return RecoveryDayPlan(
                trainingType: .activeRecovery,
                recoveryAction: .mobility,
                priority: .optional,
                explanation: "Houd de dag licht: optionele sets vermijden, bewegen op lage intensiteit en morgen opnieuw beoordelen.",
                allowLightCardio: true
            )
        }

        return RecoveryDayPlan(
            trainingType: .unscheduledOptional,
            recoveryAction: .extendRestTimers,
            priority: .optional,
            explanation: "Geen herstelblokkade gevonden; training blijft optioneel afhankelijk van spierstatus en tijd.",
            allowLightCardio: true
        )
    }
}

