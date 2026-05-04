import Foundation

public struct ProfileConfiguration: Codable, Equatable, Sendable {
    public var completenessWeights: ProfileCompletenessWeights
    public var strength: StrengthNormalizationConfiguration
    public var balance: StrengthBalanceConfiguration
    public var priors: ProfilePriorConfiguration

    public init(
        completenessWeights: ProfileCompletenessWeights = .standard,
        strength: StrengthNormalizationConfiguration = .standard,
        balance: StrengthBalanceConfiguration = .standard,
        priors: ProfilePriorConfiguration = .standard
    ) {
        self.completenessWeights = completenessWeights
        self.strength = strength
        self.balance = balance
        self.priors = priors
    }

    public static let standard = ProfileConfiguration()
}

public struct ProfileCompletenessWeights: Codable, Equatable, Sendable {
    public var name: Double
    public var trainingNormSex: Double
    public var bodyMass: Double
    public var height: Double
    public var experience: Double
    public var goal: Double
    public var equipment: Double
    public var injuryConstraints: Double
    public var strengthBaseline: Double
    public var healthKitConsentState: Double

    public init(
        name: Double = 8,
        trainingNormSex: Double = 8,
        bodyMass: Double = 16,
        height: Double = 8,
        experience: Double = 12,
        goal: Double = 10,
        equipment: Double = 10,
        injuryConstraints: Double = 8,
        strengthBaseline: Double = 14,
        healthKitConsentState: Double = 6
    ) {
        self.name = name
        self.trainingNormSex = trainingNormSex
        self.bodyMass = bodyMass
        self.height = height
        self.experience = experience
        self.goal = goal
        self.equipment = equipment
        self.injuryConstraints = injuryConstraints
        self.strengthBaseline = strengthBaseline
        self.healthKitConsentState = healthKitConsentState
    }

    public static let standard = ProfileCompletenessWeights()
}

public struct StrengthNormalizationConfiguration: Codable, Equatable, Sendable {
    public var heuristicProviderBaseConfidence: Double
    public var manualBaselineConfidence: Double
    public var workoutHistoryConfidence: Double
    public var importedBaselineConfidence: Double
    public var estimatedBaselineConfidence: Double
    public var minimumBodyMassKg: Double
    public var femaleNormMultiplier: Double
    public var unspecifiedNormMultiplier: Double
    public var strengthBandsByPattern: [MovementPattern: StrengthRatioBands]

    public init(
        heuristicProviderBaseConfidence: Double = 0.46,
        manualBaselineConfidence: Double = 0.54,
        workoutHistoryConfidence: Double = 0.78,
        importedBaselineConfidence: Double = 0.62,
        estimatedBaselineConfidence: Double = 0.42,
        minimumBodyMassKg: Double = 30,
        femaleNormMultiplier: Double = 0.72,
        unspecifiedNormMultiplier: Double = 0.86,
        strengthBandsByPattern: [MovementPattern: StrengthRatioBands] = StrengthRatioBands.defaultBands
    ) {
        self.heuristicProviderBaseConfidence = heuristicProviderBaseConfidence.pt3Clamped01()
        self.manualBaselineConfidence = manualBaselineConfidence.pt3Clamped01()
        self.workoutHistoryConfidence = workoutHistoryConfidence.pt3Clamped01()
        self.importedBaselineConfidence = importedBaselineConfidence.pt3Clamped01()
        self.estimatedBaselineConfidence = estimatedBaselineConfidence.pt3Clamped01()
        self.minimumBodyMassKg = minimumBodyMassKg
        self.femaleNormMultiplier = femaleNormMultiplier
        self.unspecifiedNormMultiplier = unspecifiedNormMultiplier
        self.strengthBandsByPattern = strengthBandsByPattern
    }

    public static let standard = StrengthNormalizationConfiguration()
}

public struct StrengthRatioBands: Codable, Equatable, Sendable {
    public var novice: Double
    public var beginner: Double
    public var intermediate: Double
    public var advanced: Double
    public var elite: Double

    public init(novice: Double, beginner: Double, intermediate: Double, advanced: Double, elite: Double) {
        self.novice = novice
        self.beginner = beginner
        self.intermediate = intermediate
        self.advanced = advanced
        self.elite = elite
    }

    public func adjusted(for trainingNormSex: TrainingNormSex, configuration: StrengthNormalizationConfiguration) -> StrengthRatioBands {
        let multiplier: Double
        switch trainingNormSex {
        case .male:
            multiplier = 1
        case .female:
            multiplier = configuration.femaleNormMultiplier
        case .unspecified:
            multiplier = configuration.unspecifiedNormMultiplier
        }
        return StrengthRatioBands(
            novice: novice * multiplier,
            beginner: beginner * multiplier,
            intermediate: intermediate * multiplier,
            advanced: advanced * multiplier,
            elite: elite * multiplier
        )
    }

    public static let defaultBands: [MovementPattern: StrengthRatioBands] = [
        .horizontalPush: StrengthRatioBands(novice: 0.45, beginner: 0.75, intermediate: 1.05, advanced: 1.45, elite: 1.85),
        .verticalPush: StrengthRatioBands(novice: 0.28, beginner: 0.45, intermediate: 0.65, advanced: 0.90, elite: 1.15),
        .verticalPull: StrengthRatioBands(novice: 0.45, beginner: 0.75, intermediate: 1.00, advanced: 1.25, elite: 1.55),
        .horizontalPull: StrengthRatioBands(novice: 0.45, beginner: 0.75, intermediate: 1.05, advanced: 1.35, elite: 1.65),
        .squat: StrengthRatioBands(novice: 0.70, beginner: 1.05, intermediate: 1.45, advanced: 1.90, elite: 2.35),
        .hinge: StrengthRatioBands(novice: 0.80, beginner: 1.20, intermediate: 1.70, advanced: 2.20, elite: 2.70),
        .hipThrust: StrengthRatioBands(novice: 0.70, beginner: 1.10, intermediate: 1.60, advanced: 2.20, elite: 2.80),
        .kneeFlexion: StrengthRatioBands(novice: 0.25, beginner: 0.40, intermediate: 0.60, advanced: 0.80, elite: 1.05),
        .kneeExtension: StrengthRatioBands(novice: 0.35, beginner: 0.55, intermediate: 0.80, advanced: 1.10, elite: 1.40)
    ]
}

public struct StrengthBalanceConfiguration: Codable, Equatable, Sendable {
    public var minimumUpperPatterns: Int
    public var minimumLowerPatterns: Int
    public var dominantThresholdRatio: Double
    public var laggingThresholdRatio: Double
    public var missingPullConfidencePenalty: Double
    public var missingHingeConfidencePenalty: Double

    public init(
        minimumUpperPatterns: Int = 2,
        minimumLowerPatterns: Int = 2,
        dominantThresholdRatio: Double = 0.18,
        laggingThresholdRatio: Double = 0.18,
        missingPullConfidencePenalty: Double = 0.18,
        missingHingeConfidencePenalty: Double = 0.14
    ) {
        self.minimumUpperPatterns = minimumUpperPatterns
        self.minimumLowerPatterns = minimumLowerPatterns
        self.dominantThresholdRatio = dominantThresholdRatio
        self.laggingThresholdRatio = laggingThresholdRatio
        self.missingPullConfidencePenalty = missingPullConfidencePenalty
        self.missingHingeConfidencePenalty = missingHingeConfidencePenalty
    }

    public static let standard = StrengthBalanceConfiguration()
}

public struct ProfilePriorConfiguration: Codable, Equatable, Sendable {
    public var incompleteProfileConfidence: Double
    public var bodyMassKnownConfidenceBonus: Double
    public var trainingNormKnownConfidenceBonus: Double
    public var personalizedDataConfidenceBonus: Double

    public init(
        incompleteProfileConfidence: Double = 0.28,
        bodyMassKnownConfidenceBonus: Double = 0.22,
        trainingNormKnownConfidenceBonus: Double = 0.12,
        personalizedDataConfidenceBonus: Double = 0.24
    ) {
        self.incompleteProfileConfidence = incompleteProfileConfidence.pt3Clamped01()
        self.bodyMassKnownConfidenceBonus = bodyMassKnownConfidenceBonus.pt3Clamped01()
        self.trainingNormKnownConfidenceBonus = trainingNormKnownConfidenceBonus.pt3Clamped01()
        self.personalizedDataConfidenceBonus = personalizedDataConfidenceBonus.pt3Clamped01()
    }

    public static let standard = ProfilePriorConfiguration()
}

public extension Double {
    func pt3Clamped01() -> Double {
        min(max(self, 0), 1)
    }

    func pt3Clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
