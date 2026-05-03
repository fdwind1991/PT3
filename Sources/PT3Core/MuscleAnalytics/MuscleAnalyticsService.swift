import Foundation

public struct MuscleTargetRange: Equatable, Sendable {
    public var min: Double
    public var max: Double

    public init(min: Double, max: Double) {
        self.min = min
        self.max = max
    }
}

public struct MuscleBalanceReport: Equatable, Sendable {
    public var pushPullRatio: Double
    public var upperLowerRatio: Double
    public var anteriorPosteriorRatio: Double
    public var quadHamstringRatio: Double
    public var upperChestToMidLowerChestRatio: Double
    public var sideDeltToFrontDeltRatio: Double
    public var gastrocToSoleusRatio: Double
    public var bicepsToTricepsRatio: Double

    public init(
        pushPullRatio: Double,
        upperLowerRatio: Double,
        anteriorPosteriorRatio: Double,
        quadHamstringRatio: Double,
        upperChestToMidLowerChestRatio: Double,
        sideDeltToFrontDeltRatio: Double,
        gastrocToSoleusRatio: Double,
        bicepsToTricepsRatio: Double
    ) {
        self.pushPullRatio = pushPullRatio
        self.upperLowerRatio = upperLowerRatio
        self.anteriorPosteriorRatio = anteriorPosteriorRatio
        self.quadHamstringRatio = quadHamstringRatio
        self.upperChestToMidLowerChestRatio = upperChestToMidLowerChestRatio
        self.sideDeltToFrontDeltRatio = sideDeltToFrontDeltRatio
        self.gastrocToSoleusRatio = gastrocToSoleusRatio
        self.bicepsToTricepsRatio = bicepsToTricepsRatio
    }
}

public struct MuscleAnalyticsResult: Equatable, Sendable {
    public var snapshots: [MuscleAnalyticsSnapshot]
    public var balanceReport: MuscleBalanceReport

    public init(snapshots: [MuscleAnalyticsSnapshot], balanceReport: MuscleBalanceReport) {
        self.snapshots = snapshots
        self.balanceReport = balanceReport
    }
}

public struct MuscleAnalyticsService: Sendable {
    private let calculator: EffectiveSetCalculator

    public init(calculator: EffectiveSetCalculator = EffectiveSetCalculator()) {
        self.calculator = calculator
    }

    public func calculate(
        userId: EntityID,
        sessions: [WorkoutSession],
        exercisesByID: [EntityID: Exercise],
        muscleMapsByExerciseID: [EntityID: [ExerciseMuscleMap]],
        muscles: [Muscle],
        dateRange: ClosedRange<Date>,
        readinessScore: Double? = nil
    ) -> MuscleAnalyticsResult {
        var accumulators: [EntityID: MuscleAccumulator] = Dictionary(
            uniqueKeysWithValues: muscles.map { ($0.id, MuscleAccumulator(muscleId: $0.id)) }
        )

        let includedSessions = sessions.filter { dateRange.contains($0.startedAt) }

        for session in includedSessions {
            let context = SetScoringContext(
                readinessScore: session.readinessScore ?? readinessScore,
                systemicFatigueMultiplier: systemicFatigueMultiplier(for: session)
            )

            for workoutExercise in session.exercises {
                guard let exercise = exercisesByID[workoutExercise.exerciseId],
                      let maps = muscleMapsByExerciseID[workoutExercise.exerciseId]
                else { continue }

                for set in workoutExercise.actualSets where set.completedAt != nil {
                    for map in maps {
                        let score = calculator.score(set: set, exercise: exercise, muscleMap: map, context: context)
                        accumulators[map.muscleId, default: MuscleAccumulator(muscleId: map.muscleId)].apply(score: score, set: set)
                    }
                }
            }
        }

        let snapshots = muscles.compactMap { muscle -> MuscleAnalyticsSnapshot? in
            guard var accumulator = accumulators[muscle.id], accumulator.hasWork else { return nil }
            let range = targetRange(for: muscle)
            let status = status(effectiveSets: accumulator.effectiveSets, range: range)
            return accumulator.snapshot(
                userId: userId,
                range: dateRange,
                targetRange: range,
                status: status
            )
        }
        .sorted { $0.effectiveSets > $1.effectiveSets }

        return MuscleAnalyticsResult(
            snapshots: snapshots,
            balanceReport: balanceReport(from: snapshots)
        )
    }

    public func targetRange(for muscle: Muscle) -> MuscleTargetRange {
        switch muscle.group {
        case .chest, .back, .quads:
            MuscleTargetRange(min: 10, max: 18)
        case .shoulders:
            muscle.id == MuscleID.lateralDelt ? MuscleTargetRange(min: 12, max: 22) : MuscleTargetRange(min: 6, max: 14)
        case .biceps, .triceps, .hamstrings, .glutes:
            MuscleTargetRange(min: 8, max: 16)
        case .calves:
            MuscleTargetRange(min: 8, max: 18)
        case .adductors, .abductors, .abs:
            MuscleTargetRange(min: 4, max: 12)
        case .forearms:
            MuscleTargetRange(min: 2, max: 10)
        case .neck, .conditioning:
            MuscleTargetRange(min: 0, max: 6)
        }
    }

    public func status(effectiveSets: Double, range: MuscleTargetRange) -> AnalyticsStatus {
        if effectiveSets < range.min * 0.85 { return .undertrained }
        if effectiveSets <= range.max { return .optimal }
        if effectiveSets <= range.max * 1.25 { return .high }
        return .excessive
    }

    private func systemicFatigueMultiplier(for session: WorkoutSession) -> Double {
        let durationMinutes: Double
        if let endedAt = session.endedAt {
            durationMinutes = max(0, endedAt.timeIntervalSince(session.startedAt) / 60)
        } else {
            durationMinutes = 75
        }
        return durationMinutes > 110 ? 1.12 : 1
    }

    private func balanceReport(from snapshots: [MuscleAnalyticsSnapshot]) -> MuscleBalanceReport {
        let values = Dictionary(uniqueKeysWithValues: snapshots.map { ($0.muscleId, $0.effectiveSets) })
        func sum(_ ids: [EntityID]) -> Double { ids.reduce(0) { $0 + (values[$1] ?? 0) } }
        func ratio(_ a: Double, _ b: Double) -> Double { b == 0 ? (a == 0 ? 1 : 99) : a / b }

        let push = sum([MuscleID.upperChest, MuscleID.midPec, MuscleID.lowerPec, MuscleID.anteriorDelt, MuscleID.lateralDelt, MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead])
        let pull = sum([MuscleID.latsUpper, MuscleID.latsLower, MuscleID.rhomboids, MuscleID.midTraps, MuscleID.lowerTraps, MuscleID.posteriorDelt, MuscleID.bicepsLongHead, MuscleID.bicepsShortHead, MuscleID.brachialis])
        let upper = push + pull + sum([MuscleID.upperTraps, MuscleID.forearmFallback])
        let lower = sum([MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius, MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus, MuscleID.gluteMax, MuscleID.gastrocMedial, MuscleID.gastrocLateral, MuscleID.soleus])
        let anterior = sum([MuscleID.upperChest, MuscleID.midPec, MuscleID.lowerPec, MuscleID.anteriorDelt, MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius])
        let posterior = sum([MuscleID.latsUpper, MuscleID.latsLower, MuscleID.rhomboids, MuscleID.midTraps, MuscleID.posteriorDelt, MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus, MuscleID.gluteMax])
        let quads = sum([MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius])
        let hamstrings = sum([MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus])
        let upperChest = sum([MuscleID.upperChest])
        let midLowerChest = sum([MuscleID.midPec, MuscleID.lowerPec])
        let gastroc = sum([MuscleID.gastrocMedial, MuscleID.gastrocLateral])
        let biceps = sum([MuscleID.bicepsShortHead, MuscleID.bicepsLongHead, MuscleID.brachialis])
        let triceps = sum([MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead])

        return MuscleBalanceReport(
            pushPullRatio: ratio(push, pull),
            upperLowerRatio: ratio(upper, lower),
            anteriorPosteriorRatio: ratio(anterior, posterior),
            quadHamstringRatio: ratio(quads, hamstrings),
            upperChestToMidLowerChestRatio: ratio(upperChest, midLowerChest),
            sideDeltToFrontDeltRatio: ratio(sum([MuscleID.lateralDelt]), sum([MuscleID.anteriorDelt])),
            gastrocToSoleusRatio: ratio(gastroc, sum([MuscleID.soleus])),
            bicepsToTricepsRatio: ratio(biceps, triceps)
        )
    }
}

private struct MuscleAccumulator: Sendable {
    var muscleId: EntityID
    var directSets: Double = 0
    var indirectSets: Double = 0
    var effectiveSets: Double = 0
    var lengthenedSets: Double = 0
    var shortenedSets: Double = 0
    var volumeLoad: Double = 0
    var rirTotal: Double = 0
    var rirCount: Double = 0
    var fatigueScore: Double = 0
    var recoveryDebt: Double = 0

    var hasWork: Bool { effectiveSets > 0 || directSets > 0 || indirectSets > 0 }

    mutating func apply(score: EffectiveSetScore, set: WorkoutSet) {
        switch score.role {
        case .primary:
            directSets += score.baseSetScore * score.proximityToFailureMultiplier
        case .secondary:
            indirectSets += score.baseSetScore * score.proximityToFailureMultiplier * 0.65
        case .stabilizer:
            indirectSets += score.baseSetScore * score.proximityToFailureMultiplier * 0.25
        }
        effectiveSets += score.effectiveSetScore
        lengthenedSets += score.lengthenedSetScore
        shortenedSets += score.shortenedSetScore
        volumeLoad += score.volumeLoadContribution
        fatigueScore += score.recoveryDebt * 0.35
        recoveryDebt += score.recoveryDebt
        if let rir = set.rir {
            rirTotal += rir
            rirCount += 1
        }
    }

    func snapshot(
        userId: EntityID,
        range: ClosedRange<Date>,
        targetRange: MuscleTargetRange,
        status: AnalyticsStatus
    ) -> MuscleAnalyticsSnapshot {
        MuscleAnalyticsSnapshot(
            userId: userId,
            dateRangeStart: range.lowerBound,
            dateRangeEnd: range.upperBound,
            muscleId: muscleId,
            directSets: directSets,
            indirectSets: indirectSets,
            effectiveSets: effectiveSets,
            lengthenedSets: lengthenedSets,
            shortenedSets: shortenedSets,
            volumeLoad: volumeLoad,
            averageRIR: rirCount > 0 ? rirTotal / rirCount : nil,
            fatigueScore: fatigueScore,
            recoveryDebt: recoveryDebt,
            targetSetRangeMin: targetRange.min,
            targetSetRangeMax: targetRange.max,
            status: status
        )
    }
}

private extension MuscleID {
    static var forearmFallback: EntityID { grip }
}
