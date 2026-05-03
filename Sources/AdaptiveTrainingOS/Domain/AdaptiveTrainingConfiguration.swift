import Foundation

public struct AdaptiveTrainingConfiguration: Codable, Equatable, Sendable {
    public var decision: DecisionThresholds
    public var scoring: OpportunityScoringWeights
    public var cardio: CardioThresholds
    public var interference: InterferenceThresholds
    public var response: ResponseModelThresholds
    public var split: AdaptiveSplitThresholds
    public var workCapacity: WorkCapacityThresholds

    public init(
        decision: DecisionThresholds = DecisionThresholds(),
        scoring: OpportunityScoringWeights = OpportunityScoringWeights(),
        cardio: CardioThresholds = CardioThresholds(),
        interference: InterferenceThresholds = InterferenceThresholds(),
        response: ResponseModelThresholds = ResponseModelThresholds(),
        split: AdaptiveSplitThresholds = AdaptiveSplitThresholds(),
        workCapacity: WorkCapacityThresholds = WorkCapacityThresholds()
    ) {
        self.decision = decision
        self.scoring = scoring
        self.cardio = cardio
        self.interference = interference
        self.response = response
        self.split = split
        self.workCapacity = workCapacity
    }

    public static let standard = AdaptiveTrainingConfiguration()
}

public struct DecisionThresholds: Codable, Equatable, Sendable {
    public var recoveryDebtBlock: Double
    public var recoveryDebtCaution: Double
    public var sorenessBlock: Double
    public var painBlock: Double
    public var highSystemicFatigue: Double
    public var excessiveSystemicFatigue: Double
    public var highNeuromuscularScore: Double
    public var excessiveNeuromuscularScore: Double
    public var forcedRecoveryConsecutiveHighLoadDays: Int
    public var underdosedNeedBonus: Double
    public var lowConfidenceCutoff: Double
    public var highConfidenceCutoff: Double

    public init(
        recoveryDebtBlock: Double = 72,
        recoveryDebtCaution: Double = 55,
        sorenessBlock: Double = 7,
        painBlock: Double = 5,
        highSystemicFatigue: Double = 68,
        excessiveSystemicFatigue: Double = 82,
        highNeuromuscularScore: Double = 70,
        excessiveNeuromuscularScore: Double = 84,
        forcedRecoveryConsecutiveHighLoadDays: Int = 6,
        underdosedNeedBonus: Double = 18,
        lowConfidenceCutoff: Double = 0.45,
        highConfidenceCutoff: Double = 0.72
    ) {
        self.recoveryDebtBlock = recoveryDebtBlock
        self.recoveryDebtCaution = recoveryDebtCaution
        self.sorenessBlock = sorenessBlock
        self.painBlock = painBlock
        self.highSystemicFatigue = highSystemicFatigue
        self.excessiveSystemicFatigue = excessiveSystemicFatigue
        self.highNeuromuscularScore = highNeuromuscularScore
        self.excessiveNeuromuscularScore = excessiveNeuromuscularScore
        self.forcedRecoveryConsecutiveHighLoadDays = forcedRecoveryConsecutiveHighLoadDays
        self.underdosedNeedBonus = underdosedNeedBonus
        self.lowConfidenceCutoff = lowConfidenceCutoff
        self.highConfidenceCutoff = highConfidenceCutoff
    }
}

public struct OpportunityScoringWeights: Codable, Equatable, Sendable {
    public var hypertrophyNeed: Double
    public var recoveryFit: Double
    public var readinessFit: Double
    public var weakPointPriority: Double
    public var adherenceFit: Double
    public var cardioNeed: Double
    public var fatigueCostPenalty: Double
    public var interferencePenalty: Double
    public var jointPainPenalty: Double
    public var excessiveVolumePenalty: Double

    public init(
        hypertrophyNeed: Double = 0.28,
        recoveryFit: Double = 0.20,
        readinessFit: Double = 0.18,
        weakPointPriority: Double = 0.12,
        adherenceFit: Double = 0.08,
        cardioNeed: Double = 0.08,
        fatigueCostPenalty: Double = 0.16,
        interferencePenalty: Double = 0.12,
        jointPainPenalty: Double = 0.16,
        excessiveVolumePenalty: Double = 0.14
    ) {
        self.hypertrophyNeed = hypertrophyNeed
        self.recoveryFit = recoveryFit
        self.readinessFit = readinessFit
        self.weakPointPriority = weakPointPriority
        self.adherenceFit = adherenceFit
        self.cardioNeed = cardioNeed
        self.fatigueCostPenalty = fatigueCostPenalty
        self.interferencePenalty = interferencePenalty
        self.jointPainPenalty = jointPainPenalty
        self.excessiveVolumePenalty = excessiveVolumePenalty
    }
}

public struct CardioThresholds: Codable, Equatable, Sendable {
    public var minimumZone12MinutesPerWeek: Double
    public var goodZone12MinutesPerWeek: Double
    public var excellentZone12MinutesPerWeek: Double
    public var minimumAverageDailySteps: Int
    public var highRestingHeartRateTrendBPM: Double
    public var goodRestingHeartRateTrendBPM: Double
    public var recoveryWalkDurationRange: ClosedDurationRange
    public var aerobicBaseDurationRange: ClosedDurationRange
    public var addonDurationRange: ClosedDurationRange
    public var lowZoneConfidenceCutoff: Double

    public init(
        minimumZone12MinutesPerWeek: Double = 90,
        goodZone12MinutesPerWeek: Double = 150,
        excellentZone12MinutesPerWeek: Double = 210,
        minimumAverageDailySteps: Int = 6000,
        highRestingHeartRateTrendBPM: Double = 4,
        goodRestingHeartRateTrendBPM: Double = 1,
        recoveryWalkDurationRange: ClosedDurationRange = ClosedDurationRange(min: 20, max: 45),
        aerobicBaseDurationRange: ClosedDurationRange = ClosedDurationRange(min: 30, max: 60),
        addonDurationRange: ClosedDurationRange = ClosedDurationRange(min: 10, max: 25),
        lowZoneConfidenceCutoff: Double = 0.55
    ) {
        self.minimumZone12MinutesPerWeek = minimumZone12MinutesPerWeek
        self.goodZone12MinutesPerWeek = goodZone12MinutesPerWeek
        self.excellentZone12MinutesPerWeek = excellentZone12MinutesPerWeek
        self.minimumAverageDailySteps = minimumAverageDailySteps
        self.highRestingHeartRateTrendBPM = highRestingHeartRateTrendBPM
        self.goodRestingHeartRateTrendBPM = goodRestingHeartRateTrendBPM
        self.recoveryWalkDurationRange = recoveryWalkDurationRange
        self.aerobicBaseDurationRange = aerobicBaseDurationRange
        self.addonDurationRange = addonDurationRange
        self.lowZoneConfidenceCutoff = lowZoneConfidenceCutoff
    }
}

public struct ClosedDurationRange: Codable, Equatable, Sendable {
    public var min: Int
    public var max: Int

    public init(min: Int, max: Int) {
        self.min = min
        self.max = max
    }
}

public struct InterferenceThresholds: Codable, Equatable, Sendable {
    public var closeToLegTrainingHours: Double
    public var veryCloseToLegTrainingHours: Double
    public var highRiskScore: Double
    public var acceptableRiskScore: Double
    public var longDurationMinutes: Int
    public var highCardioLoadRatio: Double
    public var lowerBodySorenessHigh: Double

    public init(
        closeToLegTrainingHours: Double = 24,
        veryCloseToLegTrainingHours: Double = 8,
        highRiskScore: Double = 70,
        acceptableRiskScore: Double = 45,
        longDurationMinutes: Int = 45,
        highCardioLoadRatio: Double = 1.35,
        lowerBodySorenessHigh: Double = 6
    ) {
        self.closeToLegTrainingHours = closeToLegTrainingHours
        self.veryCloseToLegTrainingHours = veryCloseToLegTrainingHours
        self.highRiskScore = highRiskScore
        self.acceptableRiskScore = acceptableRiskScore
        self.longDurationMinutes = longDurationMinutes
        self.highCardioLoadRatio = highCardioLoadRatio
        self.lowerBodySorenessHigh = lowerBodySorenessHigh
    }
}

public struct ResponseModelThresholds: Codable, Equatable, Sendable {
    public var minimumExerciseExposures: Int
    public var minimumMuscleVolumeWeeks: Int
    public var minimumFrequencyWeeks: Int
    public var minimumCardioWeeks: Int
    public var plateauRiskThreshold: Double
    public var inconsistentRIRPenalty: Double

    public init(
        minimumExerciseExposures: Int = 4,
        minimumMuscleVolumeWeeks: Int = 4,
        minimumFrequencyWeeks: Int = 6,
        minimumCardioWeeks: Int = 2,
        plateauRiskThreshold: Double = 0.65,
        inconsistentRIRPenalty: Double = 0.25
    ) {
        self.minimumExerciseExposures = minimumExerciseExposures
        self.minimumMuscleVolumeWeeks = minimumMuscleVolumeWeeks
        self.minimumFrequencyWeeks = minimumFrequencyWeeks
        self.minimumCardioWeeks = minimumCardioWeeks
        self.plateauRiskThreshold = plateauRiskThreshold
        self.inconsistentRIRPenalty = inconsistentRIRPenalty
    }
}

public struct AdaptiveSplitThresholds: Codable, Equatable, Sendable {
    public var minimumBootstrapWeeks: Int
    public var idealBootstrapWeeks: Int
    public var fullAdaptiveMinimumWeeks: Int
    public var laggingFrequencyIncrease: Int
    public var maxLaggingFrequency: Int

    public init(
        minimumBootstrapWeeks: Int = 4,
        idealBootstrapWeeks: Int = 6,
        fullAdaptiveMinimumWeeks: Int = 8,
        laggingFrequencyIncrease: Int = 1,
        maxLaggingFrequency: Int = 3
    ) {
        self.minimumBootstrapWeeks = minimumBootstrapWeeks
        self.idealBootstrapWeeks = idealBootstrapWeeks
        self.fullAdaptiveMinimumWeeks = fullAdaptiveMinimumWeeks
        self.laggingFrequencyIncrease = laggingFrequencyIncrease
        self.maxLaggingFrequency = maxLaggingFrequency
    }
}

public struct WorkCapacityThresholds: Codable, Equatable, Sendable {
    public var excessivePerformanceDrop: Double
    public var goodRestEfficiency: Double
    public var poorPostSessionRecovery: Double
    public var highConfidenceDataPoints: Int

    public init(
        excessivePerformanceDrop: Double = 0.12,
        goodRestEfficiency: Double = 0.75,
        poorPostSessionRecovery: Double = 45,
        highConfidenceDataPoints: Int = 8
    ) {
        self.excessivePerformanceDrop = excessivePerformanceDrop
        self.goodRestEfficiency = goodRestEfficiency
        self.poorPostSessionRecovery = poorPostSessionRecovery
        self.highConfidenceDataPoints = highConfidenceDataPoints
    }
}

