import Foundation

public struct StimulusScoringService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func score(
        input: SetStimulusInput,
        stimulusProfile: ExerciseStimulusProfile,
        biomechanics: ExerciseBiomechanics?,
        readiness: ReadinessDecision? = nil
    ) -> SetStimulusOutput {
        let setTypeMultiplier = self.setTypeMultiplier(for: input)
        let proximity = proximityToFailureMultiplier(rir: input.rir, rpe: input.rpe, isWarmup: input.isWarmup || input.setType == .warmup)
        let painPenalty = painPenaltyMultiplier(painScore: input.painScore)
        let effectiveSetScore = setTypeMultiplier
            * proximity
            * stimulusProfile.contributionCoefficient
            * stimulusProfile.directnessCoefficient
            * input.romQualityScore
            * input.techniqueScore
            * painPenalty

        let directSetEquivalent = directSetEquivalent(
            setTypeMultiplier: setTypeMultiplier,
            proximity: proximity,
            stimulusProfile: stimulusProfile
        )
        let fractionalSetEquivalent = setTypeMultiplier * proximity * stimulusProfile.contributionCoefficient
        let lengthened = effectiveSetScore * stimulusProfile.lengthenedStimulusCoefficient
        let shortened = effectiveSetScore * stimulusProfile.shortenedStimulusCoefficient

        let advancedMethodFatigue = advancedMethodFatigueMultiplier(input)
        let localFatigue = effectiveSetScore
            * stimulusProfile.fatigueCostLocal
            * proximityFatigueMultiplier(rir: input.rir, rpe: input.rpe)
            * advancedMethodFatigue

        let axialMultiplier = 1 + ((biomechanics?.axialLoading ?? 0) / 20)
        let lowerBackMultiplier = 1 + ((biomechanics?.lowerBackFatigue ?? 0) / 20)
        let recoveryPenalty = recoveryPenaltyMultiplier(readiness: readiness)
        let systemicFatigue = effectiveSetScore
            * stimulusProfile.fatigueCostSystemic
            * axialMultiplier
            * lowerBackMultiplier
            * recoveryPenalty

        let jointStress = jointStressScore(input: input, biomechanics: biomechanics, effectiveSetScore: effectiveSetScore)
        let flags = limitingFlags(input: input, profile: stimulusProfile, biomechanics: biomechanics)
        let confidence = confidence(input: input, profile: stimulusProfile, biomechanics: biomechanics)

        return SetStimulusOutput(
            muscleId: stimulusProfile.muscleId,
            completedAt: input.completedAt,
            directSetEquivalent: directSetEquivalent,
            fractionalSetEquivalent: fractionalSetEquivalent,
            effectiveSetScore: effectiveSetScore,
            lengthenedEffectiveSetScore: lengthened,
            shortenedEffectiveSetScore: shortened,
            localFatigueScore: localFatigue,
            systemicFatigueScore: systemicFatigue,
            jointStressScore: jointStress,
            confidence: confidence,
            limitingFactorFlags: flags,
            explanation: explanation(
                input: input,
                profile: stimulusProfile,
                effectiveSetScore: effectiveSetScore,
                lengthened: lengthened,
                painPenalty: painPenalty,
                flags: flags
            )
        )
    }

    public func proximityToFailureMultiplier(rir: Double?, rpe: Double?, isWarmup: Bool = false) -> Double {
        if isWarmup { return configuration.stimulus.warmupMultiplier }
        let inferredRIR: Double
        if let rir {
            inferredRIR = rir
        } else if let rpe {
            inferredRIR = max(0, 10 - rpe)
        } else {
            return configuration.stimulus.unknownRIRMultiplier
        }
        if inferredRIR > 5 {
            return configuration.stimulus.rirAboveFiveMultiplier
        }
        let key = Int(inferredRIR.rounded())
        return configuration.stimulus.proximityMultipliers[key] ?? configuration.stimulus.rirAboveFiveMultiplier
    }

    public func setTypeMultiplier(for input: SetStimulusInput) -> Double {
        if input.isWarmup || input.setType == .warmup {
            return configuration.stimulus.warmupMultiplier
        }
        let proximity = proximityToFailureMultiplier(rir: input.rir, rpe: input.rpe)
        switch input.setType {
        case .warmup:
            return configuration.stimulus.warmupMultiplier
        case .working:
            return 1.00
        case .topSet:
            return 1.05
        case .backOff:
            return 1.00
        case .dropSet:
            return (0.65 + proximity * 0.20).hsClamped(to: 0.65...0.85)
        case .restPause:
            return (0.65 + proximity * 0.20).hsClamped(to: 0.65...0.85)
        case .myoRepActivation:
            return 1.00
        case .myoRepMini:
            return (0.40 + proximity * 0.30).hsClamped(to: 0.40...0.70)
        case .lengthenedPartial:
            return (0.75 + input.romQualityScore * 0.25).hsClamped(to: 0.75...1.00)
        case .cluster:
            return 0.85
        case .failureSet:
            return 1.00
        }
    }

    public func painPenaltyMultiplier(painScore: Double) -> Double {
        switch painScore {
        case 0...2:
            return configuration.stimulus.painPenaltyLow
        case 2...4:
            return configuration.stimulus.painPenaltyModerate
        case 4...6:
            return configuration.stimulus.painPenaltyHigh
        default:
            return configuration.stimulus.painPenaltySevere
        }
    }

    private func directSetEquivalent(
        setTypeMultiplier: Double,
        proximity: Double,
        stimulusProfile: ExerciseStimulusProfile
    ) -> Double {
        guard stimulusProfile.role == .primary else { return 0 }
        return setTypeMultiplier * proximity * stimulusProfile.directnessCoefficient
    }

    private func proximityFatigueMultiplier(rir: Double?, rpe: Double?) -> Double {
        let inferred = rir ?? rpe.map { max(0, 10 - $0) } ?? 3
        switch inferred {
        case ...0:
            return 1.35
        case 0...1:
            return 1.22
        case 1...2:
            return 1.12
        case 2...3:
            return 1.0
        case 3...5:
            return 0.82
        default:
            return 0.62
        }
    }

    private func advancedMethodFatigueMultiplier(_ input: SetStimulusInput) -> Double {
        (input.isDropSet || input.isRestPause || input.isMyoRep || input.setType == .dropSet || input.setType == .restPause || input.setType == .myoRepMini)
            ? configuration.stimulus.advancedMethodFatigueMultiplier
            : 1
    }

    private func recoveryPenaltyMultiplier(readiness: ReadinessDecision?) -> Double {
        guard let readiness else { return 1 }
        switch readiness.classification {
        case .high, .normal:
            return 1
        case .caution:
            return 1.08
        case .low:
            return 1.22
        case .deloadRecommended:
            return 1.38
        }
    }

    private func jointStressScore(input: SetStimulusInput, biomechanics: ExerciseBiomechanics?, effectiveSetScore: Double) -> Double {
        let base = biomechanics?.maxJointStress ?? 1
        let painAmplifier = input.painScore >= 5 ? 1.5 : (input.painScore >= 3 ? 1.2 : 1)
        return effectiveSetScore * base * painAmplifier
    }

    private func limitingFlags(
        input: SetStimulusInput,
        profile: ExerciseStimulusProfile,
        biomechanics: ExerciseBiomechanics?
    ) -> [LimitingFactorRisk] {
        var flags: [LimitingFactorRisk] = [profile.limitingFactorRisk]
        if input.painScore >= 5 || (biomechanics?.maxJointStress ?? 0) >= 7 {
            flags.append(.jointStress)
        }
        if (biomechanics?.gripLimitation ?? 0) >= 7 {
            flags.append(.grip)
        }
        if (biomechanics?.stabilityDemand ?? 0) >= 7 {
            flags.append(.stability)
        }
        if (biomechanics?.lowerBackFatigue ?? 0) >= 7 {
            flags.append(.lowerBack)
        }
        if (biomechanics?.skillRequirement ?? 0) >= 7 || input.techniqueScore < 0.7 {
            flags.append(.skill)
        }
        return flags.hsUniquedPreservingOrder()
    }

    private func confidence(input: SetStimulusInput, profile: ExerciseStimulusProfile, biomechanics: ExerciseBiomechanics?) -> Double {
        var confidence = 0.82
        if input.rir == nil && input.rpe == nil { confidence -= 0.12 }
        if input.techniqueScore < 0.75 { confidence -= 0.12 }
        if input.romQualityScore < 0.75 { confidence -= 0.10 }
        if input.painScore >= 5 { confidence -= 0.15 }
        if biomechanics == nil { confidence -= 0.08 }
        if profile.contributionCoefficient < 0.2 { confidence -= 0.06 }
        return confidence.hsClamped01()
    }

    private func explanation(
        input: SetStimulusInput,
        profile: ExerciseStimulusProfile,
        effectiveSetScore: Double,
        lengthened: Double,
        painPenalty: Double,
        flags: [LimitingFactorRisk]
    ) -> String {
        let rirText = input.rir.map { "RIR \(String(format: "%.1f", $0))" } ?? "RIR onbekend"
        let painText = painPenalty < 1 ? " pijn verlaagde bruikbare stimulus" : " geen relevante pijnpenalty"
        return "\(rirText), \(profile.role.rawValue) bijdrage \(String(format: "%.2f", profile.contributionCoefficient)), effectieve stimulus \(String(format: "%.2f", effectiveSetScore)), lengthened \(String(format: "%.2f", lengthened));\(painText). Risico: \(flags.map(\.rawValue).joined(separator: ", "))."
    }
}
