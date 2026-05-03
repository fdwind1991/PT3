import Foundation
import PT3Core

public struct SleepSummary: Equatable, Sendable {
    public var durationHours: Double
    public var qualityScore: Double?

    public init(durationHours: Double, qualityScore: Double? = nil) {
        self.durationHours = durationHours
        self.qualityScore = qualityScore
    }
}

public enum HealthKitAuthorizationState: Equatable, Sendable {
    case unavailable
    case notDetermined
    case authorized
    case denied
}

public struct HealthQuantityPoint: Equatable, Sendable {
    public var date: Date
    public var value: Double

    public init(date: Date, value: Double) {
        self.date = date
        self.value = value
    }
}

public struct HealthWorkoutSummary: Equatable, Sendable {
    public var startDate: Date
    public var endDate: Date
    public var durationMinutes: Double
    public var activityType: String
    public var activeEnergyKcal: Double?
    public var distanceMeters: Double?

    public init(
        startDate: Date,
        endDate: Date,
        durationMinutes: Double,
        activityType: String,
        activeEnergyKcal: Double? = nil,
        distanceMeters: Double? = nil
    ) {
        self.startDate = startDate
        self.endDate = endDate
        self.durationMinutes = durationMinutes
        self.activityType = activityType
        self.activeEnergyKcal = activeEnergyKcal
        self.distanceMeters = distanceMeters
    }
}

public protocol HealthKitServiceProtocol: Sendable {
    func requestAuthorization(writeWorkouts: Bool) async throws -> HealthKitAuthorizationState
    func fetchLatestHRV() async throws -> Double?
    func fetchHRVTrend(days: Int) async throws -> [RecoveryMetric]
    func fetchRestingHeartRateTrend(days: Int) async throws -> [RecoveryMetric]
    func fetchWalkingHeartRateAverageTrend(days: Int) async throws -> [HealthQuantityPoint]
    func fetchVO2MaxTrend(days: Int) async throws -> [HealthQuantityPoint]
    func fetchActiveEnergyBurned(days: Int) async throws -> [HealthQuantityPoint]
    func fetchStepCount(days: Int) async throws -> [HealthQuantityPoint]
    func fetchWalkingRunningDistance(days: Int) async throws -> [HealthQuantityPoint]
    func fetchHeartRateRecoveryTrend(days: Int) async throws -> [HealthQuantityPoint]
    func fetchWorkoutSummaries(days: Int) async throws -> [HealthWorkoutSummary]
    func fetchSleepSummary(for date: Date) async throws -> SleepSummary?
    func observeHealthChanges() async
    func writeWorkoutSessionIfAllowed(_ session: WorkoutSession, privacySettings: PrivacySettings) async throws
}

#if canImport(HealthKit) && (os(iOS) || os(watchOS))
import HealthKit

public final class HealthKitService: HealthKitServiceProtocol, @unchecked Sendable {
    private let store = HKHealthStore()

    public init() {}

    public func requestAuthorization(writeWorkouts: Bool) async throws -> HealthKitAuthorizationState {
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        var readTypes = Set<HKObjectType>()
        [
            HKObjectType.quantityType(forIdentifier: .heartRate),
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN),
            HKObjectType.quantityType(forIdentifier: .restingHeartRate),
            HKObjectType.quantityType(forIdentifier: .walkingHeartRateAverage),
            HKObjectType.quantityType(forIdentifier: .vo2Max),
            HKObjectType.quantityType(forIdentifier: .stepCount),
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning),
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
        ]
        .compactMap { $0 }
        .forEach { readTypes.insert($0) }
        if let activeEnergy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            readTypes.insert(activeEnergy)
        }
        if #available(iOS 16.0, watchOS 9.0, *),
           let heartRateRecovery = HKObjectType.quantityType(forIdentifier: .heartRateRecoveryOneMinute) {
            readTypes.insert(heartRateRecovery)
        }
        readTypes.insert(HKObjectType.workoutType())
        let writeTypes: Set<HKSampleType> = writeWorkouts ? [HKObjectType.workoutType()] : []

        try await store.requestAuthorization(toShare: writeTypes, read: readTypes)
        return .authorized
    }

    public func fetchLatestHRV() async throws -> Double? {
        try await fetchLatestQuantity(identifier: .heartRateVariabilitySDNN, unit: .secondUnit(with: .milli))
    }

    public func fetchHRVTrend(days: Int) async throws -> [RecoveryMetric] {
        try await fetchDailyQuantityTrend(identifier: .heartRateVariabilitySDNN, unit: .secondUnit(with: .milli), days: days)
    }

    public func fetchRestingHeartRateTrend(days: Int) async throws -> [RecoveryMetric] {
        try await fetchDailyQuantityTrend(identifier: .restingHeartRate, unit: .count().unitDivided(by: .minute()), days: days)
    }

    public func fetchWalkingHeartRateAverageTrend(days: Int) async throws -> [HealthQuantityPoint] {
        try await fetchDailyQuantityPoints(identifier: .walkingHeartRateAverage, unit: .count().unitDivided(by: .minute()), options: .discreteAverage, days: days)
    }

    public func fetchVO2MaxTrend(days: Int) async throws -> [HealthQuantityPoint] {
        let unit = HKUnit.literUnit(with: .milli)
            .unitDivided(by: .gramUnit(with: .kilo))
            .unitDivided(by: .minute())
        return try await fetchDailyQuantityPoints(identifier: .vo2Max, unit: unit, options: .discreteAverage, days: days)
    }

    public func fetchActiveEnergyBurned(days: Int) async throws -> [HealthQuantityPoint] {
        try await fetchDailyQuantityPoints(identifier: .activeEnergyBurned, unit: .kilocalorie(), options: .cumulativeSum, days: days)
    }

    public func fetchStepCount(days: Int) async throws -> [HealthQuantityPoint] {
        try await fetchDailyQuantityPoints(identifier: .stepCount, unit: .count(), options: .cumulativeSum, days: days)
    }

    public func fetchWalkingRunningDistance(days: Int) async throws -> [HealthQuantityPoint] {
        try await fetchDailyQuantityPoints(identifier: .distanceWalkingRunning, unit: .meter(), options: .cumulativeSum, days: days)
    }

    public func fetchHeartRateRecoveryTrend(days: Int) async throws -> [HealthQuantityPoint] {
        if #available(iOS 16.0, watchOS 9.0, *) {
            return try await fetchDailyQuantityPoints(identifier: .heartRateRecoveryOneMinute, unit: .count().unitDivided(by: .minute()), options: .discreteAverage, days: days)
        }
        return []
    }

    public func fetchWorkoutSummaries(days: Int) async throws -> [HealthWorkoutSummary] {
        let calendar = Calendar.current
        let end = Date()
        let start = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: end)) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        return try await withCheckedThrowingContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let summaries = (samples as? [HKWorkout] ?? []).map { workout in
                    HealthWorkoutSummary(
                        startDate: workout.startDate,
                        endDate: workout.endDate,
                        durationMinutes: workout.duration / 60,
                        activityType: "\(workout.workoutActivityType.rawValue)",
                        activeEnergyKcal: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
                        distanceMeters: workout.totalDistance?.doubleValue(for: .meter())
                    )
                }
                continuation.resume(returning: summaries)
            }
            store.execute(query)
        }
    }

    public func fetchSleepSummary(for date: Date) async throws -> SleepSummary? {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start),
              let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
        else { return nil }

        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let asleepSeconds = (samples as? [HKCategorySample] ?? [])
                    .filter { $0.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue || $0.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue || $0.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue || $0.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue }
                    .reduce(0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }
                continuation.resume(returning: SleepSummary(durationHours: asleepSeconds / 3600))
            }
            store.execute(query)
        }
    }

    public func observeHealthChanges() async {
    }

    public func writeWorkoutSessionIfAllowed(_ session: WorkoutSession, privacySettings: PrivacySettings) async throws {
        guard privacySettings.allowWorkoutWriteToHealthKit, let endedAt = session.endedAt else { return }
        let workout = HKWorkout(
            activityType: .traditionalStrengthTraining,
            start: session.startedAt,
            end: endedAt,
            duration: endedAt.timeIntervalSince(session.startedAt),
            totalEnergyBurned: nil,
            totalDistance: nil,
            metadata: ["PT3WorkoutDayType": session.dayType.rawValue]
        )
        try await store.save(workout)
    }

    private func fetchLatestQuantity(identifier: HKQuantityTypeIdentifier, unit: HKUnit) async throws -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    private func fetchDailyQuantityTrend(identifier: HKQuantityTypeIdentifier, unit: HKUnit, days: Int) async throws -> [RecoveryMetric] {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return [] }
        let calendar = Calendar.current
        let end = Date()
        let start = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: end)) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsCollectionQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .discreteAverage,
                anchorDate: calendar.startOfDay(for: end),
                intervalComponents: DateComponents(day: 1)
            )
            query.initialResultsHandler = { _, collection, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                var metrics: [RecoveryMetric] = []
                collection?.enumerateStatistics(from: start, to: end) { statistics, _ in
                    guard let average = statistics.averageQuantity()?.doubleValue(for: unit) else { return }
                    metrics.append(RecoveryMetric(
                        userId: "local-health",
                        date: statistics.startDate,
                        hrvSDNN: identifier == .heartRateVariabilitySDNN ? average : nil,
                        restingHeartRate: identifier == .restingHeartRate ? average : nil
                    ))
                }
                continuation.resume(returning: metrics)
            }
            store.execute(query)
        }
    }

    private func fetchDailyQuantityPoints(
        identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        options: HKStatisticsOptions,
        days: Int
    ) async throws -> [HealthQuantityPoint] {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return [] }
        let calendar = Calendar.current
        let end = Date()
        let start = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: end)) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsCollectionQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: options,
                anchorDate: calendar.startOfDay(for: end),
                intervalComponents: DateComponents(day: 1)
            )
            query.initialResultsHandler = { _, collection, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                var points: [HealthQuantityPoint] = []
                collection?.enumerateStatistics(from: start, to: end) { statistics, _ in
                    let quantity = options.contains(.cumulativeSum) ? statistics.sumQuantity() : statistics.averageQuantity()
                    guard let value = quantity?.doubleValue(for: unit) else { return }
                    points.append(HealthQuantityPoint(date: statistics.startDate, value: value))
                }
                continuation.resume(returning: points)
            }
            store.execute(query)
        }
    }
}
#else
public struct HealthKitService: HealthKitServiceProtocol {
    public init() {}

    public func requestAuthorization(writeWorkouts: Bool) async throws -> HealthKitAuthorizationState { .unavailable }
    public func fetchLatestHRV() async throws -> Double? { nil }
    public func fetchHRVTrend(days: Int) async throws -> [RecoveryMetric] { [] }
    public func fetchRestingHeartRateTrend(days: Int) async throws -> [RecoveryMetric] { [] }
    public func fetchWalkingHeartRateAverageTrend(days: Int) async throws -> [HealthQuantityPoint] { [] }
    public func fetchVO2MaxTrend(days: Int) async throws -> [HealthQuantityPoint] { [] }
    public func fetchActiveEnergyBurned(days: Int) async throws -> [HealthQuantityPoint] { [] }
    public func fetchStepCount(days: Int) async throws -> [HealthQuantityPoint] { [] }
    public func fetchWalkingRunningDistance(days: Int) async throws -> [HealthQuantityPoint] { [] }
    public func fetchHeartRateRecoveryTrend(days: Int) async throws -> [HealthQuantityPoint] { [] }
    public func fetchWorkoutSummaries(days: Int) async throws -> [HealthWorkoutSummary] { [] }
    public func fetchSleepSummary(for date: Date) async throws -> SleepSummary? { nil }
    public func observeHealthChanges() async {}
    public func writeWorkoutSessionIfAllowed(_ session: WorkoutSession, privacySettings: PrivacySettings) async throws {}
}
#endif
