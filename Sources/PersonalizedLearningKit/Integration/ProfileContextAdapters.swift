import Foundation
import PT3Core

public struct PersonalizedProfileContextAdapter: Sendable {
    public init() {}

    public func confidenceModifier(for context: ProfileLearningContext?) -> Double {
        guard let context else { return 0.72 }
        if context.profileConfidence < 0.3 || context.profileCompletenessScore < 35 {
            return 0.78
        }
        if context.profileConfidence < 0.6 {
            return 0.9
        }
        return 1
    }

    public func bodyweightRelativeE1RMTrend(
        previousE1RMKg: Double,
        currentE1RMKg: Double,
        previousBodyMassKg: Double?,
        currentBodyMassKg: Double?
    ) -> Double? {
        guard let previousBodyMassKg, let currentBodyMassKg,
              previousBodyMassKg > 0, currentBodyMassKg > 0
        else { return nil }
        let previousRelative = previousE1RMKg / previousBodyMassKg
        let currentRelative = currentE1RMKg / currentBodyMassKg
        guard previousRelative > 0 else { return nil }
        return (currentRelative - previousRelative) / previousRelative
    }

    public func shouldUseProfilePriors(context: ProfileLearningContext?, personalizedDataPoints: Int) -> Bool {
        guard let context else { return false }
        return personalizedDataPoints < 4 && context.profileConfidence > 0.2
    }

    public func profileSignalSummary(context: ProfileLearningContext?) -> [String] {
        guard let context else {
            return ["Profieldata ontbreekt; PT 3.0 gebruikt algemene natural-bodybuilding defaults."]
        }
        var signals = ["Profielconfidence \(Int(context.profileConfidence * 100))%"]
        if let bodyMass = context.bodyMassKg {
            signals.append("Bodyweight-relative strength mogelijk bij \(String(format: "%.1f", bodyMass)) kg")
        }
        if context.trainingNormSex == .unspecified {
            signals.append("Trainingsnorm-sekse overgeslagen; normalisatie blijft conservatiever.")
        }
        return signals
    }
}
