import Foundation
import HypertrophyScienceKit

public struct CardioPrescriptionService: Sendable {
    public var configuration: AdaptiveTrainingConfiguration
    public var interferenceRiskService: InterferenceRiskService

    public init(
        configuration: AdaptiveTrainingConfiguration = .standard,
        interferenceRiskService: InterferenceRiskService? = nil
    ) {
        self.configuration = configuration
        self.interferenceRiskService = interferenceRiskService ?? InterferenceRiskService(configuration: configuration)
    }

    public func prescribe(
        userId: String,
        date: Date = Date(),
        status: CardioStatusSnapshot,
        readiness: ReadinessClassification,
        heartRateZones: HeartRateZoneModel?,
        goalHint: CardioPrescriptionGoal? = nil,
        lowerBodyRecoveryDebt: Double,
        lowerBodySoreness: Double,
        energyPhase: EnergyPhase,
        proximityToLegTrainingHours: Double?,
        strengthPerformanceDeclining: Bool = false
    ) -> CardioPrescription {
        let intent = selectIntent(
            status: status,
            readiness: readiness,
            goalHint: goalHint,
            lowerBodyRecoveryDebt: lowerBodyRecoveryDebt,
            strengthPerformanceDeclining: strengthPerformanceDeclining
        )
        let risk = interferenceRiskService.assess(
            cardioType: intent.type,
            intensityZone: intent.zone,
            durationMinutes: intent.duration,
            proximityToLegTrainingHours: proximityToLegTrainingHours,
            lowerBodySoreness: lowerBodySoreness,
            energyPhase: energyPhase,
            readiness: readiness,
            cardioLoad7d: status.cardioLoad7d,
            cardioLoad28d: status.cardioLoad28d,
            afterHeavyLegs: lowerBodyRecoveryDebt > 65
        )

        let adjusted = adjustForRisk(intent: intent, risk: risk, energyPhase: energyPhase, strengthPerformanceDeclining: strengthPerformanceDeclining)
        let hrTarget = heartRateTarget(for: adjusted.zone, zones: heartRateZones)
        let lowZoneConfidence = (heartRateZones?.confidence ?? 0) < configuration.cardio.lowZoneConfidenceCutoff

        let watchInstructions: String
        if lowZoneConfidence || hrTarget == nil {
            watchInstructions = "Houd RPE \(adjusted.rpe.min)-\(adjusted.rpe.max): je moet makkelijk kunnen praten. Trillen bij sessie-einde."
        } else {
            watchInstructions = "Blijf rond \(hrTarget!.min)-\(hrTarget!.max) bpm. Watch trilt boven of onder de zone."
        }

        return CardioPrescription(
            userId: userId,
            date: date,
            type: adjusted.type,
            goal: adjusted.goal,
            durationMinutes: adjusted.duration,
            targetHeartRateMin: hrTarget?.min,
            targetHeartRateMax: hrTarget?.max,
            targetZone: lowZoneConfidence ? nil : adjusted.zone,
            targetRPE: adjusted.rpe,
            preferredTiming: adjusted.timing,
            interferenceRisk: risk.interferenceRiskScore,
            lowerBodyFatigueRisk: risk.lowerBodyMuscleDamageRisk,
            explanation: explanation(intent: adjusted, status: status, readiness: readiness, risk: risk, lowZoneConfidence: lowZoneConfidence),
            watchInstructions: watchInstructions,
            hapticAlertsEnabled: !lowZoneConfidence
        )
    }

    public func makeHeartRateZoneModel(
        userId: String,
        restingHeartRate: Int?,
        maxHeartRate: Int?,
        userConfiguredZones: HeartRateZoneModel? = nil,
        date: Date = Date()
    ) -> HeartRateZoneModel {
        if let userConfiguredZones {
            return userConfiguredZones
        }
        guard let restingHeartRate, let maxHeartRate, maxHeartRate > restingHeartRate + 30 else {
            return .insufficientData(userId: userId, date: date)
        }
        let reserve = maxHeartRate - restingHeartRate
        func bpm(_ fraction: Double) -> Int {
            Int((Double(restingHeartRate) + Double(reserve) * fraction).rounded())
        }
        return HeartRateZoneModel(
            userId: userId,
            zone1Min: bpm(0.50),
            zone1Max: bpm(0.60),
            zone2Min: bpm(0.60),
            zone2Max: bpm(0.70),
            zone3Min: bpm(0.70),
            zone3Max: bpm(0.80),
            zone4Min: bpm(0.80),
            zone4Max: bpm(0.90),
            zone5Min: bpm(0.90),
            zone5Max: maxHeartRate,
            method: .heartRateReserve,
            confidence: 0.62,
            lastUpdated: date
        )
    }
}

private extension CardioPrescriptionService {
    struct CardioIntent {
        var type: CardioPrescriptionType
        var goal: CardioPrescriptionGoal
        var duration: Int
        var zone: Int
        var rpe: ClosedDurationRange
        var timing: CardioTimingPreference
    }

    func selectIntent(
        status: CardioStatusSnapshot,
        readiness: ReadinessClassification,
        goalHint: CardioPrescriptionGoal?,
        lowerBodyRecoveryDebt: Double,
        strengthPerformanceDeclining: Bool
    ) -> CardioIntent {
        if readiness == .low || readiness == .deloadRecommended {
            return CardioIntent(
                type: .recoveryWalk,
                goal: readiness == .deloadRecommended ? .deloadSupport : .recovery,
                duration: configuration.cardio.recoveryWalkDurationRange.min + 10,
                zone: 1,
                rpe: ClosedDurationRange(min: 2, max: 4),
                timing: .flexible
            )
        }

        if goalHint == .workCapacity && status.conditioningStatus == .good && lowerBodyRecoveryDebt < 45 && !strengthPerformanceDeclining {
            return CardioIntent(type: .intervals, goal: .workCapacity, duration: 16, zone: 4, rpe: ClosedDurationRange(min: 7, max: 8), timing: .separateBy3hPlus)
        }

        if status.conditioningStatus == .poor || status.conditioningStatus == .belowTarget {
            let type: CardioPrescriptionType = lowerBodyRecoveryDebt > 60 ? .walk : .inclineWalk
            return CardioIntent(
                type: type,
                goal: goalHint ?? .aerobicBase,
                duration: configuration.cardio.aerobicBaseDurationRange.min + 5,
                zone: 2,
                rpe: ClosedDurationRange(min: 3, max: 5),
                timing: .separateBy3hPlus
            )
        }

        return CardioIntent(
            type: .walk,
            goal: goalHint ?? .healthMinimum,
            duration: configuration.cardio.addonDurationRange.max,
            zone: 1,
            rpe: ClosedDurationRange(min: 2, max: 4),
            timing: .afterResistance
        )
    }

    func adjustForRisk(
        intent: CardioIntent,
        risk: InterferenceRiskProfile,
        energyPhase: EnergyPhase,
        strengthPerformanceDeclining: Bool
    ) -> CardioIntent {
        var adjusted = intent
        if risk.recommendation == .avoidToday || risk.recommendation == .reduceIntensity {
            adjusted.type = .recoveryWalk
            adjusted.goal = .recovery
            adjusted.zone = 1
            adjusted.rpe = ClosedDurationRange(min: 2, max: 4)
            adjusted.duration = min(adjusted.duration, configuration.cardio.recoveryWalkDurationRange.max)
            adjusted.timing = .flexible
        } else if risk.recommendation == .reduceDuration {
            adjusted.duration = max(configuration.cardio.addonDurationRange.min, adjusted.duration - 15)
        }
        if energyPhase == .deficit && strengthPerformanceDeclining {
            adjusted.zone = min(adjusted.zone, 2)
            adjusted.type = adjusted.type == .intervals ? .walk : adjusted.type
            adjusted.duration = min(adjusted.duration, configuration.cardio.aerobicBaseDurationRange.min)
            adjusted.rpe = ClosedDurationRange(min: 2, max: min(5, adjusted.rpe.max))
        }
        return adjusted
    }

    func heartRateTarget(for zone: Int, zones: HeartRateZoneModel?) -> (min: Int, max: Int)? {
        guard let zones, zones.method != .insufficientData else { return nil }
        switch zone {
        case 1: return (zones.zone1Min, zones.zone1Max)
        case 2: return (zones.zone2Min, zones.zone2Max)
        case 3: return (zones.zone3Min, zones.zone3Max)
        case 4: return (zones.zone4Min, zones.zone4Max)
        default: return (zones.zone5Min, zones.zone5Max)
        }
    }

    func explanation(
        intent: CardioIntent,
        status: CardioStatusSnapshot,
        readiness: ReadinessClassification,
        risk: InterferenceRiskProfile,
        lowZoneConfidence: Bool
    ) -> String {
        var parts: [String] = []
        if readiness == .low || readiness == .deloadRecommended {
            parts.append("Hypertrofiebelasting heeft vandaag lagere waarde; een rustige wandeling ondersteunt herstel zonder prestatiejacht.")
        } else if status.conditioningStatus == .belowTarget || status.conditioningStatus == .poor {
            parts.append("Je cardio baseline zit onder target, dus een lage-intensiteit sessie verhoogt work capacity met beperkt hypertrofieconflict.")
        } else {
            parts.append("Cardio blijft onderhoudend en laag interfererend.")
        }
        if risk.interferenceRiskScore >= configuration.interference.acceptableRiskScore {
            parts.append("De intensiteit/duur is verlaagd omdat lower-body fatigue of timing rond leg training het interferentierisico verhoogt.")
        }
        if lowZoneConfidence {
            parts.append("Hartslagzones hebben lage confidence; gebruik RPE en talk-test als primaire sturing.")
        }
        parts.append("Voorgesteld: \(intent.duration) min \(intent.type.rawValue), RPE \(intent.rpe.min)-\(intent.rpe.max).")
        return parts.joined(separator: " ")
    }
}

