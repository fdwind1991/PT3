import Foundation
import PT3Core

public struct MuscleVolumeService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func calculateWeeklyVolume(
        scoredSets: [ScoredSetStimulus],
        weekStart: Date,
        weekEnd: Date,
        recoveryDecision: ReadinessDecision? = nil,
        performanceTrends: [MuscleId: PerformanceTrend] = [:]
    ) -> WeeklyMuscleVolumeReport {
        let included = scoredSets.filter { $0.input.completedAt >= weekStart && $0.input.completedAt <= weekEnd }
        let grouped = Dictionary(grouping: included, by: \.muscleId)

        var summaries: [MuscleVolumeSummary] = []
        for (muscleId, records) in grouped {
            let target = target(for: muscleId, recoveryDecision: recoveryDecision)
            let directSets = records.reduce(0) { $0 + $1.output.directSetEquivalent }
            let fractionalSets = records.reduce(0) { $0 + $1.output.fractionalSetEquivalent }
            let indirectSets = max(0, fractionalSets - directSets)
            let effectiveSets = records.reduce(0) { $0 + $1.output.effectiveSetScore }
            let lengthened = records.reduce(0) { $0 + $1.output.lengthenedEffectiveSetScore }
            let shortened = records.reduce(0) { $0 + $1.output.shortenedEffectiveSetScore }
            let localFatigue = records.reduce(0) { $0 + $1.output.localFatigueScore }
            let systemicFatigue = records.reduce(0) { $0 + $1.output.systemicFatigueScore }
            let recoveryDebt = localFatigue + systemicFatigue
            let rirValues = records.compactMap(\.input.rir)
            let failureExposure = records.filter { ($0.input.rir ?? 10) <= 0.5 && !$0.input.isWarmup }.reduce(0) { $0 + $1.output.fractionalSetEquivalent }
            let advancedMethodExposure = records.filter { isAdvancedMethod($0.input) }.reduce(0) { $0 + $1.output.fractionalSetEquivalent }
            let jointStressExposure = records.reduce(0) { $0 + $1.output.jointStressScore }
            let sessions = sessionVolumes(records: records, muscleId: muscleId)
            let trend = performanceTrends[muscleId] ?? inferPerformanceTrend(records: records)
            let status = status(
                effectiveSets: effectiveSets,
                recoveryDebt: recoveryDebt,
                sessions: sessions,
                target: target,
                recoveryDecision: recoveryDecision
            )

            var updatedTarget = target
            updatedTarget.currentStatus = status

            summaries.append(MuscleVolumeSummary(
                muscleId: muscleId,
                directSets: directSets,
                indirectSets: indirectSets,
                fractionalSets: fractionalSets,
                effectiveSets: effectiveSets,
                lengthenedEffectiveSets: lengthened,
                shortenedEffectiveSets: shortened,
                fatigueScore: localFatigue,
                recoveryDebt: recoveryDebt,
                averageRIR: rirValues.hsAverage,
                failureExposure: failureExposure,
                advancedMethodExposure: advancedMethodExposure,
                jointStressExposure: jointStressExposure,
                performanceTrend: trend,
                status: status,
                target: updatedTarget,
                sessions: sessions
            ))
        }

        let allSummaries = addMissingTrackedMuscles(to: summaries, recoveryDecision: recoveryDecision)
        let systemicFatigue = allSummaries.reduce(0) { $0 + $1.recoveryDebt }
        let confidence = included.isEmpty ? 0.4 : included.map(\.output.confidence).hsAverage ?? 0.65

        return WeeklyMuscleVolumeReport(
            weekStart: weekStart,
            weekEnd: weekEnd,
            summaries: allSummaries.sorted { $0.effectiveSets > $1.effectiveSets },
            balanceRatios: balanceRatios(from: allSummaries),
            systemicFatigue: systemicFatigue,
            confidence: confidence
        )
    }

    public func target(for muscleId: MuscleId, recoveryDecision: ReadinessDecision? = nil) -> WeeklyMuscleTarget {
        let isLarge = configuration.volume.isLargeMuscle(muscleId)
        let minTarget = isLarge ? configuration.volume.largeMuscleTargetMin : configuration.volume.smallMuscleTargetMin
        let maxTarget = isLarge ? configuration.volume.largeMuscleTargetMax : configuration.volume.smallMuscleTargetMax
        let mrvBase = maxTarget + (isLarge ? 4 : 3)
        let mrvMultiplier = recoveryDecision?.adjustedMaximumRecoverableSetMultiplier ?? 1
        let isolationNeed: Double = directIsolationNeed(for: muscleId)

        return WeeklyMuscleTarget(
            muscleId: muscleId,
            minimumEffectiveSets: minTarget * 0.8,
            adaptiveTargetMin: minTarget,
            adaptiveTargetMax: maxTarget,
            maximumRecoverableSets: mrvBase * mrvMultiplier,
            frequencyTarget: configuration.volume.defaultFrequency,
            perSessionSoftCap: configuration.volume.perSessionSoftCap,
            perSessionHardCap: configuration.volume.perSessionHardCap,
            lengthenedStimulusTargetRatio: lengthenedTargetRatio(for: muscleId),
            directIsolationNeed: isolationNeed,
            currentStatus: .productive
        )
    }

    public func status(
        effectiveSets: Double,
        recoveryDebt: Double,
        sessions: [MuscleSessionVolume],
        target: WeeklyMuscleTarget,
        recoveryDecision: ReadinessDecision? = nil
    ) -> MuscleTargetStatus {
        if recoveryDecision?.classification == .low || recoveryDecision?.classification == .deloadRecommended {
            if recoveryDebt >= configuration.volume.recoveryDebtHighThreshold || effectiveSets >= target.adaptiveTargetMax {
                return .recoveryLimited
            }
        }

        if sessions.contains(where: { $0.effectiveSets > target.perSessionHardCap || $0.fractionalSets > target.perSessionHardCap }) {
            return .excessive
        }
        if effectiveSets < target.adaptiveTargetMin {
            return .underdosed
        }
        if effectiveSets <= target.adaptiveTargetMax {
            return .productive
        }
        if effectiveSets <= target.maximumRecoverableSets {
            return .high
        }
        return .excessive
    }

    private func sessionVolumes(records: [ScoredSetStimulus], muscleId: MuscleId) -> [MuscleSessionVolume] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: records) { record in
            calendar.startOfDay(for: record.input.completedAt)
        }
        return grouped.map { date, records in
            MuscleSessionVolume(
                muscleId: muscleId,
                date: date,
                effectiveSets: records.reduce(0) { $0 + $1.output.effectiveSetScore },
                fractionalSets: records.reduce(0) { $0 + $1.output.fractionalSetEquivalent },
                localFatigue: records.reduce(0) { $0 + $1.output.localFatigueScore },
                systemicFatigue: records.reduce(0) { $0 + $1.output.systemicFatigueScore }
            )
        }
        .sorted { $0.date < $1.date }
    }

    private func isAdvancedMethod(_ input: SetStimulusInput) -> Bool {
        input.isDropSet || input.isRestPause || input.isMyoRep || input.setType == .dropSet || input.setType == .restPause || input.setType == .myoRepMini || input.setType == .lengthenedPartial
    }

    private func inferPerformanceTrend(records: [ScoredSetStimulus]) -> PerformanceTrend {
        let sorted = records.sorted { $0.input.completedAt < $1.input.completedAt }
        guard sorted.count >= 4 else { return .insufficientData }
        let first = sorted.prefix(sorted.count / 2).map { $0.input.loadKg * Double($0.input.reps) }.hsAverage ?? 0
        let last = sorted.suffix(sorted.count / 2).map { $0.input.loadKg * Double($0.input.reps) }.hsAverage ?? 0
        guard first > 0 else { return .insufficientData }
        let delta = (last - first) / first
        if delta > 0.03 { return .improving }
        if delta < -0.03 { return .declining }
        return .stable
    }

    private func addMissingTrackedMuscles(
        to summaries: [MuscleVolumeSummary],
        recoveryDecision: ReadinessDecision?
    ) -> [MuscleVolumeSummary] {
        let existing = Set(summaries.map(\.muscleId))
        let tracked = [
            MuscleID.upperChest, MuscleID.midPec, MuscleID.lowerPec,
            MuscleID.latsUpper, MuscleID.latsLower, MuscleID.rhomboids, MuscleID.midTraps,
            MuscleID.anteriorDelt, MuscleID.lateralDelt, MuscleID.posteriorDelt,
            MuscleID.bicepsShortHead, MuscleID.bicepsLongHead, MuscleID.brachialis,
            MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead,
            MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius,
            MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus,
            MuscleID.gluteMax, MuscleID.gluteMed, MuscleID.adductors, MuscleID.abductors,
            MuscleID.gastrocMedial, MuscleID.gastrocLateral, MuscleID.soleus,
            MuscleID.rectusAbdominis, MuscleID.obliques
        ]
        let missing = tracked.filter { !existing.contains($0) }.map { muscleId in
            var target = target(for: muscleId, recoveryDecision: recoveryDecision)
            target.currentStatus = .underdosed
            return MuscleVolumeSummary(
                muscleId: muscleId,
                directSets: 0,
                indirectSets: 0,
                fractionalSets: 0,
                effectiveSets: 0,
                lengthenedEffectiveSets: 0,
                shortenedEffectiveSets: 0,
                fatigueScore: 0,
                recoveryDebt: 0,
                averageRIR: nil,
                failureExposure: 0,
                advancedMethodExposure: 0,
                jointStressExposure: 0,
                performanceTrend: .insufficientData,
                status: .underdosed,
                target: target,
                sessions: []
            )
        }
        return summaries + missing
    }

    private func directIsolationNeed(for muscleId: MuscleId) -> Double {
        switch muscleId {
        case MuscleID.lateralDelt, MuscleID.posteriorDelt, MuscleID.bicepsLongHead, MuscleID.bicepsShortHead,
             MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.rectusFemoris,
             MuscleID.gastrocMedial, MuscleID.gastrocLateral, MuscleID.soleus:
            return 0.75
        default:
            return 0.45
        }
    }

    private func lengthenedTargetRatio(for muscleId: MuscleId) -> Double {
        switch muscleId {
        case MuscleID.latsLower, MuscleID.latsUpper, MuscleID.upperChest, MuscleID.bicepsLongHead,
             MuscleID.tricepsLongHead, MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus,
             MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.rectusFemoris:
            return 0.40
        default:
            return configuration.volume.defaultLengthenedTargetRatio
        }
    }

    private func balanceRatios(from summaries: [MuscleVolumeSummary]) -> MuscleBalanceRatios {
        let values = Dictionary(uniqueKeysWithValues: summaries.map { ($0.muscleId, $0.effectiveSets) })
        let debt = Dictionary(uniqueKeysWithValues: summaries.map { ($0.muscleId, $0.recoveryDebt) })
        func sum(_ ids: [MuscleId]) -> Double { ids.reduce(0) { $0 + (values[$1] ?? 0) } }
        func debtSum(_ ids: [MuscleId]) -> Double { ids.reduce(0) { $0 + (debt[$1] ?? 0) } }
        func ratio(_ a: Double, _ b: Double) -> Double { b == 0 ? (a == 0 ? 1 : 99) : a / b }

        let chest = sum([MuscleID.upperChest, MuscleID.midPec, MuscleID.lowerPec])
        let back = sum([MuscleID.latsUpper, MuscleID.latsLower, MuscleID.rhomboids, MuscleID.midTraps, MuscleID.lowerTraps, MuscleID.teresMajor])
        let push = chest + sum([MuscleID.anteriorDelt, MuscleID.lateralDelt, MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead])
        let pull = back + sum([MuscleID.posteriorDelt, MuscleID.bicepsLongHead, MuscleID.bicepsShortHead, MuscleID.brachialis])
        let quads = sum([MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius])
        let hamstrings = sum([MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus])
        let glutes = sum([MuscleID.gluteMax, MuscleID.gluteMed, MuscleID.gluteMin])
        let gastroc = sum([MuscleID.gastrocMedial, MuscleID.gastrocLateral])
        let lats = sum([MuscleID.latsUpper, MuscleID.latsLower, MuscleID.teresMajor])
        let upperBack = sum([MuscleID.rhomboids, MuscleID.midTraps, MuscleID.lowerTraps, MuscleID.upperTraps])
        let directAbs = sum([MuscleID.rectusAbdominis, MuscleID.obliques])
        let bracing = sum([MuscleID.transverseAbdominis])

        return MuscleBalanceRatios(
            pushPull: ratio(push, pull),
            chestBack: ratio(chest, back),
            anteriorLateralPosteriorDelt: [
                "anterior": values[MuscleID.anteriorDelt] ?? 0,
                "lateral": values[MuscleID.lateralDelt] ?? 0,
                "posterior": values[MuscleID.posteriorDelt] ?? 0
            ],
            upperChestMidLowerChest: ratio(values[MuscleID.upperChest] ?? 0, sum([MuscleID.midPec, MuscleID.lowerPec])),
            bicepsTriceps: ratio(sum([MuscleID.bicepsLongHead, MuscleID.bicepsShortHead, MuscleID.brachialis]), sum([MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead])),
            quadHamstring: ratio(quads, hamstrings),
            quadGlute: ratio(quads, glutes),
            gastrocSoleus: ratio(gastroc, values[MuscleID.soleus] ?? 0),
            upperBackLats: ratio(upperBack, lats),
            spinalErectorFatigueToBackStimulus: ratio(debtSum([MuscleID.spinalErectors]), back),
            adductorsAbductors: ratio(values[MuscleID.adductors] ?? 0, values[MuscleID.abductors] ?? 0),
            absDirectToBracingOnly: ratio(directAbs, bracing)
        )
    }
}
