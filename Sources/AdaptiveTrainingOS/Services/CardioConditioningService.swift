import Foundation

public struct CardioConditioningService: Sendable {
    public var configuration: AdaptiveTrainingConfiguration

    public init(configuration: AdaptiveTrainingConfiguration = .standard) {
        self.configuration = configuration
    }

    public func makeSnapshot(from input: CardioConditioningInput) -> CardioStatusSnapshot {
        let zone1 = input.weeklyZoneMinutes[1] ?? 0
        let zone2 = input.weeklyZoneMinutes[2] ?? 0
        let zone3 = input.weeklyZoneMinutes[3] ?? 0
        let zone4 = input.weeklyZoneMinutes[4] ?? 0
        let zone5 = input.weeklyZoneMinutes[5] ?? 0
        let zone12 = zone1 + zone2
        let averageSteps = input.dataDays > 0 ? input.weeklySteps / max(1, min(7, input.dataDays)) : 0

        guard input.dataDays >= configuration.response.minimumCardioWeeks * 7 || zone12 > 0 || input.restingHeartRateDelta28d != nil else {
            return CardioStatusSnapshot(
                userId: input.userId,
                date: input.date,
                vo2Max: input.vo2Max,
                hrvSDNN: input.hrvSDNN,
                weeklySteps: input.weeklySteps,
                averageDailySteps: averageSteps,
                cardioLoad7d: input.cardioLoad7d,
                cardioLoad28d: input.cardioLoad28d,
                aerobicBaseScore: 0,
                conditioningStatus: .unknown,
                confidence: 0.15,
                notes: "Onvoldoende cardio- en HealthKit-historie voor een betrouwbare conditiestatus."
            )
        }

        var score = min(55, zone12 / configuration.cardio.goodZone12MinutesPerWeek * 55)
        if averageSteps >= configuration.cardio.minimumAverageDailySteps { score += 12 }
        if let delta = input.restingHeartRateDelta28d {
            if delta <= configuration.cardio.goodRestingHeartRateTrendBPM {
                score += 12
            } else if delta >= configuration.cardio.highRestingHeartRateTrendBPM {
                score -= 18
            }
        }
        if input.walkingHeartRateDelta28d.map({ $0 < 0 }) == true { score += 6 }
        if input.heartRateRecovery.map({ $0 >= 20 }) == true { score += 6 }
        if input.vo2Max != nil && input.vo2MaxSamples >= 2 {
            score += input.vo2MaxTrend == .improving ? 5 : 0
            score -= input.vo2MaxTrend == .declining ? 5 : 0
        }

        let status = classify(zone12Minutes: zone12, averageSteps: averageSteps, rhrDelta: input.restingHeartRateDelta28d, score: score)
        let confidenceSignals = [
            input.dataDays >= 14,
            zone12 > 0,
            input.restingHeartRateDelta28d != nil,
            input.vo2MaxSamples >= 2,
            input.heartRateRecovery != nil
        ].filter { $0 }.count
        let confidence = min(0.9, 0.25 + Double(confidenceSignals) * 0.14)

        return CardioStatusSnapshot(
            userId: input.userId,
            date: input.date,
            vo2Max: input.vo2Max,
            vo2MaxTrend: input.vo2MaxSamples >= 2 ? input.vo2MaxTrend : .insufficientData,
            restingHeartRate: input.restingHeartRate,
            restingHeartRateTrend: trendFromRHR(delta: input.restingHeartRateDelta28d),
            walkingHeartRateAverage: input.walkingHeartRateAverage,
            walkingHeartRateTrend: trendFromWalkingHR(delta: input.walkingHeartRateDelta28d),
            heartRateRecovery: input.heartRateRecovery,
            hrvSDNN: input.hrvSDNN,
            hrvTrend: input.hrvTrend,
            weeklyZone1Minutes: zone1,
            weeklyZone2Minutes: zone2,
            weeklyZone3Minutes: zone3,
            weeklyZone4Minutes: zone4,
            weeklyZone5Minutes: zone5,
            weeklySteps: input.weeklySteps,
            averageDailySteps: averageSteps,
            activeEnergy: input.activeEnergy,
            cardioLoad7d: input.cardioLoad7d,
            cardioLoad28d: input.cardioLoad28d,
            aerobicBaseScore: score,
            conditioningStatus: status,
            confidence: confidence,
            notes: "Conditiestatus gebruikt lage-intensiteit volume, rusthartslagtrend, stappen en beschikbare HR-data als gecombineerde signalen."
        )
    }

    private func classify(zone12Minutes: Double, averageSteps: Int, rhrDelta: Double?, score: Double) -> CardioConditioningStatus {
        let highRHR = rhrDelta.map { $0 >= configuration.cardio.highRestingHeartRateTrendBPM } ?? false
        if zone12Minutes < 30 && averageSteps < configuration.cardio.minimumAverageDailySteps / 2 && highRHR {
            return .poor
        }
        if zone12Minutes < configuration.cardio.minimumZone12MinutesPerWeek || highRHR {
            return .belowTarget
        }
        if zone12Minutes >= configuration.cardio.excellentZone12MinutesPerWeek && score >= 82 {
            return .excellent
        }
        if zone12Minutes >= configuration.cardio.goodZone12MinutesPerWeek && score >= 68 {
            return .good
        }
        return .adequate
    }

    private func trendFromRHR(delta: Double?) -> AdaptiveTrend {
        guard let delta else { return .insufficientData }
        if delta >= configuration.cardio.highRestingHeartRateTrendBPM { return .declining }
        if delta <= -2 { return .improving }
        return .stable
    }

    private func trendFromWalkingHR(delta: Double?) -> AdaptiveTrend {
        guard let delta else { return .insufficientData }
        if delta >= 4 { return .declining }
        if delta <= -3 { return .improving }
        return .stable
    }
}

