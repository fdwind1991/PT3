import Foundation
import PT3Core
import HypertrophyScienceKit
@testable import AdaptiveTrainingOS

enum AdaptiveTrainingOSTestSupport {
    static let userId = "advanced-natural-user"
    static let date = Date(timeIntervalSince1970: 1_800_000_000)

    static func target(
        muscleId: MuscleId,
        status: MuscleTargetStatus = .productive,
        min: Double = 10,
        max: Double = 18
    ) -> WeeklyMuscleTarget {
        WeeklyMuscleTarget(
            muscleId: muscleId,
            minimumEffectiveSets: min * 0.7,
            adaptiveTargetMin: min,
            adaptiveTargetMax: max,
            maximumRecoverableSets: max + 4,
            frequencyTarget: 2,
            perSessionSoftCap: 8,
            perSessionHardCap: 11,
            lengthenedStimulusTargetRatio: 0.35,
            directIsolationNeed: 0.3,
            currentStatus: status
        )
    }

    static func summary(
        muscleId: MuscleId,
        status: MuscleTargetStatus = .productive,
        effectiveSets: Double = 12,
        recoveryDebt: Double = 25,
        performanceTrend: PerformanceTrend = .stable,
        lengthenedRatio: Double = 0.4
    ) -> MuscleVolumeSummary {
        let lengthened = effectiveSets * lengthenedRatio
        return MuscleVolumeSummary(
            muscleId: muscleId,
            directSets: effectiveSets * 0.7,
            indirectSets: effectiveSets * 0.3,
            fractionalSets: effectiveSets,
            effectiveSets: effectiveSets,
            lengthenedEffectiveSets: lengthened,
            shortenedEffectiveSets: max(0, effectiveSets - lengthened),
            fatigueScore: recoveryDebt * 0.7,
            recoveryDebt: recoveryDebt,
            averageRIR: 2,
            failureExposure: 10,
            advancedMethodExposure: 0,
            jointStressExposure: 15,
            performanceTrend: performanceTrend,
            status: status,
            target: target(muscleId: muscleId, status: status),
            sessions: []
        )
    }

    static func weeklyReport(_ summaries: [MuscleVolumeSummary]) -> WeeklyMuscleVolumeReport {
        WeeklyMuscleVolumeReport(
            weekStart: date.addingTimeInterval(-6 * 86_400),
            weekEnd: date,
            summaries: summaries,
            balanceRatios: MuscleBalanceRatios(
                pushPull: 1,
                chestBack: 1,
                anteriorLateralPosteriorDelt: [:],
                upperChestMidLowerChest: 1,
                bicepsTriceps: 1,
                quadHamstring: 1,
                quadGlute: 1,
                gastrocSoleus: 1,
                upperBackLats: 1,
                spinalErectorFatigueToBackStimulus: 0.25,
                adductorsAbductors: 1,
                absDirectToBracingOnly: 1
            ),
            systemicFatigue: summaries.map(\.recoveryDebt).adaptiveAverage ?? 20,
            confidence: 0.82
        )
    }

    static func readiness(_ classification: ReadinessClassification, score: Double? = nil, blockers: [String] = []) -> ReadinessDecision {
        let scoreValue = score ?? {
            switch classification {
            case .high: return 90
            case .normal: return 76
            case .caution: return 62
            case .low: return 42
            case .deloadRecommended: return 24
            }
        }()
        return ReadinessDecision(
            score: scoreValue,
            classification: classification,
            volumeModifier: classification == .low ? 0.7 : classification == .deloadRecommended ? 0.5 : 1,
            intensityModifier: classification == .deloadRecommended ? 0.88 : 1,
            restTimeModifier: classification == .low ? 1.25 : 1,
            failureExposureModifier: classification == .high ? 1 : classification == .normal ? 0.85 : 0.3,
            explanation: "test readiness",
            blockingSignals: blockers,
            confidence: 0.82
        )
    }

    static func neuromuscular(
        global: Double = 25,
        systemic: Double = 25,
        axial: Double = 20,
        signals: [String] = []
    ) -> NeuromuscularFatigueProfile {
        NeuromuscularFatigueProfile(
            date: date,
            globalNeuromuscularFatigueScore: global,
            centralFatigueProxyScore: global * 0.6,
            peripheralFatigueScore: global * 0.5,
            systemicFatigueScore: systemic,
            axialFatigueScore: axial,
            lumbarFatigueScore: axial * 0.8,
            psychologicalStrainScore: 20,
            highLoadExposureScore: 20,
            failureExposureScore: 15,
            sessionDensityScore: 15,
            confidence: 0.8,
            explanation: "test fatigue",
            detectedSignals: signals
        )
    }

    static func neuromuscularDecision(_ classification: NeuromuscularFatigueClassification = .normal) -> NeuromuscularFatigueDecision {
        NeuromuscularFatigueDecision(
            classification: classification,
            action: classification == .high || classification == .excessive ? .reduceAxialLoading : .noChange,
            explanation: "test decision",
            confidence: 0.8
        )
    }

    static func cardio(
        status: CardioConditioningStatus = .adequate,
        zone12: Double = 140,
        confidence: Double = 0.75,
        rhrTrend: AdaptiveTrend = .stable,
        load7d: Double = 25,
        load28d: Double = 100
    ) -> CardioStatusSnapshot {
        CardioStatusSnapshot(
            userId: userId,
            date: date,
            restingHeartRate: 58,
            restingHeartRateTrend: rhrTrend,
            hrvTrend: .stable,
            weeklyZone1Minutes: zone12 * 0.35,
            weeklyZone2Minutes: zone12 * 0.65,
            weeklySteps: 58_000,
            averageDailySteps: 8_300,
            cardioLoad7d: load7d,
            cardioLoad28d: load28d,
            aerobicBaseScore: status == .belowTarget ? 40 : 72,
            conditioningStatus: status,
            confidence: confidence,
            notes: "test cardio"
        )
    }

    static func recoveryContext(
        soreness: Double = 2,
        pain: Double = 0,
        sorenessByMuscle: [MuscleId: Double] = [:],
        energyPhase: EnergyPhase = .maintenance
    ) -> RecoveryContext {
        RecoveryContext(
            date: date,
            hrvZScore: 0,
            restingHeartRateDelta: 0,
            sleepDuration: 7.8,
            sleepEfficiency: 0.88,
            subjectiveReadiness: 7,
            sorenessGlobal: soreness,
            sorenessByMuscle: sorenessByMuscle,
            stress: 3,
            previousSessionRPE: 7,
            energyPhase: energyPhase,
            painScore: pain,
            performanceTrend: .stable
        )
    }

    static func context(
        summaries: [MuscleVolumeSummary],
        readiness readinessClass: ReadinessClassification = .normal,
        neuromuscularProfile: NeuromuscularFatigueProfile = neuromuscular(),
        neuromuscularClass: NeuromuscularFatigueClassification = .normal,
        cardioStatus: CardioStatusSnapshot = cardio(),
        splitMode: AdaptiveSplitMode = .fullAdaptive,
        weeksOfData: Int = 8,
        previousPPLDay: WorkoutDayType? = nil,
        previousLegHoursAgo: Double? = nil,
        nextLegHours: Double? = nil,
        recovery: RecoveryContext = recoveryContext(),
        priorityMuscles: [MuscleId] = [],
        consecutiveHighLoadDays: Int = 0
    ) -> AdaptiveTrainingContext {
        let splitState = AdaptiveSplitState(
            userId: userId,
            currentMode: splitMode,
            bootstrapStartDate: date.addingTimeInterval(Double(-weeksOfData * 7 * 86_400)),
            weeksOfData: weeksOfData,
            minimumDataReached: weeksOfData >= 4,
            currentSpecializationMuscles: priorityMuscles,
            lastUpdated: date
        )
        return AdaptiveTrainingContext(
            userId: userId,
            date: date,
            splitState: splitState,
            readinessDecision: readiness(readinessClass),
            neuromuscularProfile: neuromuscularProfile,
            neuromuscularDecision: neuromuscularDecision(neuromuscularClass),
            weeklyVolumeReport: weeklyReport(summaries),
            cardioStatus: cardioStatus,
            recoveryContext: recovery,
            previousPlannedPPLDay: previousPPLDay,
            previousLegTrainingDate: previousLegHoursAgo.map { date.addingTimeInterval(-$0 * 3600) },
            nextKnownLegTrainingDate: nextLegHours.map { date.addingTimeInterval($0 * 3600) },
            consecutiveHighLoadDays: consecutiveHighLoadDays,
            userEnergyPhase: recovery.energyPhase,
            priorityMusclesOverride: priorityMuscles
        )
    }

    static var baseSummaries: [MuscleVolumeSummary] {
        [
            summary(muscleId: MuscleID.upperChest),
            summary(muscleId: MuscleID.midPec),
            summary(muscleId: MuscleID.tricepsLongHead),
            summary(muscleId: MuscleID.lateralDelt),
            summary(muscleId: MuscleID.latsUpper),
            summary(muscleId: MuscleID.bicepsLongHead),
            summary(muscleId: MuscleID.rectusFemoris),
            summary(muscleId: MuscleID.vastusLateralis),
            summary(muscleId: MuscleID.bicepsFemoris),
            summary(muscleId: MuscleID.gluteMax)
        ]
    }
}

