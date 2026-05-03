import Foundation

public struct RecoveryReadinessService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func calculateDecision(context: RecoveryContext) -> ReadinessDecision {
        let thresholds = configuration.readiness
        var score = 75.0
        var signals: [String] = []
        var blockers: [String] = []
        var recoveryHits = 0

        if let hrvZ = context.hrvZScore {
            signals.append("HRV z-score \(String(format: "%.2f", hrvZ))")
            if hrvZ <= thresholds.lowHRVZScore {
                score -= 8
                recoveryHits += 1
                blockers.append("HRV onder baseline")
            } else if hrvZ >= 0.75 {
                score += 5
            }
        }

        if let rhrDelta = context.restingHeartRateDelta {
            signals.append("Rusthartslag delta \(String(format: "%.1f", rhrDelta)) bpm")
            if rhrDelta >= thresholds.highRHRDelta {
                score -= 9
                recoveryHits += 1
                blockers.append("rusthartslag verhoogd")
            } else if rhrDelta <= -2 {
                score += 3
            }
        }

        if let sleep = context.sleepDuration {
            signals.append("Slaap \(String(format: "%.1f", sleep)) uur")
            if sleep < thresholds.poorSleepHours {
                score -= 12
                recoveryHits += 1
                blockers.append("slaapduur laag")
            } else if sleep >= 7.5 {
                score += 5
            }
        }

        if let efficiency = context.sleepEfficiency {
            signals.append("Slaapefficientie \(Int(efficiency * 100))%")
            if efficiency < thresholds.poorSleepEfficiency {
                score -= 7
                recoveryHits += 1
                blockers.append("slaapefficientie laag")
            }
        }

        if let subjective = context.subjectiveReadiness {
            signals.append("Subjectieve readiness \(String(format: "%.1f", subjective))/10")
            score += (subjective - 7) * 3
            if subjective <= 4 {
                recoveryHits += 1
                blockers.append("subjectieve readiness laag")
            }
        }

        if let soreness = context.sorenessGlobal {
            signals.append("Spierpijn \(String(format: "%.1f", soreness))/10")
            if soreness >= thresholds.highSoreness {
                score -= 12
                recoveryHits += 1
                blockers.append("spierpijn hoog")
            } else if soreness <= 3 {
                score += 3
            }
        }

        if let stress = context.stress, stress >= 7 {
            score -= 6
            recoveryHits += 1
            blockers.append("stress hoog")
        }

        if let previousRPE = context.previousSessionRPE {
            signals.append("Vorige sessie RPE \(String(format: "%.1f", previousRPE))")
            if previousRPE >= 9 {
                score -= 6
                recoveryHits += 1
                blockers.append("vorige sessie zwaar")
            }
        }

        switch context.performanceTrend {
        case .declining:
            score -= 10
            recoveryHits += 1
            blockers.append("prestatie daalt")
        case .improving:
            score += 6
        case .stable, .noisy, .insufficientData:
            break
        }

        if let pain = context.painScore, pain > thresholds.highPain {
            score -= 18
            blockers.append("pijnscore > 5")
            recoveryHits += 1
        }

        let deficitPenalty = energyPhasePenalty(context: context)
        score -= deficitPenalty.scorePenalty
        if let signal = deficitPenalty.signal {
            signals.append(signal)
            blockers.append(signal)
        }

        if let monotony = context.trainingMonotony, monotony >= thresholds.highTrainingMonotony {
            score -= 5
            blockers.append("training monotony hoog")
        }

        let hrvLow = (context.hrvZScore ?? 0) <= thresholds.lowHRVZScore
        let lowHRVOnly = hrvLow && recoveryHits == 1
        let classification = classify(score: score, recoveryHits: recoveryHits, lowHRVOnly: lowHRVOnly, painScore: context.painScore)
        let modifiers = modifiers(for: classification, context: context)
        let confidence = confidence(context: context)

        let explanation: String
        if lowHRVOnly {
            explanation = "HRV is laag, maar slaap, spierpijn, prestatie en overige signalen geven geen deload-signaal. Advies: caution, geen automatische deload."
        } else {
            explanation = explanationForClassification(classification, signals: signals, blockers: blockers)
        }

        return ReadinessDecision(
            score: score.hsClampedScore(),
            classification: classification,
            volumeModifier: modifiers.volume,
            intensityModifier: modifiers.intensity,
            restTimeModifier: modifiers.rest,
            failureExposureModifier: modifiers.failure,
            explanation: explanation,
            blockingSignals: blockers.hsUniquedPreservingOrder(),
            confidence: confidence,
            adjustedMaximumRecoverableSetMultiplier: adjustedMRVMultiplier(context: context, classification: classification)
        )
    }

    private func classify(score: Double, recoveryHits: Int, lowHRVOnly: Bool, painScore: Double?) -> ReadinessClassification {
        if lowHRVOnly { return .caution }
        if let painScore = painScore, painScore > configuration.readiness.highPain + 1 {
            return .low
        }
        if recoveryHits >= 4 && score < configuration.readiness.cautionScore {
            return .deloadRecommended
        }
        if score >= configuration.readiness.highScore { return .high }
        if score >= configuration.readiness.normalScore { return .normal }
        if score >= configuration.readiness.cautionScore { return .caution }
        if score >= configuration.readiness.lowScore { return .low }
        return .deloadRecommended
    }

    private func modifiers(
        for classification: ReadinessClassification,
        context: RecoveryContext
    ) -> (volume: Double, intensity: Double, rest: Double, failure: Double) {
        let deficit = context.energyPhase == .deficit || (context.weightLossRatePercentPerWeek ?? 0) > configuration.readiness.aggressiveWeightLossPercent
        switch classification {
        case .high:
            return (1.0, 1.02, 1.0, deficit ? 0.85 : 1.0)
        case .normal:
            return (1.0, 1.0, 1.0, deficit ? 0.8 : 1.0)
        case .caution:
            return (deficit ? 0.85 : 0.9, 1.0, 1.15, 0.7)
        case .low:
            return (deficit ? 0.6 : 0.7, 0.95, 1.25, 0.35)
        case .deloadRecommended:
            return (0.5, 0.88, 1.2, 0.0)
        }
    }

    private func adjustedMRVMultiplier(context: RecoveryContext, classification: ReadinessClassification) -> Double {
        var multiplier = 1.0
        if context.energyPhase == .deficit { multiplier -= 0.12 }
        if let weightLoss = context.weightLossRatePercentPerWeek, weightLoss > configuration.readiness.aggressiveWeightLossPercent {
            multiplier -= 0.12
        }
        if classification == .low { multiplier -= 0.10 }
        if classification == .deloadRecommended { multiplier -= 0.20 }
        if context.proteinAdherence == .low { multiplier -= 0.05 }
        return multiplier.hsClamped(to: 0.60...1.05)
    }

    private func energyPhasePenalty(context: RecoveryContext) -> (scorePenalty: Double, signal: String?) {
        if let weightLoss = context.weightLossRatePercentPerWeek, weightLoss > configuration.readiness.aggressiveWeightLossPercent {
            return (8, "gewichtsverlies >0.5%/week")
        }
        switch context.energyPhase {
        case .deficit:
            return (4, "energietekort verlaagt herstelmarge")
        case .surplus:
            return (-2, nil)
        case .maintenance, .unknown:
            return (0, nil)
        }
    }

    private func confidence(context: RecoveryContext) -> Double {
        let signals: [Any?] = [
            context.hrvZScore,
            context.restingHeartRateDelta,
            context.sleepDuration,
            context.sleepEfficiency,
            context.subjectiveReadiness,
            context.sorenessGlobal,
            context.previousSessionRPE,
            context.painScore,
            context.trainingStrain
        ]
        let count = signals.compactMap { $0 }.count
        return (0.42 + Double(count) * 0.055).hsClamped(to: 0.42...0.92)
    }

    private func explanationForClassification(
        _ classification: ReadinessClassification,
        signals: [String],
        blockers: [String]
    ) -> String {
        let signalText = signals.isEmpty ? "beperkte data" : signals.joined(separator: ", ")
        let blockerText = blockers.isEmpty ? "geen dominante blokkades" : blockers.joined(separator: ", ")
        switch classification {
        case .high:
            return "Readiness hoog op basis van \(signalText). Houd plan aan; voeg alleen volume toe bij underdosed spieren."
        case .normal:
            return "Readiness normaal. Houd geplande progressie aan. Signalen: \(signalText)."
        case .caution:
            return "Caution: \(blockerText). Houd intensiteit, schrap optionele sets, vermijd extra failure en verleng rust."
        case .low:
            return "Low readiness: \(blockerText). Verlaag volume 20-40%, gebruik stabielere oefeningen en vermijd RIR 0."
        case .deloadRecommended:
            return "Deload aanbevolen door meerdere signalen: \(blockerText). Verlaag volume 40-60%, load 5-15% en geen advanced methods."
        }
    }
}
