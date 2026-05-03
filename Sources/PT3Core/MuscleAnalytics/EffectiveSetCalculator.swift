import Foundation

public struct SetScoringContext: Sendable {
    public var readinessScore: Double?
    public var systemicFatigueMultiplier: Double

    public init(readinessScore: Double? = nil, systemicFatigueMultiplier: Double = 1) {
        self.readinessScore = readinessScore
        self.systemicFatigueMultiplier = systemicFatigueMultiplier
    }
}

public struct EffectiveSetScore: Equatable, Sendable {
    public var muscleId: EntityID
    public var role: MuscleRole
    public var baseSetScore: Double
    public var proximityToFailureMultiplier: Double
    public var muscleContribution: Double
    public var romQualityMultiplier: Double
    public var techniqueMultiplier: Double
    public var effectiveSetScore: Double
    public var lengthenedSetScore: Double
    public var shortenedSetScore: Double
    public var volumeLoadContribution: Double
    public var recoveryDebt: Double

    public init(
        muscleId: EntityID,
        role: MuscleRole,
        baseSetScore: Double,
        proximityToFailureMultiplier: Double,
        muscleContribution: Double,
        romQualityMultiplier: Double,
        techniqueMultiplier: Double,
        effectiveSetScore: Double,
        lengthenedSetScore: Double,
        shortenedSetScore: Double,
        volumeLoadContribution: Double,
        recoveryDebt: Double
    ) {
        self.muscleId = muscleId
        self.role = role
        self.baseSetScore = baseSetScore
        self.proximityToFailureMultiplier = proximityToFailureMultiplier
        self.muscleContribution = muscleContribution
        self.romQualityMultiplier = romQualityMultiplier
        self.techniqueMultiplier = techniqueMultiplier
        self.effectiveSetScore = effectiveSetScore
        self.lengthenedSetScore = lengthenedSetScore
        self.shortenedSetScore = shortenedSetScore
        self.volumeLoadContribution = volumeLoadContribution
        self.recoveryDebt = recoveryDebt
    }
}

public struct EffectiveSetCalculator: Sendable {
    public init() {}

    public func score(
        set: WorkoutSet,
        exercise: Exercise,
        muscleMap: ExerciseMuscleMap,
        context: SetScoringContext = SetScoringContext()
    ) -> EffectiveSetScore {
        let base = baseSetScore(for: set.setType)
        let proximity = proximityMultiplier(rir: set.rir, rpe: set.rpe)
        let rom = qualityMultiplier(score: set.romQualityScore, floor: 0.65)
        let technique = set.formBreakdown ? qualityMultiplier(score: set.techniqueScore, floor: 0.45) * 0.75 : qualityMultiplier(score: set.techniqueScore, floor: 0.7)
        let painPenalty = painPenalty(score: set.painScore)
        let effective = base * proximity * muscleMap.contributionScore * rom * technique * painPenalty
        let readinessPenalty = readinessPenalty(score: context.readinessScore)
        let recoveryDebt = effective * Double(exercise.fatigueCost) * context.systemicFatigueMultiplier * readinessPenalty

        return EffectiveSetScore(
            muscleId: muscleMap.muscleId,
            role: muscleMap.role,
            baseSetScore: base,
            proximityToFailureMultiplier: proximity,
            muscleContribution: muscleMap.contributionScore,
            romQualityMultiplier: rom,
            techniqueMultiplier: technique,
            effectiveSetScore: effective,
            lengthenedSetScore: effective * muscleMap.lengthenedStimulusScore,
            shortenedSetScore: effective * muscleMap.shortenedStimulusScore,
            volumeLoadContribution: set.volumeLoad * muscleMap.contributionScore,
            recoveryDebt: recoveryDebt
        )
    }

    public func baseSetScore(for setType: SetType) -> Double {
        switch setType {
        case .warmup:
            0.08
        case .working:
            1
        case .topSet:
            1.08
        case .backOff:
            0.95
        case .dropSet:
            0.75
        case .restPause:
            0.8
        case .myoRep:
            0.65
        case .lengthenedPartial:
            0.7
        case .cluster:
            0.85
        case .failureSet:
            1.12
        }
    }

    public func proximityMultiplier(rir: Double?, rpe: Double?) -> Double {
        let inferredRIR: Double
        if let rir {
            inferredRIR = rir
        } else if let rpe {
            inferredRIR = max(0, 10 - rpe)
        } else {
            inferredRIR = 3
        }

        switch inferredRIR {
        case ...0:
            return 1.08
        case 0...3:
            return 1
        case 3...4:
            return 0.82
        case 4...5:
            return 0.55
        default:
            return 0.25
        }
    }

    private func qualityMultiplier(score: Double?, floor: Double) -> Double {
        guard let score else { return 1 }
        return max(floor, min(1.08, score / 10))
    }

    private func painPenalty(score: Double?) -> Double {
        guard let score else { return 1 }
        if score <= 2 { return 1 }
        if score <= 4 { return 0.9 }
        return 0.72
    }

    private func readinessPenalty(score: Double?) -> Double {
        guard let score else { return 1 }
        let normalized = (score / 100).clamped01()
        return 1 + ((1 - normalized) * 0.45)
    }
}
