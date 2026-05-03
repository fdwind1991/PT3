import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public struct SafePolicyGuardrailService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func evaluate(_ action: TrainingActionCandidate, context: GuardrailEvaluationContext) -> GuardrailResult {
        if action.actionType == .addVolume && context.currentWeeklyVolume + Double(action.proposedSetDelta) > context.estimatedMRV {
            return blocked("volume_above_mrv", action: action, explanation: "Extra volume zou boven de persoonlijke MRV-schatting komen.")
        }

        if context.hrvOnlySignal && action.actionType == .deload {
            return blocked("hrv_only_deload", action: action, explanation: "HRV alleen mag geen deload triggeren; er ontbreken ondersteunende performance- of hersteldata.")
        }

        if proposesFailureOnHighRiskLift(action, context: context) {
            return blocked("rir0_high_neural_lift", action: action, explanation: "RIR 0 op zware deadlift-, squat- of hinge-patronen wordt standaard geblokkeerd.")
        }

        if action.proposedCardioType == .intervals &&
            (context.lowerBodyFatigue >= configuration.guardrails.highLowerBodyFatigue ||
             context.cardioInterferenceRisk >= configuration.guardrails.highInterferenceRisk ||
             (context.daysUntilHeavyLegTraining ?? 99) <= 1) {
            let replacement = replacing(action, with: .addRecoveryWalk, cardioType: .recoveryWalk, reason: "Intervals gedowngraded naar wandelen door lower-body/interference risico.")
            return GuardrailResult(
                decision: .downgraded,
                reason: "hiit_lower_body_interference",
                replacementAction: replacement,
                explanation: "HIIT is vandaag te interferentiegevoelig; een herstelwandeling houdt cardio laag-risico."
            )
        }

        if context.painScore >= configuration.guardrails.highPainScore && isAggressive(action.actionType) {
            return blocked("high_pain_aggressive_action", action: action, explanation: "Pijnscore is hoog; agressieve personalisatie wordt geblokkeerd.")
        }

        if context.energyPhase == .deficit,
           (context.weightLossRatePercentPerWeek ?? 0) >= configuration.guardrails.aggressiveWeightLossPercent,
           context.strengthDeclining,
           action.actionType == .addVolume {
            return blocked("deficit_strength_decline_add_volume", action: action, explanation: "In een agressieve deficit met dalende kracht wordt extra volume niet als eerste optie gebruikt.")
        }

        if context.systemicFatigue >= configuration.guardrails.highSystemicFatigue && (action.actionType == .addVolume || action.actionType == .increaseFrequency) {
            return blocked("systemic_fatigue_blocks_volume", action: action, explanation: "Systemische vermoeidheid is hoog; het model mag nu geen extra volume toevoegen.")
        }

        if context.localRecoveryDebt >= configuration.guardrails.highLocalRecoveryDebt && (action.actionType == .addVolume || action.actionType == .increaseFrequency) {
            return blocked("local_recovery_debt_blocks_volume", action: action, explanation: "Lokale recovery debt is hoog; extra volume voor deze spier wordt geblokkeerd.")
        }

        if context.evidenceRuleViolation {
            return blocked("evidence_rule_violation", action: action, explanation: "De voorgestelde personalisatie botst met een evidence guardrail.")
        }

        if !context.dataThresholdMet || context.modelConfidence < configuration.guardrails.lowConfidenceBlock {
            if isAggressive(action.actionType) {
                let replacement = replacing(action, with: .maintainVolume, cardioType: nil, reason: "Lage confidence; behoud defaults.")
                return GuardrailResult(
                    decision: .downgraded,
                    reason: "low_confidence_aggressive_personalization",
                    replacementAction: replacement,
                    explanation: "Nog onvoldoende persoonlijke data voor agressieve personalisatie; evidence-informed defaults blijven leidend."
                )
            }
        }

        return GuardrailResult(decision: .allowed, reason: "allowed", explanation: "De actie blijft binnen evidence- en safety-guardrails.")
    }

    private func proposesFailureOnHighRiskLift(_ action: TrainingActionCandidate, context: GuardrailEvaluationContext) -> Bool {
        guard let rir = action.proposedRIR, rir <= 0 else { return false }
        let name = (context.exerciseName ?? action.targetExerciseId ?? "").lowercased()
        let highRiskKeywords = ["deadlift", "romanian", "rdl", "good morning", "squat", "hinge"]
        return highRiskKeywords.contains { name.contains($0) }
    }

    private func isAggressive(_ actionType: TrainingActionType) -> Bool {
        switch actionType {
        case .addVolume, .increaseFrequency, .adjustRIR, .addLengthenedStimulus, .addCardioBase:
            return true
        case .maintainVolume, .reduceVolume, .decreaseFrequency, .swapExercise, .keepExercise, .reduceFailureExposure, .reduceAxialLoading, .addRecoveryWalk, .deload, .fullRest:
            return false
        }
    }

    private func blocked(_ reason: String, action: TrainingActionCandidate, explanation: String) -> GuardrailResult {
        GuardrailResult(decision: .blocked, reason: reason, explanation: explanation)
    }

    private func replacing(_ action: TrainingActionCandidate, with actionType: TrainingActionType, cardioType: CardioPrescriptionType?, reason: String) -> TrainingActionCandidate {
        TrainingActionCandidate(
            userId: action.userId,
            date: action.date,
            actionType: actionType,
            targetMuscleId: action.targetMuscleId,
            targetExerciseId: action.targetExerciseId,
            proposedWorkoutId: action.proposedWorkoutId,
            expectedReward: min(action.expectedReward, 15),
            expectedRisk: min(action.expectedRisk, 30),
            guardrailStatus: .downgraded,
            modelConfidence: action.modelConfidence,
            reason: reason,
            proposedSetDelta: 0,
            proposedRIR: nil,
            proposedCardioType: cardioType
        )
    }
}

public struct TrainingActionBanditService: Sendable {
    public var configuration: PersonalizedLearningConfiguration
    public var guardrailService: SafePolicyGuardrailService

    public init(
        configuration: PersonalizedLearningConfiguration = .standard,
        guardrailService: SafePolicyGuardrailService = SafePolicyGuardrailService()
    ) {
        self.configuration = configuration
        self.guardrailService = guardrailService
    }

    public func selectAction(
        candidates: [TrainingActionCandidate],
        states: [ContextualBanditState],
        contextClusterId: String,
        guardrailContext: GuardrailEvaluationContext
    ) -> TrainingActionCandidate? {
        let evaluated = candidates.compactMap { candidate -> (TrainingActionCandidate, GuardrailResult)? in
            let result = guardrailService.evaluate(candidate, context: guardrailContext)
            if result.decision == .blocked { return nil }
            return (result.replacementAction ?? candidateWithStatus(candidate, result: result), result)
        }
        guard !evaluated.isEmpty else { return nil }

        let explorationAllowed = explorationAllowed(context: guardrailContext)
        return evaluated
            .map { candidate, _ in
                let state = states.first { $0.actionType == candidate.actionType && $0.contextClusterId == contextClusterId }
                let score = actionScore(candidate: candidate, state: state, explorationAllowed: explorationAllowed)
                return (candidate, score)
            }
            .sorted { $0.1 > $1.1 }
            .first?
            .0
    }

    public func updateState(
        state: ContextualBanditState,
        outcome: TrainingOutcomeLabel
    ) -> ContextualBanditState {
        let reward = outcome.compositeRewardScore
        let priorN = Double(max(1, state.timesSelected))
        let posteriorMean = ((state.posteriorMeanReward * priorN) + reward) / (priorN + 1)
        let success = reward > 10 && outcome.painOutcome != .concerning && outcome.painOutcome != .severe
        let variance = max(0.05, state.posteriorVariance * (success ? 0.86 : 1.08))
        return ContextualBanditState(
            userId: state.userId,
            actionType: state.actionType,
            contextClusterId: state.contextClusterId,
            posteriorMeanReward: posteriorMean,
            posteriorVariance: variance,
            timesSelected: state.timesSelected + 1,
            timesSucceeded: state.timesSucceeded + (success ? 1 : 0),
            timesFailed: state.timesFailed + (success ? 0 : 1),
            lastSelectedAt: Date(),
            confidence: min(0.9, state.confidence + (success ? 0.05 : 0.02))
        )
    }

    private func candidateWithStatus(_ candidate: TrainingActionCandidate, result: GuardrailResult) -> TrainingActionCandidate {
        TrainingActionCandidate(
            id: candidate.id,
            userId: candidate.userId,
            date: candidate.date,
            actionType: candidate.actionType,
            targetMuscleId: candidate.targetMuscleId,
            targetExerciseId: candidate.targetExerciseId,
            proposedWorkoutId: candidate.proposedWorkoutId,
            expectedReward: candidate.expectedReward,
            expectedRisk: candidate.expectedRisk,
            guardrailStatus: result.decision == .allowed ? .allowed : .downgraded,
            modelConfidence: candidate.modelConfidence,
            reason: candidate.reason,
            proposedSetDelta: candidate.proposedSetDelta,
            proposedRIR: candidate.proposedRIR,
            proposedCardioType: candidate.proposedCardioType
        )
    }

    private func explorationAllowed(context: GuardrailEvaluationContext) -> Bool {
        guard context.painScore < configuration.guardrails.highPainScore else { return false }
        guard context.readinessClassification != .deloadRecommended else { return false }
        guard context.cardioInterferenceRisk < configuration.guardrails.highInterferenceRisk else { return false }
        guard context.systemicFatigue < configuration.guardrails.highSystemicFatigue else { return false }
        return true
    }

    private func actionScore(candidate: TrainingActionCandidate, state: ContextualBanditState?, explorationAllowed: Bool) -> Double {
        let learnedReward = state?.posteriorMeanReward ?? candidate.expectedReward
        let uncertainty = sqrt(state?.posteriorVariance ?? 1)
        let explorationBonus = explorationAllowed ? uncertainty * configuration.bandit.ucbExplorationScale * 10 : 0
        let confidencePenalty = (1 - candidate.modelConfidence) * 8
        return learnedReward + candidate.expectedReward * 0.35 + explorationBonus - candidate.expectedRisk * 0.55 - confidencePenalty
    }
}

public struct PersonalizedRecommendation: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var action: TrainingActionCandidate
    public var title: String
    public var explanation: String
    public var expectedBenefit: String
    public var expectedRisk: String
    public var confidence: Double
    public var guardrailResult: GuardrailResult
    public var fallbackAction: TrainingActionCandidate?
    public var userCanAccept: Bool
    public var userCanDismiss: Bool

    public init(
        id: EntityID = UUID().uuidString,
        action: TrainingActionCandidate,
        title: String,
        explanation: String,
        expectedBenefit: String,
        expectedRisk: String,
        confidence: Double,
        guardrailResult: GuardrailResult,
        fallbackAction: TrainingActionCandidate? = nil,
        userCanAccept: Bool = true,
        userCanDismiss: Bool = true
    ) {
        self.id = id
        self.action = action
        self.title = title
        self.explanation = explanation
        self.expectedBenefit = expectedBenefit
        self.expectedRisk = expectedRisk
        self.confidence = confidence.plClamped01()
        self.guardrailResult = guardrailResult
        self.fallbackAction = fallbackAction
        self.userCanAccept = userCanAccept
        self.userCanDismiss = userCanDismiss
    }
}

public struct RecommendationPersonalizationService: Sendable {
    public var guardrailService: SafePolicyGuardrailService
    public var explanationService: LearningExplanationService

    public init(
        guardrailService: SafePolicyGuardrailService = SafePolicyGuardrailService(),
        explanationService: LearningExplanationService = LearningExplanationService()
    ) {
        self.guardrailService = guardrailService
        self.explanationService = explanationService
    }

    public func personalize(
        action: TrainingActionCandidate,
        snapshot: LearningFeatureSnapshot,
        muscleState: PersonalizedMuscleModelState?,
        exerciseState: PersonalizedExerciseModelState?,
        guardrailContext: GuardrailEvaluationContext
    ) -> PersonalizedRecommendation {
        let guardrail = guardrailService.evaluate(action, context: guardrailContext)
        let finalAction = guardrail.replacementAction ?? action
        return PersonalizedRecommendation(
            action: finalAction,
            title: title(for: finalAction),
            explanation: explanationService.explainRecommendation(
                action: finalAction,
                snapshot: snapshot,
                muscleState: muscleState,
                exerciseState: exerciseState,
                guardrailResult: guardrail
            ),
            expectedBenefit: expectedBenefit(for: finalAction),
            expectedRisk: guardrail.decision == .allowed ? "Risico blijft binnen ingestelde guardrails." : guardrail.explanation,
            confidence: min(finalAction.modelConfidence, min(muscleState?.confidence ?? finalAction.modelConfidence, exerciseState?.confidence ?? finalAction.modelConfidence)),
            guardrailResult: guardrail,
            fallbackAction: guardrail.replacementAction,
            userCanAccept: guardrail.decision != .blocked,
            userCanDismiss: true
        )
    }

    private func title(for action: TrainingActionCandidate) -> String {
        switch action.actionType {
        case .addVolume: return "Personaliseer volume voorzichtig"
        case .reduceVolume: return "Verlaag volume op basis van herstelrespons"
        case .maintainVolume: return "Behoud huidige effectieve dosis"
        case .increaseFrequency: return "Verhoog frequentie zonder per-sessie volume te stapelen"
        case .decreaseFrequency: return "Verlaag frequentie tijdelijk"
        case .swapExercise: return "Vervang oefening op basis van respons"
        case .keepExercise: return "Behoud oefening"
        case .adjustRIR: return "Pas RIR-target aan"
        case .reduceFailureExposure: return "Verminder failure exposure"
        case .addLengthenedStimulus: return "Voeg lengthened stimulus toe"
        case .reduceAxialLoading: return "Verlaag axiale belasting"
        case .addCardioBase: return "Voeg low-interference cardio toe"
        case .addRecoveryWalk: return "Plan herstelwandeling"
        case .deload: return "Plan deload/light week"
        case .fullRest: return "Kies volledige rust als training"
        }
    }

    private func expectedBenefit(for action: TrainingActionCandidate) -> String {
        switch action.actionType {
        case .swapExercise, .reduceAxialLoading:
            return "Betere stimulus-to-fatigue zonder de doelspier te laten vallen."
        case .reduceFailureExposure, .reduceVolume, .deload, .fullRest:
            return "Lagere herstelbelasting en betere kans om performance te stabiliseren."
        case .addRecoveryWalk, .addCardioBase:
            return "Ondersteunt work capacity met lage hypertrofie-interferentie."
        default:
            return "Kalibreert de rule-based aanbeveling naar je persoonlijke respons."
        }
    }
}

public struct LearningExplanationService: Sendable {
    public init() {}

    public func explainRecommendation(
        action: TrainingActionCandidate,
        snapshot: LearningFeatureSnapshot,
        muscleState: PersonalizedMuscleModelState?,
        exerciseState: PersonalizedExerciseModelState?,
        guardrailResult: GuardrailResult
    ) -> String {
        var parts: [String] = []
        if let muscleState {
            parts.append("Je model schat voor deze spier een productieve zone rond \(rounded(muscleState.estimatedMAVMin))-\(rounded(muscleState.estimatedMAVMax)) effectieve sets met confidence \(percentage(muscleState.confidence)).")
        } else {
            parts.append("Er is nog onvoldoende spier-specifieke personalisatie; evidence-informed defaults blijven leidend.")
        }
        if let exerciseState {
            parts.append("Voor deze oefening staat de persoonlijke status op \(exerciseState.keepRotateRemove.rawValue), met fatigue \(rounded(exerciseState.personalizedFatigueCost))/10 en pain risk \(rounded(exerciseState.personalizedJointStressRisk))/10.")
        }
        parts.append("De feature snapshot gebruikt schema \(snapshot.featureSchemaVersion) en bevat geen ruwe HealthKit-samples.")
        if guardrailResult.decision != .allowed {
            parts.append("Guardrail toegepast: \(guardrailResult.explanation)")
        }
        parts.append("Deze aanbeveling is reviewable; het model mag geen black-box schema opleggen.")
        return parts.joined(separator: " ")
    }

    public func explainLowConfidence(reason: String) -> String {
        "Nog onvoldoende persoonlijke data voor sterke personalisatie. \(reason) Evidence rules blijven de safety authority."
    }

    private func rounded(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    private func percentage(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }
}
