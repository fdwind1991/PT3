import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public struct FeatureExtractionService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func makeSnapshot(from source: LearningSourceData) -> LearningFeatureSnapshot {
        LearningFeatureSnapshot(
            userId: source.userId,
            date: source.date,
            contextWindow: source.contextWindow,
            muscleFeatures: muscleFeatures(from: source),
            exerciseFeatures: source.exerciseFeatures,
            recoveryFeatures: recoveryFeatures(from: source),
            cardioFeatures: cardioFeatures(from: source),
            nutritionContextFeatures: source.nutritionContext,
            adherenceFeatures: source.adherence,
            profileContext: source.profileContext,
            featureSchemaVersion: configuration.versions.featureSchemaVersion
        )
    }

    private func muscleFeatures(from source: LearningSourceData) -> [MuscleFeatureVector] {
        guard let report = source.weeklyVolumeReport else { return [] }
        return report.summaries.map { summary in
            let soreness = source.recoveryContext?.sorenessByMuscle[summary.muscleId]
                ?? source.recoveryContext?.sorenessGlobal
                ?? 0
            let readiness = readinessForTraining(summary: summary, soreness: soreness, pain: source.recoveryContext?.painScore ?? 0)
            return MuscleFeatureVector(
                muscleId: summary.muscleId,
                directSets7d: summary.directSets,
                fractionalSets7d: summary.fractionalSets,
                effectiveSets7d: summary.effectiveSets,
                effectiveSets28d: summary.effectiveSets * 4,
                lengthenedEffectiveSets7d: summary.lengthenedEffectiveSets,
                shortenedEffectiveSets7d: summary.shortenedEffectiveSets,
                averageRIR7d: summary.averageRIR,
                failureExposure7d: summary.failureExposure,
                advancedMethodExposure7d: summary.advancedMethodExposure,
                localFatigueScore7d: summary.fatigueScore,
                recoveryDebt: summary.recoveryDebt,
                sorenessAverage: soreness,
                sorenessDurationHours: soreness >= 6 ? 72 : 24,
                painAverage: source.recoveryContext?.painScore ?? 0,
                performanceTrend: summary.performanceTrend,
                plateauRisk: plateauRisk(from: summary),
                frequency7d: summary.sessions.count,
                frequency28d: summary.sessions.count * 4,
                lastTrainedHoursAgo: lastTrainedHoursAgo(from: summary.sessions, date: source.date),
                readinessForTraining: readiness
            )
        }
    }

    private func recoveryFeatures(from source: LearningSourceData) -> RecoveryFeatureVector {
        let context = source.recoveryContext
        let neuromuscular = source.neuromuscularProfile
        let localFatigue = source.weeklyVolumeReport?.summaries.reduce(into: [MuscleId: Double]()) { partial, summary in
            partial[summary.muscleId] = summary.fatigueScore
        } ?? [:]
        return RecoveryFeatureVector(
            hrvZScore: context?.hrvZScore,
            restingHeartRateDelta: context?.restingHeartRateDelta,
            sleepDuration: context?.sleepDuration,
            sleepEfficiency: context?.sleepEfficiency,
            subjectiveReadiness: context?.subjectiveReadiness,
            sorenessGlobal: context?.sorenessGlobal,
            stressScore: context?.stress,
            previousSessionRPE: context?.previousSessionRPE,
            neuromuscularFatigueScore: neuromuscular?.globalNeuromuscularFatigueScore ?? 0,
            systemicFatigueScore: neuromuscular?.systemicFatigueScore ?? source.weeklyVolumeReport?.systemicFatigue ?? 0,
            axialFatigueScore: neuromuscular?.axialFatigueScore ?? 0,
            localFatigueByMuscle: localFatigue,
            recoveryTrend7d: adaptiveTrend(from: context?.performanceTrend ?? .insufficientData),
            recoveryTrend28d: adaptiveTrend(from: context?.performanceTrend ?? .insufficientData)
        )
    }

    private func cardioFeatures(from source: LearningSourceData) -> CardioFeatureVector {
        guard let cardio = source.cardioStatus else {
            return CardioFeatureVector(
                cardioStatus: .unknown,
                aerobicBaseScore: 0,
                weeklyZone1Minutes: 0,
                weeklyZone2Minutes: 0,
                weeklyZone3PlusMinutes: 0,
                cardioLoad7d: 0,
                cardioLoad28d: 0,
                walkingHeartRateTrend: .insufficientData,
                restingHeartRateTrend: .insufficientData,
                vo2MaxTrend: .insufficientData,
                steps7dAverage: 0,
                interferenceRiskRecent: 0,
                lowerBodyCardioFatigue: 0,
                cardioAdherence: source.adherence.adherenceScore
            )
        }
        return CardioFeatureVector(
            cardioStatus: cardio.conditioningStatus,
            aerobicBaseScore: cardio.aerobicBaseScore,
            weeklyZone1Minutes: cardio.weeklyZone1Minutes,
            weeklyZone2Minutes: cardio.weeklyZone2Minutes,
            weeklyZone3PlusMinutes: cardio.weeklyZone3Minutes + cardio.weeklyZone4Minutes + cardio.weeklyZone5Minutes,
            cardioLoad7d: cardio.cardioLoad7d,
            cardioLoad28d: cardio.cardioLoad28d,
            walkingHeartRateTrend: cardio.walkingHeartRateTrend,
            restingHeartRateTrend: cardio.restingHeartRateTrend,
            vo2MaxTrend: cardio.vo2MaxTrend,
            steps7dAverage: cardio.averageDailySteps,
            interferenceRiskRecent: 0,
            lowerBodyCardioFatigue: 0,
            cardioAdherence: source.adherence.adherenceScore
        )
    }

    private func readinessForTraining(summary: MuscleVolumeSummary, soreness: Double, pain: Double) -> Double {
        let recoveryPenalty = summary.recoveryDebt * 0.42
        let sorenessPenalty = soreness * 4
        let painPenalty = pain * 6
        let performancePenalty = summary.performanceTrend == .declining ? 16 : 0
        return (100 - recoveryPenalty - sorenessPenalty - painPenalty - Double(performancePenalty)).plClampedScore()
    }

    private func plateauRisk(from summary: MuscleVolumeSummary) -> Double {
        var risk = summary.performanceTrend == .declining ? 0.45 : 0
        if summary.status == .high || summary.status == .excessive || summary.status == .recoveryLimited {
            risk += 0.25
        }
        if summary.recoveryDebt > 70 {
            risk += 0.2
        }
        return risk.plClamped01()
    }

    private func lastTrainedHoursAgo(from sessions: [MuscleSessionVolume], date: Date) -> Double? {
        guard let latest = sessions.map(\.date).max() else { return nil }
        return max(0, date.timeIntervalSince(latest) / 3600)
    }

    private func adaptiveTrend(from trend: PerformanceTrend) -> AdaptiveTrend {
        switch trend {
        case .improving: return .improving
        case .stable: return .stable
        case .declining: return .declining
        case .noisy: return .noisy
        case .insufficientData: return .insufficientData
        }
    }
}

public struct LearningDataPipelineService: Sendable {
    public var featureExtractionService: FeatureExtractionService

    public init(featureExtractionService: FeatureExtractionService = FeatureExtractionService()) {
        self.featureExtractionService = featureExtractionService
    }

    public func process(source: LearningSourceData, privacySettings: PersonalizationPrivacySettings) async -> LearningPipelineResult {
        guard privacySettings.localLearningEnabled else {
            return LearningPipelineResult(
                snapshot: nil,
                sanitizedLogMessages: ["Local personalization is disabled; no feature snapshot was generated."],
                warnings: ["Personalization disabled by privacy settings."],
                failedSafely: true
            )
        }

        var warnings: [String] = []
        if source.recoveryContext == nil {
            warnings.append("Recovery features generated with missing HealthKit/recovery context.")
        }
        if source.cardioStatus == nil {
            warnings.append("Cardio features generated with unknown cardio status.")
        }
        if source.weeklyVolumeReport == nil {
            warnings.append("Muscle features empty because no weekly volume report was supplied.")
        }
        if source.profileContext == nil {
            warnings.append("Profile context missing; personalization falls back to evidence-informed defaults with lower confidence.")
        }

        let snapshot = featureExtractionService.makeSnapshot(from: source)
        return LearningPipelineResult(
            snapshot: snapshot,
            sanitizedLogMessages: [
                "Feature snapshot generated with schema \(snapshot.featureSchemaVersion).",
                "Raw HealthKit samples are excluded from learning logs by design."
            ],
            warnings: warnings,
            failedSafely: false
        )
    }
}

public struct OutcomeLabelingService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func label(from input: OutcomeLabelInput) -> TrainingOutcomeLabel {
        let performanceOutcome = classifyPerformance(input)
        let painOutcome = classifyPain(input.painScore)
        let sorenessOutcome = classifySoreness(score: input.soreness24To72h, duration: input.sorenessDurationHours)
        let fatigueOutcome = classifyFatigue(input: input, performanceOutcome: performanceOutcome)
        let cardioInterferenceOutcome = classifyCardioInterference(input)
        let reward = compositeReward(
            performanceOutcome: performanceOutcome,
            fatigueOutcome: fatigueOutcome,
            sorenessOutcome: sorenessOutcome,
            painOutcome: painOutcome,
            adherenceOutcome: input.adherenceOutcome,
            cardioInterferenceOutcome: cardioInterferenceOutcome,
            subjectiveOutcomeScore: input.subjectiveOutcomeScore,
            hypertrophyNeedFulfillment: input.hypertrophyNeedFulfillment,
            ruleViolationPenalty: input.ruleViolationPenalty
        )

        return TrainingOutcomeLabel(
            userId: input.userId,
            date: input.date,
            linkedActionCandidateId: input.linkedActionCandidateId,
            linkedWorkoutSessionId: input.linkedWorkoutSessionId,
            outcomeWindow: input.outcomeWindow,
            performanceOutcome: performanceOutcome,
            fatigueOutcome: fatigueOutcome,
            sorenessOutcome: sorenessOutcome,
            painOutcome: painOutcome,
            adherenceOutcome: input.adherenceOutcome,
            cardioInterferenceOutcome: cardioInterferenceOutcome,
            subjectiveOutcomeScore: input.subjectiveOutcomeScore ?? 5,
            compositeRewardScore: reward,
            confidence: labelConfidence(input)
        )
    }

    private func classifyPerformance(_ input: OutcomeLabelInput) -> PerformanceOutcome {
        let e1rmDelta = percentDelta(baseline: input.baselineE1RM, followUp: input.followUpE1RM)
        let repsDelta = (input.followUpRepsAtLoad ?? 0) - (input.baselineRepsAtLoad ?? 0)
        let similarOrHarderRIR = (input.followUpRIR ?? input.baselineRIR ?? 99) <= (input.baselineRIR ?? 99) + 0.5

        guard input.baselineE1RM != nil || input.baselineRepsAtLoad != nil else { return .insufficientData }
        if e1rmDelta >= 0.015 || (repsDelta >= 1 && similarOrHarderRIR) {
            return .improved
        }
        if e1rmDelta <= -0.025 || repsDelta <= -2 || input.withinSessionPerformanceDrop >= 0.18 {
            return .declined
        }
        return .maintained
    }

    private func classifyPain(_ pain: Double?) -> PainOutcome {
        let pain = pain ?? 0
        if pain >= 7 { return .severe }
        if pain >= 5 { return .concerning }
        if pain >= 2.5 { return .mild }
        return .none
    }

    private func classifySoreness(score: Double?, duration: Double?) -> SorenessOutcome {
        guard let score else { return .unknown }
        if score >= 8 || (duration ?? 0) > 72 { return .excessive }
        if score <= 1 { return .absent }
        return .productive
    }

    private func classifyFatigue(input: OutcomeLabelInput, performanceOutcome: PerformanceOutcome) -> FatigueOutcome {
        let soreness = input.soreness24To72h ?? 0
        let poorBiomarkers = (input.hrvZScore ?? 0) <= -1 && (input.restingHeartRateDelta ?? 0) >= 5
        if soreness >= 8 && performanceOutcome == .declined { return .excessive }
        if poorBiomarkers && (input.sleepDuration ?? 8) < 6 && (input.sessionRPE ?? 0) >= 8 { return .excessive }
        if soreness >= 6 || (input.sessionRPE ?? 0) >= 8 || input.withinSessionPerformanceDrop >= 0.12 { return .high }
        if soreness <= 2 && (input.sessionRPE ?? 5) <= 6 { return .low }
        return .normal
    }

    private func classifyCardioInterference(_ input: OutcomeLabelInput) -> CardioInterferenceOutcome {
        guard input.cardioSequenceCount >= configuration.thresholds.cardioSequenceMinimum else { return .unknown }
        let drop = input.lowerBodyPerformanceDropAfterCardio ?? 0
        let heaviness = input.legHeavinessScore ?? 0
        if drop >= 0.12 && heaviness >= 6 { return .likely }
        if drop >= 0.07 || heaviness >= 5 { return .possible }
        return .none
    }

    private func compositeReward(
        performanceOutcome: PerformanceOutcome,
        fatigueOutcome: FatigueOutcome,
        sorenessOutcome: SorenessOutcome,
        painOutcome: PainOutcome,
        adherenceOutcome: AdherenceOutcome,
        cardioInterferenceOutcome: CardioInterferenceOutcome,
        subjectiveOutcomeScore: Double?,
        hypertrophyNeedFulfillment: Double,
        ruleViolationPenalty: Double
    ) -> Double {
        let performanceReward: Double = {
            switch performanceOutcome {
            case .improved: return 34
            case .maintained: return 15
            case .declined: return -24
            case .insufficientData: return 0
            }
        }()
        let fatigueReward: Double = {
            switch fatigueOutcome {
            case .low: return 8
            case .normal: return 12
            case .high: return -16
            case .excessive: return -36
            }
        }()
        let sorenessReward: Double = sorenessOutcome == .productive ? 8 : (sorenessOutcome == .excessive ? -18 : 0)
        let painPenalty: Double = {
            switch painOutcome {
            case .none: return 0
            case .mild: return 8
            case .concerning: return 28
            case .severe: return 50
            }
        }()
        let adherenceReward: Double = {
            switch adherenceOutcome {
            case .completed: return 12
            case .partiallyCompleted, .modified: return 4
            case .skipped: return -16
            }
        }()
        let interferencePenalty: Double = cardioInterferenceOutcome == .likely ? 22 : (cardioInterferenceOutcome == .possible ? 10 : 0)
        let subjective = ((subjectiveOutcomeScore ?? 5) - 5) * 3
        return performanceReward + fatigueReward + sorenessReward + adherenceReward + subjective + hypertrophyNeedFulfillment - painPenalty - interferencePenalty - ruleViolationPenalty
    }

    private func labelConfidence(_ input: OutcomeLabelInput) -> Double {
        var score = 0.35
        if input.baselineE1RM != nil && input.followUpE1RM != nil { score += 0.18 }
        if input.baselineRepsAtLoad != nil && input.followUpRepsAtLoad != nil { score += 0.16 }
        if input.soreness24To72h != nil { score += 0.08 }
        if input.painScore != nil { score += 0.08 }
        if input.subjectiveOutcomeScore != nil { score += 0.05 }
        if input.cardioSequenceCount >= configuration.thresholds.cardioSequenceMinimum { score += 0.1 }
        return score.plClamped01()
    }

    private func percentDelta(baseline: Double?, followUp: Double?) -> Double {
        guard let baseline, let followUp, baseline > 0 else { return 0 }
        return (followUp - baseline) / baseline
    }
}
