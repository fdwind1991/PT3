import Foundation
import PT3Core
import HypertrophyScienceKit

public struct TrainingOpportunityEngine: Sendable {
    public var configuration: AdaptiveTrainingConfiguration
    public var interferenceRiskService: InterferenceRiskService

    public init(
        configuration: AdaptiveTrainingConfiguration = .standard,
        interferenceRiskService: InterferenceRiskService? = nil
    ) {
        self.configuration = configuration
        self.interferenceRiskService = interferenceRiskService ?? InterferenceRiskService(configuration: configuration)
    }

    public func scoreOpportunities(context: AdaptiveTrainingContext) -> [TrainingOpportunity] {
        let blocked = blockedMuscles(context: context)
        let candidates: [(TrainingOpportunityKind, [MuscleId])] = [
            (.push, AdaptiveMuscleGroups.push),
            (.pull, AdaptiveMuscleGroups.pull),
            (.quadGlute, AdaptiveMuscleGroups.quadsGlutesCalves),
            (.hamstringGlute, AdaptiveMuscleGroups.hamstringsGlutes),
            (.upperAccessory, AdaptiveMuscleGroups.upperAccessory),
            (.lowerAccessory, AdaptiveMuscleGroups.lowerAccessory)
        ]

        var opportunities = candidates.map { kind, muscles in
            makeHypertrophyOpportunity(kind: kind, targetMuscles: muscles, blockedMuscles: blocked, context: context)
        }

        if let weakPoint = weakPointMuscles(context: context).first {
            opportunities.append(makeHypertrophyOpportunity(kind: .weakPoint, targetMuscles: [weakPoint], blockedMuscles: blocked, context: context))
        }

        opportunities.append(makeCardioOpportunity(kind: .cardioBase, context: context))
        opportunities.append(makeCardioOpportunity(kind: .recoveryWalk, context: context))
        opportunities.append(makeRecoveryOpportunity(kind: .mobility, context: context))
        opportunities.append(makeRecoveryOpportunity(kind: .fullRest, context: context))
        opportunities.append(makeRecoveryOpportunity(kind: .deload, context: context))

        return opportunities.sorted { $0.priorityScore > $1.priorityScore }
    }

    public func blockedMuscles(context: AdaptiveTrainingContext) -> [MuscleId] {
        var blocked = Set(context.splitState.suppressedMuscles + context.splitState.recoveryLimitedMuscles)
        for summary in context.weeklyVolumeReport.summaries {
            let soreness = context.recoveryContext?.sorenessByMuscle[summary.muscleId] ?? 0
            if summary.recoveryDebt >= configuration.decision.recoveryDebtBlock
                || summary.status == .recoveryLimited
                || soreness >= configuration.decision.sorenessBlock {
                blocked.insert(summary.muscleId)
            }
        }
        return Array(blocked)
    }

    public func weakPointMuscles(context: AdaptiveTrainingContext) -> [MuscleId] {
        let override = context.priorityMusclesOverride
        if !override.isEmpty { return override }
        return context.weeklyVolumeReport.summaries
            .filter { $0.status == .underdosed && $0.recoveryDebt < configuration.decision.recoveryDebtCaution }
            .sorted { needScore($0) > needScore($1) }
            .map(\.muscleId)
    }
}

private extension TrainingOpportunityEngine {
    func makeHypertrophyOpportunity(
        kind: TrainingOpportunityKind,
        targetMuscles: [MuscleId],
        blockedMuscles: [MuscleId],
        context: AdaptiveTrainingContext
    ) -> TrainingOpportunity {
        let summaries = targetMuscles.compactMap { context.weeklyVolumeReport.summary(for: $0) }
        let blockedSet = Set(blockedMuscles)
        let targetBlocked = targetMuscles.filter { blockedSet.contains($0) }
        let availableSummaries = summaries.filter { !blockedSet.contains($0.muscleId) }

        let hypertrophyNeed: Double = availableSummaries.map(needScore).adaptiveAverage ?? 20
        let recoveryFitScore: Double = availableSummaries.map { max(0, 100 - $0.recoveryDebt) }.adaptiveAverage ?? 50
        let readinessFitScore: Double = readinessFit(context.readinessDecision.classification)
        let weakPoint: Double = targetMuscles.contains { context.splitState.currentSpecializationMuscles.contains($0) || context.priorityMusclesOverride.contains($0) } ? 100 : 0
        let cardioNeed: Double = cardioNeedScore(context.cardioStatus)
        let fatigueCost: Double = estimatedFatigue(kind: kind, context: context)
        let interferenceRisk: Double = legRelated(kind) ? legInterferenceRisk(context: context) : 8
        let painPenalty: Double = painPenalty(targetMuscles: targetMuscles, context: context)
        let excessivePenalty: Double = summaries.filter { $0.status == .high || $0.status == .excessive }.count > 0 ? 45 : 0
        let blockedPenalty: Double = targetBlocked.isEmpty ? 0 : 60

        let hypertrophyTerm = hypertrophyNeed * configuration.scoring.hypertrophyNeed
        let recoveryTerm = recoveryFitScore * configuration.scoring.recoveryFit
        let readinessTerm = readinessFitScore * configuration.scoring.readinessFit
        let weakPointTerm = weakPoint * configuration.scoring.weakPointPriority
        let adherenceTerm = context.adherenceScore * 100 * configuration.scoring.adherenceFit
        let cardioTerm = cardioNeed * configuration.scoring.cardioNeed * 0.25
        let positiveScore = hypertrophyTerm + recoveryTerm + readinessTerm + weakPointTerm + adherenceTerm + cardioTerm

        let fatiguePenalty = fatigueCost * configuration.scoring.fatigueCostPenalty
        let interferencePenalty = interferenceRisk * configuration.scoring.interferencePenalty
        let painPenaltyScore = painPenalty * configuration.scoring.jointPainPenalty
        let excessivePenaltyScore = excessivePenalty * configuration.scoring.excessiveVolumePenalty
        let penaltyScore = fatiguePenalty + interferencePenalty + painPenaltyScore + excessivePenaltyScore + blockedPenalty
        let weakPointBonus: Double = kind == .weakPoint ? configuration.decision.underdosedNeedBonus : 0
        let score = (positiveScore - penaltyScore + weakPointBonus).adaptiveClampedScore()

        var contraindications: [String] = []
        if !targetBlocked.isEmpty { contraindications.append("targetspieren hebben hoge lokale recovery debt") }
        if context.neuromuscularProfile.systemicFatigueScore >= configuration.decision.highSystemicFatigue && heavyKind(kind) {
            contraindications.append("systemische herstelbelasting hoog; vermijd zware compounds")
        }

        return TrainingOpportunity(
            date: context.date,
            candidateType: kind,
            targetMuscles: targetMuscles,
            estimatedHypertrophyValue: hypertrophyNeed,
            estimatedRecoveryCost: fatigueCost,
            estimatedInterferenceRisk: interferenceRisk,
            estimatedAdherenceCost: (1 - context.adherenceScore) * 100,
            readinessFit: readinessFitScore,
            priorityScore: score,
            confidence: confidence(context: context, summaries: summaries),
            reason: reason(kind: kind, hypertrophyNeed: hypertrophyNeed, recoveryFit: recoveryFitScore, targetBlocked: targetBlocked),
            contraindications: contraindications
        )
    }

    func makeCardioOpportunity(kind: TrainingOpportunityKind, context: AdaptiveTrainingContext) -> TrainingOpportunity {
        let cardioNeed = cardioNeedScore(context.cardioStatus)
        let readiness = readinessFit(context.readinessDecision.classification)
        let recoveryFit = max(0, 100 - context.neuromuscularProfile.globalNeuromuscularFatigueScore * 0.55)
        let risk = legInterferenceRisk(context: context)
        let baseScore: Double
        if kind == .recoveryWalk {
            baseScore = (100 - readiness) * 0.35 + recoveryFit * 0.25 + cardioNeed * 0.2 - risk * 0.05
        } else {
            baseScore = cardioNeed * 0.45 + readiness * 0.20 + recoveryFit * 0.15 - risk * 0.12
        }
        return TrainingOpportunity(
            date: context.date,
            candidateType: kind,
            targetMuscles: [],
            estimatedHypertrophyValue: 0,
            estimatedRecoveryCost: kind == .recoveryWalk ? 12 : 24,
            estimatedInterferenceRisk: risk,
            estimatedAdherenceCost: 12,
            readinessFit: readiness,
            priorityScore: baseScore,
            confidence: context.cardioStatus.confidence,
            reason: kind == .recoveryWalk ? "Rustige cardio kan herstel ondersteunen bij lage readiness." : "Cardio baseline staat lager dan het bodybuilding-ondersteunende target."
        )
    }

    func makeRecoveryOpportunity(kind: TrainingOpportunityKind, context: AdaptiveTrainingContext) -> TrainingOpportunity {
        let fatigue = context.neuromuscularProfile.globalNeuromuscularFatigueScore
        let readiness = context.readinessDecision.classification
        let score: Double
        switch kind {
        case .fullRest:
            score = fatigue * 0.55 + (readiness == .deloadRecommended ? 35 : readiness == .low ? 22 : 0)
        case .deload:
            score = fatigue * 0.45 + (readiness == .deloadRecommended ? 42 : 0)
        default:
            score = max(10, (100 - readinessFit(readiness)) * 0.4 + fatigue * 0.2)
        }
        return TrainingOpportunity(
            date: context.date,
            candidateType: kind,
            targetMuscles: [],
            estimatedHypertrophyValue: 0,
            estimatedRecoveryCost: kind == .fullRest ? 0 : 10,
            estimatedInterferenceRisk: 0,
            estimatedAdherenceCost: kind == .fullRest ? 25 : 10,
            readinessFit: readinessFit(readiness),
            priorityScore: score,
            confidence: min(context.readinessDecision.confidence, context.neuromuscularProfile.confidence),
            reason: "Hersteloptie gescoord op readiness, prestatie- en vermoeidheidssignalen."
        )
    }

    func needScore(_ summary: MuscleVolumeSummary) -> Double {
        switch summary.status {
        case .underdosed:
            let gap = max(0, summary.target.adaptiveTargetMin - summary.effectiveSets)
            return (62 + gap * 6).adaptiveClampedScore()
        case .productive:
            return 45
        case .high:
            return 18
        case .excessive, .recoveryLimited:
            return 0
        }
    }

    func readinessFit(_ readiness: ReadinessClassification) -> Double {
        switch readiness {
        case .high: return 96
        case .normal: return 82
        case .caution: return 58
        case .low: return 28
        case .deloadRecommended: return 8
        }
    }

    func cardioNeedScore(_ status: CardioStatusSnapshot) -> Double {
        switch status.conditioningStatus {
        case .poor: return 90
        case .belowTarget: return 72
        case .adequate: return 35
        case .good: return 18
        case .excellent: return 8
        case .unknown: return 25
        }
    }

    func estimatedFatigue(kind: TrainingOpportunityKind, context: AdaptiveTrainingContext) -> Double {
        let systemic = context.neuromuscularProfile.systemicFatigueScore * 0.45
        switch kind {
        case .quadGlute, .hamstringGlute: return (58 + systemic).adaptiveClampedScore()
        case .push, .pull: return (42 + systemic).adaptiveClampedScore()
        case .weakPoint, .upperAccessory, .lowerAccessory: return (25 + systemic * 0.5).adaptiveClampedScore()
        default: return 15
        }
    }

    func legInterferenceRisk(context: AdaptiveTrainingContext) -> Double {
        let hoursFromLastLeg = context.previousLegTrainingDate.map { abs(context.date.timeIntervalSince($0)) / 3600 }
        let hoursToNextLeg = context.nextKnownLegTrainingDate.map { abs($0.timeIntervalSince(context.date)) / 3600 }
        let proximity = [hoursFromLastLeg, hoursToNextLeg].compactMap { $0 }.min()
        return interferenceRiskService.assess(
            cardioType: .cycling,
            intensityZone: 2,
            durationMinutes: 35,
            proximityToLegTrainingHours: proximity,
            lowerBodySoreness: lowerBodySoreness(context: context),
            energyPhase: context.userEnergyPhase,
            readiness: context.readinessDecision.classification,
            cardioLoad7d: context.cardioStatus.cardioLoad7d,
            cardioLoad28d: context.cardioStatus.cardioLoad28d
        ).interferenceRiskScore
    }

    func lowerBodySoreness(context: AdaptiveTrainingContext) -> Double {
        let muscles = AdaptiveMuscleGroups.quads + AdaptiveMuscleGroups.hamstrings + [MuscleID.gluteMax, MuscleID.gluteMed]
        return muscles.compactMap { context.recoveryContext?.sorenessByMuscle[$0] }.adaptiveAverage ?? 0
    }

    func painPenalty(targetMuscles: [MuscleId], context: AdaptiveTrainingContext) -> Double {
        let pain = context.recoveryContext?.painScore ?? 0
        let soreness = targetMuscles.compactMap { context.recoveryContext?.sorenessByMuscle[$0] }.adaptiveAverage ?? 0
        return max(pain * 12, soreness * 8).adaptiveClampedScore()
    }

    func confidence(context: AdaptiveTrainingContext, summaries: [MuscleVolumeSummary]) -> Double {
        let volumeConfidence = context.weeklyVolumeReport.confidence
        let readinessConfidence = context.readinessDecision.confidence
        let muscleCoverage = summaries.isEmpty ? 0.3 : min(1, Double(summaries.count) / 3)
        return ((volumeConfidence + readinessConfidence + context.neuromuscularProfile.confidence) / 3 * 0.75 + muscleCoverage * 0.25).adaptiveClamped01()
    }

    func reason(kind: TrainingOpportunityKind, hypertrophyNeed: Double, recoveryFit: Double, targetBlocked: [MuscleId]) -> String {
        if !targetBlocked.isEmpty {
            return "Doelspieren zijn nog niet klaar voor zware belasting; lokale recovery debt blokkeert de sessie."
        }
        if kind == .weakPoint {
            return "Achterblijvende spier is onder target en herstel past bij een korte specialisatiesessie."
        }
        return "Hypertrofie-waarde \(Int(hypertrophyNeed))/100 en recovery-fit \(Int(recoveryFit))/100 gecombineerd."
    }

    func legRelated(_ kind: TrainingOpportunityKind) -> Bool {
        kind == .quadGlute || kind == .hamstringGlute || kind == .lowerAccessory
    }

    func heavyKind(_ kind: TrainingOpportunityKind) -> Bool {
        kind == .push || kind == .pull || kind == .quadGlute || kind == .hamstringGlute
    }
}

enum AdaptiveMuscleGroups {
    static let chest = [MuscleID.upperChest, MuscleID.midPec, MuscleID.lowerPec]
    static let shoulders = [MuscleID.anteriorDelt, MuscleID.lateralDelt, MuscleID.posteriorDelt]
    static let triceps = [MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead]
    static let back = [MuscleID.latsUpper, MuscleID.latsLower, MuscleID.teresMajor, MuscleID.rhomboids, MuscleID.midTraps, MuscleID.lowerTraps]
    static let biceps = [MuscleID.bicepsShortHead, MuscleID.bicepsLongHead, MuscleID.brachialis, MuscleID.brachioradialis]
    static let quads = [MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius]
    static let hamstrings = [MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus]
    static let calves = [MuscleID.gastrocMedial, MuscleID.gastrocLateral, MuscleID.soleus]

    static let push = chest + [MuscleID.anteriorDelt, MuscleID.lateralDelt] + triceps
    static let pull = back + [MuscleID.posteriorDelt] + biceps
    static let quadsGlutesCalves = quads + [MuscleID.gluteMax, MuscleID.gluteMed] + calves
    static let hamstringsGlutes = hamstrings + [MuscleID.gluteMax, MuscleID.gluteMed, MuscleID.spinalErectors]
    static let upperAccessory = [MuscleID.lateralDelt, MuscleID.posteriorDelt, MuscleID.bicepsLongHead, MuscleID.tricepsLongHead]
    static let lowerAccessory = [MuscleID.rectusFemoris, MuscleID.bicepsFemoris, MuscleID.gluteMed, MuscleID.adductors, MuscleID.soleus]
}
