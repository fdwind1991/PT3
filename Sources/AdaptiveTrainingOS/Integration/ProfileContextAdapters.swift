import Foundation
import PT3Core

public struct AdaptiveProfileContextAdapter: Sendable {
    public init() {}

    public func signals(from context: AdaptiveProfileContext?) -> [String] {
        guard let context else {
            return ["Profiel onvolledig; adaptive scoring gebruikt algemene defaults."]
        }
        var signals: [String] = []
        switch context.upperLowerStrengthBalance.status {
        case .unknown:
            signals.append("Upper/lower balans nog onbekend.")
        case .balanced:
            signals.append("Upper/lower krachtbalans lijkt voorlopig neutraal.")
        case .upperDominant:
            signals.append("Upper-body krachtindex is hoger dan lower-body.")
        case .lowerDominant:
            signals.append("Lower-body krachtindex is hoger dan upper-body.")
        case .posteriorChainLagging:
            signals.append("Posterior-chain baseline blijft achter.")
        case .pressingLagging:
            signals.append("Pressing baseline blijft achter.")
        case .pullingLagging:
            signals.append("Pulling baseline blijft achter.")
        }
        if context.trainingNormSex == .unspecified {
            signals.append("Geen trainingsnorm-sekse ingesteld; geen geslachtsgebonden schema-aannames.")
        }
        return signals
    }

    public func bodyMassChangeRequiresRecalculation(previousBodyMassKg: Double?, currentBodyMassKg: Double?) -> Bool {
        BodyMetricsService().shouldRecalculateStrength(previousBodyMassKg: previousBodyMassKg, currentBodyMassKg: currentBodyMassKg)
    }

    public func usesGenderedProgramming(_ context: AdaptiveProfileContext?) -> Bool {
        false
    }
}
