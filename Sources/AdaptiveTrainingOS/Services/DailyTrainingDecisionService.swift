import Foundation
import PT3Core
import HypertrophyScienceKit

public struct DailyTrainingDecisionService: Sendable {
    public var configuration: AdaptiveTrainingConfiguration
    public var opportunityEngine: TrainingOpportunityEngine
    public var splitEngine: AdaptiveSplitEngine
    public var recoveryDayPlanner: RecoveryDayPlanner
    public var explanationService: DailyCoachExplanationService

    public init(
        configuration: AdaptiveTrainingConfiguration = .standard,
        opportunityEngine: TrainingOpportunityEngine? = nil,
        splitEngine: AdaptiveSplitEngine? = nil,
        recoveryDayPlanner: RecoveryDayPlanner? = nil,
        explanationService: DailyCoachExplanationService = DailyCoachExplanationService()
    ) {
        self.configuration = configuration
        self.opportunityEngine = opportunityEngine ?? TrainingOpportunityEngine(configuration: configuration)
        self.splitEngine = splitEngine ?? AdaptiveSplitEngine(configuration: configuration)
        self.recoveryDayPlanner = recoveryDayPlanner ?? RecoveryDayPlanner(configuration: configuration)
        self.explanationService = explanationService
    }

    public func decide(context: AdaptiveTrainingContext) -> DailyTrainingDecision {
        let blocked = opportunityEngine.blockedMuscles(context: context)
        let opportunities = opportunityEngine.scoreOpportunities(context: context)
        let recoveryPlan = recoveryDayPlanner.plan(context: context)

        if shouldForceFullRest(context: context) {
            return makeDecision(
                context: context,
                selectedType: .fullRest,
                priority: .mustDo,
                opportunity: opportunities.first(where: { $0.candidateType == .fullRest }),
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: .fullRest,
                preferredProfiles: [],
                expectedStimulus: 0,
                expectedFatigue: 0,
                interferenceRisk: 0
            )
        }

        if context.readinessDecision.classification == .deloadRecommended {
            return makeDecision(
                context: context,
                selectedType: .deloadSession,
                priority: .mustDo,
                opportunity: opportunities.first(where: { $0.candidateType == .deload }),
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: .deload,
                preferredProfiles: [.init(kind: .stableMachineCable, reason: "Deload: stabiele lage-vaardigheid oefeningen beperken herstelkosten.")],
                expectedStimulus: 35,
                expectedFatigue: 20,
                interferenceRisk: 0
            )
        }

        if context.consecutiveHighLoadDays >= configuration.decision.forcedRecoveryConsecutiveHighLoadDays {
            return makeDecision(
                context: context,
                selectedType: recoveryPlan.trainingType == .fullRest ? .fullRest : .cardioRecovery,
                priority: .recommended,
                opportunity: opportunities.first(where: { $0.candidateType == .recoveryWalk }),
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: recoveryPlan.recoveryAction,
                preferredProfiles: [],
                expectedStimulus: 8,
                expectedFatigue: 8,
                interferenceRisk: 5
            )
        }

        if context.readinessDecision.classification == .low {
            return makeDecision(
                context: context,
                selectedType: recoveryPlan.trainingType == .fullRest ? .fullRest : .cardioRecovery,
                priority: recoveryPlan.priority == .optional ? .recommended : recoveryPlan.priority,
                opportunity: opportunities.first(where: { $0.candidateType == .recoveryWalk }),
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: recoveryPlan.recoveryAction == .mobility ? .recoveryWalk : recoveryPlan.recoveryAction,
                preferredProfiles: [],
                expectedStimulus: 6,
                expectedFatigue: 8,
                interferenceRisk: 4
            )
        }

        if context.neuromuscularProfile.globalNeuromuscularFatigueScore >= configuration.decision.highNeuromuscularScore {
            if let lowFatigue = lowFatigueHypertrophyOpportunity(context: context, opportunities: opportunities, blocked: blocked) {
                return makeDecision(
                    context: context,
                    selectedType: lowFatigue.candidateType == .weakPoint ? .weakPointSpecialization : .hypertrophySecondary,
                    priority: .optional,
                    opportunity: lowFatigue,
                    blockedMuscles: blocked,
                    priorityMuscles: lowFatigue.targetMuscles,
                    recoveryAction: .reduceFailureExposure,
                    preferredProfiles: lowReadinessProfiles(for: lowFatigue.targetMuscles),
                    expectedStimulus: lowFatigue.estimatedHypertrophyValue * 0.65,
                    expectedFatigue: lowFatigue.estimatedRecoveryCost * 0.55,
                    interferenceRisk: lowFatigue.estimatedInterferenceRisk
                )
            }
            return makeDecision(
                context: context,
                selectedType: recoveryPlan.trainingType,
                priority: recoveryPlan.priority,
                opportunity: opportunities.first(where: { $0.candidateType == .recoveryWalk }),
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: recoveryPlan.recoveryAction,
                preferredProfiles: [],
                expectedStimulus: 6,
                expectedFatigue: 8,
                interferenceRisk: 4
            )
        }

        if context.neuromuscularProfile.systemicFatigueScore >= configuration.decision.highSystemicFatigue
            && !opportunityEngine.weakPointMuscles(context: context).isEmpty {
            if let accessory = opportunities.first(where: { [.upperAccessory, .lowerAccessory].contains($0.candidateType) && $0.estimatedRecoveryCost < 45 && $0.contraindications.isEmpty }) {
                return makeDecision(
                    context: context,
                    selectedType: .hypertrophySecondary,
                    priority: .optional,
                    opportunity: accessory,
                    blockedMuscles: blocked,
                    priorityMuscles: accessory.targetMuscles,
                    recoveryAction: .reduceAxialLoading,
                    preferredProfiles: [
                        .init(kind: .stableMachineCable, targetMuscle: accessory.targetMuscles.first, reason: "Spier staat onder target, maar systemische vermoeidheid is hoog; voeg geen zware volumeprikkel toe."),
                        .init(kind: .lowNeuromuscularCost, targetMuscle: accessory.targetMuscles.first, reason: "Zoek betere stimulus-to-fatigue in plaats van meer belasting.")
                    ],
                    expectedStimulus: accessory.estimatedHypertrophyValue * 0.55,
                    expectedFatigue: accessory.estimatedRecoveryCost * 0.6,
                    interferenceRisk: accessory.estimatedInterferenceRisk
                )
            }
            return makeDecision(
                context: context,
                selectedType: .cardioRecovery,
                priority: .recommended,
                opportunity: opportunities.first(where: { $0.candidateType == .recoveryWalk }),
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: .recoveryWalk,
                preferredProfiles: [],
                expectedStimulus: 6,
                expectedFatigue: 8,
                interferenceRisk: 4
            )
        }

        let preferredKind = splitEngine.preferredOpportunityKind(
            state: context.splitState,
            previousPPLDay: context.previousPlannedPPLDay,
            opportunities: opportunities
        )
        let selectedOpportunity = opportunities.first(where: { $0.candidateType == preferredKind && $0.contraindications.isEmpty })
            ?? opportunities.first(where: { hypertrophyKinds.contains($0.candidateType) && $0.contraindications.isEmpty })
            ?? opportunities.first

        guard let selectedOpportunity else {
            return makeDecision(
                context: context,
                selectedType: .fullRest,
                priority: .optional,
                opportunity: nil,
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: .fullRest,
                preferredProfiles: [],
                expectedStimulus: 0,
                expectedFatigue: 0,
                interferenceRisk: 0
            )
        }

        if selectedOpportunity.candidateType == .cardioBase || selectedOpportunity.candidateType == .recoveryWalk {
            return makeDecision(
                context: context,
                selectedType: selectedOpportunity.candidateType == .cardioBase ? .cardioBase : .cardioRecovery,
                priority: .recommended,
                opportunity: selectedOpportunity,
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: selectedOpportunity.candidateType == .recoveryWalk ? .recoveryWalk : nil,
                preferredProfiles: [],
                expectedStimulus: selectedOpportunity.estimatedHypertrophyValue,
                expectedFatigue: selectedOpportunity.estimatedRecoveryCost,
                interferenceRisk: selectedOpportunity.estimatedInterferenceRisk
            )
        }

        if selectedOpportunity.candidateType == .fullRest || selectedOpportunity.candidateType == .deload {
            return makeDecision(
                context: context,
                selectedType: selectedOpportunity.candidateType == .deload ? .deloadSession : .fullRest,
                priority: .recommended,
                opportunity: selectedOpportunity,
                blockedMuscles: blocked,
                priorityMuscles: [],
                recoveryAction: selectedOpportunity.candidateType == .deload ? .deload : .fullRest,
                preferredProfiles: [],
                expectedStimulus: selectedOpportunity.estimatedHypertrophyValue,
                expectedFatigue: selectedOpportunity.estimatedRecoveryCost,
                interferenceRisk: selectedOpportunity.estimatedInterferenceRisk
            )
        }

        let selectedType: DailyTrainingType = selectedOpportunity.candidateType == .weakPoint ? .weakPointSpecialization : .hypertrophyPrimary
        let preferredProfiles = preferredProfilesForHypertrophyOpportunity(selectedOpportunity, context: context)
        let priority: TrainingDayPriority = selectedOpportunity.priorityScore >= 70 ? .recommended : .optional

        return makeDecision(
            context: context,
            selectedType: selectedType,
            priority: priority,
            opportunity: selectedOpportunity,
            blockedMuscles: blocked,
            priorityMuscles: selectedOpportunity.targetMuscles,
            recoveryAction: nil,
            preferredProfiles: preferredProfiles,
            expectedStimulus: selectedOpportunity.estimatedHypertrophyValue,
            expectedFatigue: selectedOpportunity.estimatedRecoveryCost,
            interferenceRisk: selectedOpportunity.estimatedInterferenceRisk
        )
    }
}

private extension DailyTrainingDecisionService {
    var hypertrophyKinds: [TrainingOpportunityKind] {
        [.push, .pull, .quadGlute, .hamstringGlute, .upperAccessory, .lowerAccessory, .weakPoint]
    }

    func shouldForceFullRest(context: AdaptiveTrainingContext) -> Bool {
        let profile = context.neuromuscularProfile
        let stackedReadinessSignals = context.readinessDecision.blockingSignals.count >= 3
        let multiMuscleDrop = profile.detectedSignals.contains("prestatiedaling in meerdere spiergroepen")
        let pain = context.recoveryContext?.painScore ?? 0
        return profile.globalNeuromuscularFatigueScore >= configuration.decision.excessiveNeuromuscularScore
            || (context.readinessDecision.classification == .deloadRecommended && stackedReadinessSignals && (multiMuscleDrop || pain > configuration.decision.painBlock))
    }

    func lowFatigueHypertrophyOpportunity(
        context: AdaptiveTrainingContext,
        opportunities: [TrainingOpportunity],
        blocked: [MuscleId]
    ) -> TrainingOpportunity? {
        guard context.neuromuscularProfile.systemicFatigueScore < configuration.decision.excessiveSystemicFatigue else {
            return nil
        }
        return opportunities.first {
            [.weakPoint, .upperAccessory].contains($0.candidateType)
            && $0.estimatedRecoveryCost < 50
            && $0.targetMuscles.allSatisfy { !blocked.contains($0) }
        }
    }

    func lowReadinessProfiles(for muscles: [MuscleId]) -> [ExerciseProfilePreference] {
        [
            ExerciseProfilePreference(kind: .stableMachineCable, targetMuscle: muscles.first, reason: "Lage readiness: behoud stimulus met minder beslislast en lagere systemische kosten."),
            ExerciseProfilePreference(kind: .lowNeuromuscularCost, targetMuscle: muscles.first, reason: "Vermijd zware barbell-compounds en falen.")
        ]
    }

    func preferredProfilesForHypertrophyOpportunity(_ opportunity: TrainingOpportunity, context: AdaptiveTrainingContext) -> [ExerciseProfilePreference] {
        var profiles: [ExerciseProfilePreference] = []
        if context.neuromuscularProfile.systemicFatigueScore >= configuration.decision.highSystemicFatigue {
            profiles.append(.init(kind: .stableMachineCable, targetMuscle: opportunity.targetMuscles.first, reason: "Systemische vermoeidheid is hoog; kies stabiele machines/kabels."))
            profiles.append(.init(kind: .lowAxial, targetMuscle: opportunity.targetMuscles.first, reason: "Verminder zware axial loading."))
        }
        let lengthenedNeed = opportunity.targetMuscles.first { muscle in
            guard let summary = context.weeklyVolumeReport.summary(for: muscle) else { return false }
            return summary.lengthenedStimulusRatio < summary.target.lengthenedStimulusTargetRatio * 0.75
        }
        if let lengthenedNeed {
            profiles.append(.init(kind: .lengthenedBiased, targetMuscle: lengthenedNeed, reason: "Lengthened stimulus ligt onder de persoonlijke targetratio."))
        }
        if context.recoveryContext?.painScore ?? 0 > configuration.decision.painBlock {
            profiles.append(.init(kind: .lowJointStress, targetMuscle: opportunity.targetMuscles.first, reason: "Pijnscore is verhoogd; verlaag gewrichtsstress in plaats van door te duwen."))
        }
        return profiles
    }

    func makeDecision(
        context: AdaptiveTrainingContext,
        selectedType: DailyTrainingType,
        priority: TrainingDayPriority,
        opportunity: TrainingOpportunity?,
        blockedMuscles: [MuscleId],
        priorityMuscles: [MuscleId],
        recoveryAction: RecoveryAction?,
        preferredProfiles: [ExerciseProfilePreference],
        expectedStimulus: Double,
        expectedFatigue: Double,
        interferenceRisk: Double
    ) -> DailyTrainingDecision {
        let confidence = decisionConfidence(context: context, opportunity: opportunity)
        let explanation = explanationService.explain(
            selectedType: selectedType,
            opportunity: opportunity,
            context: context,
            blockedMuscles: blockedMuscles,
            preferredProfiles: preferredProfiles
        )
        return DailyTrainingDecision(
            userId: context.userId,
            date: context.date,
            selectedTrainingType: selectedType,
            priority: priority,
            confidence: confidence,
            readinessClassification: context.readinessDecision.classification,
            recommendedCardioPrescriptionId: selectedType == .cardioBase || selectedType == .cardioRecovery ? UUID().uuidString : nil,
            recommendedRecoveryAction: recoveryAction,
            blockedMuscles: blockedMuscles,
            priorityMuscles: priorityMuscles,
            avoidExercises: [],
            preferredExerciseProfiles: preferredProfiles,
            expectedStimulus: expectedStimulus,
            expectedFatigueCost: expectedFatigue,
            interferenceRisk: interferenceRisk,
            explanation: explanation
        )
    }

    func decisionConfidence(context: AdaptiveTrainingContext, opportunity: TrainingOpportunity?) -> TrainingDecisionConfidence {
        let numeric = [
            context.readinessDecision.confidence,
            context.neuromuscularProfile.confidence,
            context.weeklyVolumeReport.confidence,
            context.cardioStatus.confidence,
            opportunity?.confidence
        ].compactMap { $0 }.adaptiveAverage ?? 0.4
        if numeric >= configuration.decision.highConfidenceCutoff { return .high }
        if numeric < configuration.decision.lowConfidenceCutoff { return .low }
        return .moderate
    }
}
