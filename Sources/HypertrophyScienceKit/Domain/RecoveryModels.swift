import Foundation

public enum EnergyPhase: String, Codable, CaseIterable, Sendable {
    case surplus
    case maintenance
    case deficit
    case unknown
}

public enum ProteinAdherence: String, Codable, CaseIterable, Sendable {
    case low
    case moderate
    case high
    case unknown
}

public enum ReadinessClassification: String, Codable, CaseIterable, Sendable {
    case high
    case normal
    case caution
    case low
    case deloadRecommended
}

public struct RecoveryContext: Codable, Equatable, Sendable {
    public var date: Date
    public var hrvSDNN: Double?
    public var hrvBaseline28d: Double?
    public var hrvZScore: Double?
    public var restingHeartRate: Double?
    public var restingHeartRateBaseline28d: Double?
    public var restingHeartRateDelta: Double?
    public var sleepDuration: Double?
    public var sleepEfficiency: Double?
    public var subjectiveReadiness: Double?
    public var sorenessGlobal: Double?
    public var sorenessByMuscle: [MuscleId: Double]
    public var stress: Double?
    public var previousSessionRPE: Double?
    public var bodyweightTrend: Double?
    public var energyPhase: EnergyPhase
    public var weightLossRatePercentPerWeek: Double?
    public var proteinAdherence: ProteinAdherence
    public var painScore: Double?
    public var performanceTrend: PerformanceTrend
    public var trainingStrain: Double?
    public var trainingMonotony: Double?

    public init(
        date: Date = Date(),
        hrvSDNN: Double? = nil,
        hrvBaseline28d: Double? = nil,
        hrvZScore: Double? = nil,
        restingHeartRate: Double? = nil,
        restingHeartRateBaseline28d: Double? = nil,
        restingHeartRateDelta: Double? = nil,
        sleepDuration: Double? = nil,
        sleepEfficiency: Double? = nil,
        subjectiveReadiness: Double? = nil,
        sorenessGlobal: Double? = nil,
        sorenessByMuscle: [MuscleId: Double] = [:],
        stress: Double? = nil,
        previousSessionRPE: Double? = nil,
        bodyweightTrend: Double? = nil,
        energyPhase: EnergyPhase = .unknown,
        weightLossRatePercentPerWeek: Double? = nil,
        proteinAdherence: ProteinAdherence = .unknown,
        painScore: Double? = nil,
        performanceTrend: PerformanceTrend = .insufficientData,
        trainingStrain: Double? = nil,
        trainingMonotony: Double? = nil
    ) {
        self.date = date
        self.hrvSDNN = hrvSDNN
        self.hrvBaseline28d = hrvBaseline28d
        self.hrvZScore = hrvZScore ?? RecoveryContext.calculateHRVZScore(current: hrvSDNN, baseline: hrvBaseline28d)
        self.restingHeartRate = restingHeartRate
        self.restingHeartRateBaseline28d = restingHeartRateBaseline28d
        self.restingHeartRateDelta = restingHeartRateDelta ?? RecoveryContext.calculateRHRDelta(current: restingHeartRate, baseline: restingHeartRateBaseline28d)
        self.sleepDuration = sleepDuration
        self.sleepEfficiency = sleepEfficiency
        self.subjectiveReadiness = subjectiveReadiness?.hsClamped(to: 0...10)
        self.sorenessGlobal = sorenessGlobal?.hsClamped(to: 0...10)
        self.sorenessByMuscle = sorenessByMuscle.mapValues { $0.hsClamped(to: 0...10) }
        self.stress = stress?.hsClamped(to: 0...10)
        self.previousSessionRPE = previousSessionRPE?.hsClamped(to: 0...10)
        self.bodyweightTrend = bodyweightTrend
        self.energyPhase = energyPhase
        self.weightLossRatePercentPerWeek = weightLossRatePercentPerWeek
        self.proteinAdherence = proteinAdherence
        self.painScore = painScore?.hsClamped(to: 0...10)
        self.performanceTrend = performanceTrend
        self.trainingStrain = trainingStrain
        self.trainingMonotony = trainingMonotony
    }

    private static func calculateHRVZScore(current: Double?, baseline: Double?) -> Double? {
        guard let current, let baseline, baseline > 0 else { return nil }
        return (current - baseline) / max(1, baseline * 0.12)
    }

    private static func calculateRHRDelta(current: Double?, baseline: Double?) -> Double? {
        guard let current, let baseline else { return nil }
        return current - baseline
    }
}

public struct ReadinessDecision: Codable, Equatable, Sendable {
    public var score: Double
    public var classification: ReadinessClassification
    public var volumeModifier: Double
    public var intensityModifier: Double
    public var restTimeModifier: Double
    public var failureExposureModifier: Double
    public var explanation: String
    public var blockingSignals: [String]
    public var confidence: Double
    public var adjustedMaximumRecoverableSetMultiplier: Double

    public init(
        score: Double,
        classification: ReadinessClassification,
        volumeModifier: Double,
        intensityModifier: Double,
        restTimeModifier: Double,
        failureExposureModifier: Double,
        explanation: String,
        blockingSignals: [String],
        confidence: Double,
        adjustedMaximumRecoverableSetMultiplier: Double = 1
    ) {
        self.score = score.hsClampedScore()
        self.classification = classification
        self.volumeModifier = volumeModifier
        self.intensityModifier = intensityModifier
        self.restTimeModifier = restTimeModifier
        self.failureExposureModifier = failureExposureModifier
        self.explanation = explanation
        self.blockingSignals = blockingSignals
        self.confidence = confidence.hsClamped01()
        self.adjustedMaximumRecoverableSetMultiplier = adjustedMaximumRecoverableSetMultiplier
    }
}
