import Foundation
import HypertrophyScienceKit

public struct InterferenceRiskService: Sendable {
    public var configuration: AdaptiveTrainingConfiguration

    public init(configuration: AdaptiveTrainingConfiguration = .standard) {
        self.configuration = configuration
    }

    public func assess(
        cardioType: CardioPrescriptionType,
        intensityZone: Int,
        durationMinutes: Int,
        proximityToLegTrainingHours: Double?,
        lowerBodySoreness: Double,
        energyPhase: EnergyPhase,
        readiness: ReadinessClassification,
        cardioLoad7d: Double,
        cardioLoad28d: Double,
        afterHeavyLegs: Bool = false
    ) -> InterferenceRiskProfile {
        let typeRisk = baseRisk(for: cardioType)
        let zone = max(1, min(5, intensityZone))
        let intensityRisk = Double(zone - 1) * 11
        let durationRisk = durationMinutes > configuration.interference.longDurationMinutes ? 16 : Double(durationMinutes) / 90 * 10
        let proximityRisk = legProximityRisk(hours: proximityToLegTrainingHours)
        let sorenessRisk = lowerBodySoreness >= configuration.interference.lowerBodySorenessHigh ? 18 : lowerBodySoreness * 1.7
        let energyRisk: Double = energyPhase == .deficit ? 10 : 0
        let readinessRisk: Double = readiness == .low || readiness == .deloadRecommended ? 15 : readiness == .caution ? 7 : 0
        let loadRatio = cardioLoad28d > 0 ? cardioLoad7d / max(1, cardioLoad28d / 4) : 1
        let loadRisk: Double = loadRatio >= configuration.interference.highCardioLoadRatio ? 12 : 0
        let heavyLegRisk: Double = afterHeavyLegs ? 12 : 0

        let exposureRisk = typeRisk + intensityRisk + durationRisk
        let recoveryRisk = proximityRisk + sorenessRisk + energyRisk + readinessRisk
        var score = exposureRisk + recoveryRisk + loadRisk + heavyLegRisk
        if cardioType == .walk || cardioType == .recoveryWalk {
            score -= 18
        }
        score = score.adaptiveClampedScore()

        let recommendation: InterferenceRecommendation
        if score >= configuration.interference.highRiskScore {
            recommendation = zone >= 4 || cardioType == .easyRun || cardioType == .intervals ? .avoidToday : .reduceIntensity
        } else if score >= configuration.interference.acceptableRiskScore {
            recommendation = proximityRisk >= 18 ? .separateFromLegs : .reduceDuration
        } else if score >= 25 {
            recommendation = .acceptable
        } else {
            recommendation = .safe
        }

        return InterferenceRiskProfile(
            cardioType: cardioType,
            intensityZone: zone,
            durationMinutes: durationMinutes,
            proximityToLegTrainingHours: proximityToLegTrainingHours,
            lowerBodyMuscleDamageRisk: lowerBodyDamageRisk(cardioType: cardioType, zone: zone, soreness: lowerBodySoreness),
            glycogenDemand: glycogenDemand(zone: zone, durationMinutes: durationMinutes),
            systemicFatigueCost: systemicCost(cardioType: cardioType, zone: zone, durationMinutes: durationMinutes),
            interferenceRiskScore: score,
            recommendation: recommendation
        )
    }

    private func baseRisk(for type: CardioPrescriptionType) -> Double {
        switch type {
        case .walk, .recoveryWalk: return 6
        case .inclineWalk: return 12
        case .cycling: return 16
        case .rower: return 24
        case .easyRun: return 32
        case .intervals: return 44
        }
    }

    private func legProximityRisk(hours: Double?) -> Double {
        guard let hours else { return 0 }
        if hours <= configuration.interference.veryCloseToLegTrainingHours { return 26 }
        if hours <= configuration.interference.closeToLegTrainingHours { return 16 }
        if hours <= 36 { return 8 }
        return 0
    }

    private func lowerBodyDamageRisk(cardioType: CardioPrescriptionType, zone: Int, soreness: Double) -> Double {
        let base: Double
        switch cardioType {
        case .walk, .recoveryWalk: base = 8
        case .inclineWalk: base = 18
        case .cycling: base = 22
        case .rower: base = 28
        case .easyRun: base = 55
        case .intervals: base = 68
        }
        return (base + Double(zone - 1) * 7 + soreness * 3).adaptiveClampedScore()
    }

    private func glycogenDemand(zone: Int, durationMinutes: Int) -> Double {
        (Double(zone) * 8 + Double(durationMinutes) * 0.45).adaptiveClampedScore()
    }

    private func systemicCost(cardioType: CardioPrescriptionType, zone: Int, durationMinutes: Int) -> Double {
        let multiplier: Double = cardioType == .intervals ? 1.5 : cardioType == .easyRun ? 1.2 : 1
        return (Double(zone) * Double(durationMinutes) * 0.45 * multiplier).adaptiveClampedScore()
    }
}
