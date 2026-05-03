import Foundation

public struct PersonalizedLearningConfiguration: Codable, Equatable, Sendable {
    public var ewma: EWMAConfig
    public var thresholds: LearningThresholds
    public var bandit: BanditConfig
    public var guardrails: LearningGuardrailConfig
    public var versions: PersonalizationVersionConfig

    public init(
        ewma: EWMAConfig = EWMAConfig(),
        thresholds: LearningThresholds = LearningThresholds(),
        bandit: BanditConfig = BanditConfig(),
        guardrails: LearningGuardrailConfig = LearningGuardrailConfig(),
        versions: PersonalizationVersionConfig = PersonalizationVersionConfig()
    ) {
        self.ewma = ewma
        self.thresholds = thresholds
        self.bandit = bandit
        self.guardrails = guardrails
        self.versions = versions
    }

    public static let standard = PersonalizedLearningConfiguration()
}

public struct EWMAConfig: Codable, Equatable, Sendable {
    public var shortTermAlpha: Double
    public var mediumTermAlpha: Double
    public var longTermAlpha: Double
    public var minimumSamples: Int

    public init(shortTermAlpha: Double = 0.45, mediumTermAlpha: Double = 0.25, longTermAlpha: Double = 0.12, minimumSamples: Int = 3) {
        self.shortTermAlpha = shortTermAlpha.plClamped01()
        self.mediumTermAlpha = mediumTermAlpha.plClamped01()
        self.longTermAlpha = longTermAlpha.plClamped01()
        self.minimumSamples = max(1, minimumSamples)
    }
}

public struct LearningThresholds: Codable, Equatable, Sendable {
    public var minimumExerciseExposures: Int
    public var moderateExerciseExposures: Int
    public var highExerciseExposures: Int
    public var minimumMuscleWeeks: Int
    public var adaptiveMuscleWeeks: Int
    public var strongMuscleWeeks: Int
    public var hrvBaselineMinimumDays: Int
    public var hrvBaselinePreferredDays: Int
    public var sleepTrendMinimumDays: Int
    public var recoveryEventMinimum: Int
    public var cardioMinimumWeeks: Int
    public var cardioSequenceMinimum: Int
    public var lowConfidence: Double
    public var moderateConfidence: Double
    public var goodConfidence: Double
    public var highConfidence: Double

    public init(
        minimumExerciseExposures: Int = 4,
        moderateExerciseExposures: Int = 8,
        highExerciseExposures: Int = 16,
        minimumMuscleWeeks: Int = 4,
        adaptiveMuscleWeeks: Int = 8,
        strongMuscleWeeks: Int = 12,
        hrvBaselineMinimumDays: Int = 14,
        hrvBaselinePreferredDays: Int = 28,
        sleepTrendMinimumDays: Int = 7,
        recoveryEventMinimum: Int = 2,
        cardioMinimumWeeks: Int = 2,
        cardioSequenceMinimum: Int = 3,
        lowConfidence: Double = 0.3,
        moderateConfidence: Double = 0.6,
        goodConfidence: Double = 0.8,
        highConfidence: Double = 0.9
    ) {
        self.minimumExerciseExposures = minimumExerciseExposures
        self.moderateExerciseExposures = moderateExerciseExposures
        self.highExerciseExposures = highExerciseExposures
        self.minimumMuscleWeeks = minimumMuscleWeeks
        self.adaptiveMuscleWeeks = adaptiveMuscleWeeks
        self.strongMuscleWeeks = strongMuscleWeeks
        self.hrvBaselineMinimumDays = hrvBaselineMinimumDays
        self.hrvBaselinePreferredDays = hrvBaselinePreferredDays
        self.sleepTrendMinimumDays = sleepTrendMinimumDays
        self.recoveryEventMinimum = recoveryEventMinimum
        self.cardioMinimumWeeks = cardioMinimumWeeks
        self.cardioSequenceMinimum = cardioSequenceMinimum
        self.lowConfidence = lowConfidence
        self.moderateConfidence = moderateConfidence
        self.goodConfidence = goodConfidence
        self.highConfidence = highConfidence
    }
}

public struct BanditConfig: Codable, Equatable, Sendable {
    public var maximumExplorationRate: Double
    public var minimumSelectionsForPreference: Int
    public var ucbExplorationScale: Double

    public init(maximumExplorationRate: Double = 0.12, minimumSelectionsForPreference: Int = 6, ucbExplorationScale: Double = 0.35) {
        self.maximumExplorationRate = maximumExplorationRate.plClamped01()
        self.minimumSelectionsForPreference = max(1, minimumSelectionsForPreference)
        self.ucbExplorationScale = ucbExplorationScale
    }
}

public struct LearningGuardrailConfig: Codable, Equatable, Sendable {
    public var highPainScore: Double
    public var highLocalRecoveryDebt: Double
    public var highSystemicFatigue: Double
    public var highLowerBodyFatigue: Double
    public var lowConfidenceBlock: Double
    public var aggressiveWeightLossPercent: Double
    public var highInterferenceRisk: Double

    public init(
        highPainScore: Double = 5,
        highLocalRecoveryDebt: Double = 70,
        highSystemicFatigue: Double = 72,
        highLowerBodyFatigue: Double = 65,
        lowConfidenceBlock: Double = 0.35,
        aggressiveWeightLossPercent: Double = 0.75,
        highInterferenceRisk: Double = 70
    ) {
        self.highPainScore = highPainScore
        self.highLocalRecoveryDebt = highLocalRecoveryDebt
        self.highSystemicFatigue = highSystemicFatigue
        self.highLowerBodyFatigue = highLowerBodyFatigue
        self.lowConfidenceBlock = lowConfidenceBlock
        self.aggressiveWeightLossPercent = aggressiveWeightLossPercent
        self.highInterferenceRisk = highInterferenceRisk
    }
}

public struct PersonalizationVersionConfig: Codable, Equatable, Sendable {
    public var featureSchemaVersion: String
    public var modelStateVersion: String
    public var trainingMethodVersion: String
    public var guardrailVersion: String
    public var scienceRuleVersion: String

    public init(
        featureSchemaVersion: String = "learning-features-v1",
        modelStateVersion: String = "personalization-state-v1",
        trainingMethodVersion: String = "interpretable-learning-v1",
        guardrailVersion: String = "safe-policy-v1",
        scienceRuleVersion: String = "science-rules-v1"
    ) {
        self.featureSchemaVersion = featureSchemaVersion
        self.modelStateVersion = modelStateVersion
        self.trainingMethodVersion = trainingMethodVersion
        self.guardrailVersion = guardrailVersion
        self.scienceRuleVersion = scienceRuleVersion
    }
}

