import Foundation
import PT3Core
import HypertrophyScienceKit
import PT3HealthKitIntegration

public protocol AdaptiveHealthDataProviding: Sendable {
    func fetchCardioConditioningInput(userId: EntityID, date: Date) async throws -> CardioConditioningInput
    func fetchHeartRateZoneModel(userId: EntityID) async throws -> HeartRateZoneModel?
}

public protocol AdaptiveWatchDecisionCommunicating: Sendable {
    func sendDailyDecision(_ decision: DailyTrainingDecision) async throws
    func sendCardioPrescription(_ prescription: CardioPrescription) async throws
}

public protocol AdaptiveTrainingSyncing: Sendable {
    func queueDailyDecision(_ decision: DailyTrainingDecision) async throws
    func queueCardioPrescription(_ prescription: CardioPrescription) async throws
    func queueAdaptiveSplitState(_ state: AdaptiveSplitState) async throws
}

public struct LocalOnlyAdaptiveHealthDataProvider: AdaptiveHealthDataProviding {
    private let healthKitService: HealthKitServiceProtocol

    public init(healthKitService: HealthKitServiceProtocol) {
        self.healthKitService = healthKitService
    }

    public func fetchCardioConditioningInput(userId: EntityID, date: Date) async throws -> CardioConditioningInput {
        let hrv = try await healthKitService.fetchLatestHRV()
        let rhrTrend = try await healthKitService.fetchRestingHeartRateTrend(days: 28)
        let walkingHR = try await healthKitService.fetchWalkingHeartRateAverageTrend(days: 28)
        let vo2Max = try await healthKitService.fetchVO2MaxTrend(days: 90)
        let activeEnergy = try await healthKitService.fetchActiveEnergyBurned(days: 7)
        let steps = try await healthKitService.fetchStepCount(days: 7)
        let recovery = try await healthKitService.fetchHeartRateRecoveryTrend(days: 28)
        let latestRHR = rhrTrend.sorted { $0.date < $1.date }.last?.restingHeartRate
        let baselineRHRValues = rhrTrend.compactMap(\.restingHeartRate)
        let baseline = baselineRHRValues.adaptiveAverage
        let latestWalkingHR = walkingHR.sorted { $0.date < $1.date }.last?.value
        let walkingBaseline = walkingHR.map(\.value).adaptiveAverage
        let latestVO2 = vo2Max.sorted { $0.date < $1.date }.last?.value
        let sleep = try await healthKitService.fetchSleepSummary(for: date)

        return CardioConditioningInput(
            userId: userId,
            date: date,
            vo2Max: latestVO2,
            vo2MaxTrend: trend(from: vo2Max.map(\.value), improvingWhenHigher: true),
            vo2MaxSamples: vo2Max.count,
            restingHeartRate: latestRHR,
            restingHeartRateDelta28d: zipLatestDelta(latest: latestRHR, baseline: baseline),
            walkingHeartRateAverage: latestWalkingHR,
            walkingHeartRateDelta28d: zipLatestDelta(latest: latestWalkingHR, baseline: walkingBaseline),
            heartRateRecovery: recovery.sorted { $0.date < $1.date }.last?.value,
            hrvSDNN: hrv,
            hrvTrend: .insufficientData,
            weeklyZoneMinutes: [:],
            weeklySteps: Int(steps.map(\.value).reduce(0, +)),
            activeEnergy: activeEnergy.map(\.value).reduce(0, +),
            cardioLoad7d: min(100, activeEnergy.map(\.value).reduce(0, +) / 70),
            cardioLoad28d: 0,
            dataDays: max(steps.count, sleep == nil && hrv == nil && latestRHR == nil ? 0 : 1)
        )
    }

    public func fetchHeartRateZoneModel(userId: EntityID) async throws -> HeartRateZoneModel? {
        nil
    }

    private func zipLatestDelta(latest: Double?, baseline: Double?) -> Double? {
        guard let latest, let baseline else { return nil }
        return latest - baseline
    }

    private func trend(from values: [Double], improvingWhenHigher: Bool) -> AdaptiveTrend {
        guard values.count >= 4 else { return .insufficientData }
        let midpoint = values.count / 2
        guard let first = Array(values.prefix(midpoint)).adaptiveAverage,
              let second = Array(values.suffix(values.count - midpoint)).adaptiveAverage
        else { return .insufficientData }
        let delta = second - first
        guard abs(delta) > 0.1 else { return .stable }
        if improvingWhenHigher {
            return delta > 0 ? .improving : .declining
        }
        return delta < 0 ? .improving : .declining
    }
}

public struct NoopAdaptiveTrainingSync: AdaptiveTrainingSyncing {
    public init() {}
    public func queueDailyDecision(_ decision: DailyTrainingDecision) async throws {}
    public func queueCardioPrescription(_ prescription: CardioPrescription) async throws {}
    public func queueAdaptiveSplitState(_ state: AdaptiveSplitState) async throws {}
}

public struct NoopWatchDecisionCommunicator: AdaptiveWatchDecisionCommunicating {
    public init() {}
    public func sendDailyDecision(_ decision: DailyTrainingDecision) async throws {}
    public func sendCardioPrescription(_ prescription: CardioPrescription) async throws {}
}
