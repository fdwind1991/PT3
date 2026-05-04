import Foundation

public enum GenderIdentity: String, Codable, CaseIterable, Sendable {
    case male
    case female
    case nonBinary
    case selfDescribe
    case preferNotToSay
    case notSet
}

public enum BiologicalSexForTraining: String, Codable, CaseIterable, Sendable {
    case male
    case female
    case other
    case notSet
    case preferNotToSay
}

public enum TrainingNormSex: String, Codable, CaseIterable, Sendable {
    case male
    case female
    case unspecified
}

public enum ProfileDataSource: String, Codable, CaseIterable, Sendable {
    case manual
    case healthKit
    case imported
    case inferredFromUserConfirmation
    case notSet
}

public enum AgeBand: String, Codable, CaseIterable, Sendable {
    case under18
    case eighteenToTwentyFour
    case twentyFiveToThirtyFour
    case thirtyFiveToFortyFour
    case fortyFiveToFiftyFour
    case fiftyFiveToSixtyFour
    case sixtyFivePlus
    case unknown

    public static func fromBirthYear(_ birthYear: Int, calendar: Calendar = .current, now: Date = Date()) -> AgeBand {
        guard let year = calendar.dateComponents([.year], from: now).year else { return .unknown }
        let age = year - birthYear
        switch age {
        case ..<18: return .under18
        case 18...24: return .eighteenToTwentyFour
        case 25...34: return .twentyFiveToThirtyFour
        case 35...44: return .thirtyFiveToFortyFour
        case 45...54: return .fortyFiveToFiftyFour
        case 55...64: return .fiftyFiveToSixtyFour
        case 65...: return .sixtyFivePlus
        default: return .unknown
        }
    }
}

public enum UnitPreference: String, Codable, CaseIterable, Sendable {
    case metric
    case imperial
}

public struct BodyMetricsSnapshot: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var bodyMassKg: Double?
    public var heightCm: Double?
    public var bodyFatPercentage: Double?
    public var leanBodyMassKg: Double?
    public var waistCm: Double?
    public var source: ProfileDataSource
    public var confidence: Double
    public var userConfirmed: Bool
    public var createdAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        bodyMassKg: Double? = nil,
        heightCm: Double? = nil,
        bodyFatPercentage: Double? = nil,
        leanBodyMassKg: Double? = nil,
        waistCm: Double? = nil,
        source: ProfileDataSource,
        confidence: Double,
        userConfirmed: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.bodyMassKg = bodyMassKg.map { max(0, $0) }
        self.heightCm = heightCm.map { max(0, $0) }
        self.bodyFatPercentage = bodyFatPercentage.map { min(max($0, 0), 100) }
        self.leanBodyMassKg = leanBodyMassKg.map { max(0, $0) }
        self.waistCm = waistCm.map { max(0, $0) }
        self.source = source
        self.confidence = min(max(confidence, 0), 1)
        self.userConfirmed = userConfirmed
        self.createdAt = createdAt
    }
}

public struct HealthKitImportedProfile: Codable, Equatable, Sendable {
    public var biologicalSex: BiologicalSexForTraining
    public var dateOfBirthComponents: DateComponents?
    public var birthYear: Int?
    public var heightCm: Double?
    public var latestBodyMassKg: Double?
    public var latestLeanBodyMassKg: Double?
    public var latestBodyFatPercentage: Double?
    public var importedAt: Date
    public var missingFields: [String]
    public var permissionStatus: String
    public var confidence: Double

    public init(
        biologicalSex: BiologicalSexForTraining = .notSet,
        dateOfBirthComponents: DateComponents? = nil,
        birthYear: Int? = nil,
        heightCm: Double? = nil,
        latestBodyMassKg: Double? = nil,
        latestLeanBodyMassKg: Double? = nil,
        latestBodyFatPercentage: Double? = nil,
        importedAt: Date = Date(),
        missingFields: [String] = [],
        permissionStatus: String = "notDetermined",
        confidence: Double = 0.5
    ) {
        self.biologicalSex = biologicalSex
        self.dateOfBirthComponents = dateOfBirthComponents
        self.birthYear = birthYear
        self.heightCm = heightCm.map { max(0, $0) }
        self.latestBodyMassKg = latestBodyMassKg.map { max(0, $0) }
        self.latestLeanBodyMassKg = latestLeanBodyMassKg.map { max(0, $0) }
        self.latestBodyFatPercentage = latestBodyFatPercentage.map { min(max($0, 0), 100) }
        self.importedAt = importedAt
        self.missingFields = missingFields
        self.permissionStatus = permissionStatus
        self.confidence = min(max(confidence, 0), 1)
    }
}

public enum StrengthBaselineSource: String, Codable, CaseIterable, Sendable {
    case manual
    case workoutHistory
    case imported
    case estimated
}

public struct StrengthBaselineEntry: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var exerciseId: EntityID?
    public var movementPattern: MovementPattern
    public var canonicalLiftName: String
    public var loadKg: Double
    public var reps: Int
    public var rir: Double?
    public var estimatedOneRepMaxKg: Double
    public var bodyMassKgAtEntry: Double?
    public var source: StrengthBaselineSource
    public var confidence: Double
    public var createdAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        exerciseId: EntityID? = nil,
        movementPattern: MovementPattern,
        canonicalLiftName: String,
        loadKg: Double,
        reps: Int,
        rir: Double? = nil,
        estimatedOneRepMaxKg: Double? = nil,
        bodyMassKgAtEntry: Double? = nil,
        source: StrengthBaselineSource = .manual,
        confidence: Double = 0.5,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.exerciseId = exerciseId
        self.movementPattern = movementPattern
        self.canonicalLiftName = canonicalLiftName
        self.loadKg = max(0, loadKg)
        self.reps = max(0, reps)
        self.rir = rir.map { min(max($0, 0), 10) }
        self.estimatedOneRepMaxKg = max(0, estimatedOneRepMaxKg ?? StrengthBaselineEntry.estimateE1RM(loadKg: loadKg, reps: reps))
        self.bodyMassKgAtEntry = bodyMassKgAtEntry.map { max(0, $0) }
        self.source = source
        self.confidence = min(max(confidence, 0), 1)
        self.createdAt = createdAt
    }

    public static func estimateE1RM(loadKg: Double, reps: Int) -> Double {
        guard reps > 1 else { return max(0, loadKg) }
        return max(0, loadKg * (1 + Double(reps) / 30))
    }
}

public enum StrengthLevel: String, Codable, CaseIterable, Sendable {
    case unknown
    case novice
    case beginner
    case intermediate
    case advanced
    case elite
}

public enum UpperLowerCategory: String, Codable, CaseIterable, Sendable {
    case upper
    case lower
    case fullBody
    case unknown
}

public struct MovementStrengthProfile: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var movementPattern: MovementPattern
    public var representativeExerciseId: EntityID?
    public var bestEstimatedOneRepMaxKg: Double?
    public var bestLoadKg: Double?
    public var bestReps: Int?
    public var bodyMassRelativeStrength: Double?
    public var strengthLevel: StrengthLevel
    public var sexBodyweightNormalizedScore: Double?
    public var upperLowerCategory: UpperLowerCategory
    public var confidence: Double
    public var lastUpdated: Date

    public init(
        userId: EntityID,
        movementPattern: MovementPattern,
        representativeExerciseId: EntityID? = nil,
        bestEstimatedOneRepMaxKg: Double? = nil,
        bestLoadKg: Double? = nil,
        bestReps: Int? = nil,
        bodyMassRelativeStrength: Double? = nil,
        strengthLevel: StrengthLevel = .unknown,
        sexBodyweightNormalizedScore: Double? = nil,
        upperLowerCategory: UpperLowerCategory = .unknown,
        confidence: Double = 0,
        lastUpdated: Date = Date()
    ) {
        self.userId = userId
        self.movementPattern = movementPattern
        self.representativeExerciseId = representativeExerciseId
        self.bestEstimatedOneRepMaxKg = bestEstimatedOneRepMaxKg.map { max(0, $0) }
        self.bestLoadKg = bestLoadKg.map { max(0, $0) }
        self.bestReps = bestReps.map { max(0, $0) }
        self.bodyMassRelativeStrength = bodyMassRelativeStrength.map { max(0, $0) }
        self.strengthLevel = strengthLevel
        self.sexBodyweightNormalizedScore = sexBodyweightNormalizedScore.map { min(max($0, 0), 100) }
        self.upperLowerCategory = upperLowerCategory
        self.confidence = min(max(confidence, 0), 1)
        self.lastUpdated = lastUpdated
    }
}

public enum UpperLowerStrengthBalanceStatus: String, Codable, CaseIterable, Sendable {
    case unknown
    case balanced
    case upperDominant
    case lowerDominant
    case posteriorChainLagging
    case pressingLagging
    case pullingLagging
}

public struct UpperLowerStrengthBalance: Codable, Equatable, Sendable {
    public var upperStrengthIndex: Double?
    public var lowerStrengthIndex: Double?
    public var posteriorChainIndex: Double?
    public var pressingIndex: Double?
    public var pullingIndex: Double?
    public var squatPatternIndex: Double?
    public var hingePatternIndex: Double?
    public var bodyweightRelativeIndex: Double?
    public var status: UpperLowerStrengthBalanceStatus
    public var confidence: Double
    public var explanation: String

    public init(
        upperStrengthIndex: Double? = nil,
        lowerStrengthIndex: Double? = nil,
        posteriorChainIndex: Double? = nil,
        pressingIndex: Double? = nil,
        pullingIndex: Double? = nil,
        squatPatternIndex: Double? = nil,
        hingePatternIndex: Double? = nil,
        bodyweightRelativeIndex: Double? = nil,
        status: UpperLowerStrengthBalanceStatus = .unknown,
        confidence: Double = 0,
        explanation: String = "Nog onvoldoende profiel- of krachtdata voor een betrouwbare balansanalyse."
    ) {
        self.upperStrengthIndex = upperStrengthIndex
        self.lowerStrengthIndex = lowerStrengthIndex
        self.posteriorChainIndex = posteriorChainIndex
        self.pressingIndex = pressingIndex
        self.pullingIndex = pullingIndex
        self.squatPatternIndex = squatPatternIndex
        self.hingePatternIndex = hingePatternIndex
        self.bodyweightRelativeIndex = bodyweightRelativeIndex
        self.status = status
        self.confidence = min(max(confidence, 0), 1)
        self.explanation = explanation
    }
}

public struct ProfilePriors: Codable, Equatable, Sendable {
    public var defaultVolumeToleranceModifier: Double
    public var defaultRecoverySensitivityModifier: Double
    public var defaultUpperBodyStrengthPrior: Double
    public var defaultLowerBodyStrengthPrior: Double
    public var defaultFailureTolerancePrior: Double

    public init(
        defaultVolumeToleranceModifier: Double = 1,
        defaultRecoverySensitivityModifier: Double = 1,
        defaultUpperBodyStrengthPrior: Double = 0.5,
        defaultLowerBodyStrengthPrior: Double = 0.5,
        defaultFailureTolerancePrior: Double = 0.5
    ) {
        self.defaultVolumeToleranceModifier = min(max(defaultVolumeToleranceModifier, 0.5), 1.5)
        self.defaultRecoverySensitivityModifier = min(max(defaultRecoverySensitivityModifier, 0.5), 1.5)
        self.defaultUpperBodyStrengthPrior = min(max(defaultUpperBodyStrengthPrior, 0), 1)
        self.defaultLowerBodyStrengthPrior = min(max(defaultLowerBodyStrengthPrior, 0), 1)
        self.defaultFailureTolerancePrior = min(max(defaultFailureTolerancePrior, 0), 1)
    }
}

public struct TrainingNormProfile: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var trainingNormSex: TrainingNormSex
    public var ageBand: AgeBand
    public var bodyMassKg: Double?
    public var heightCm: Double?
    public var experience: TrainingExperience
    public var strengthNormalizationConfidence: Double
    public var profilePriors: ProfilePriors
    public var notes: [String]

    public init(
        userId: EntityID,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand = .unknown,
        bodyMassKg: Double? = nil,
        heightCm: Double? = nil,
        experience: TrainingExperience,
        strengthNormalizationConfidence: Double,
        profilePriors: ProfilePriors = ProfilePriors(),
        notes: [String] = []
    ) {
        self.userId = userId
        self.trainingNormSex = trainingNormSex
        self.ageBand = ageBand
        self.bodyMassKg = bodyMassKg.map { max(0, $0) }
        self.heightCm = heightCm.map { max(0, $0) }
        self.experience = experience
        self.strengthNormalizationConfidence = min(max(strengthNormalizationConfidence, 0), 1)
        self.profilePriors = profilePriors
        self.notes = notes
    }
}

public struct ProfileCompleteness: Codable, Equatable, Sendable {
    public var hasName: Bool
    public var hasTrainingNormSex: Bool
    public var hasBodyMass: Bool
    public var hasHeight: Bool
    public var hasExperience: Bool
    public var hasGoal: Bool
    public var hasEquipment: Bool
    public var hasInjuryConstraints: Bool
    public var hasStrengthBaseline: Bool
    public var hasHealthKitConsentState: Bool
    public var score: Double
    public var missingRecommendedFields: [String]

    public init(
        hasName: Bool,
        hasTrainingNormSex: Bool,
        hasBodyMass: Bool,
        hasHeight: Bool,
        hasExperience: Bool,
        hasGoal: Bool,
        hasEquipment: Bool,
        hasInjuryConstraints: Bool,
        hasStrengthBaseline: Bool,
        hasHealthKitConsentState: Bool,
        score: Double,
        missingRecommendedFields: [String]
    ) {
        self.hasName = hasName
        self.hasTrainingNormSex = hasTrainingNormSex
        self.hasBodyMass = hasBodyMass
        self.hasHeight = hasHeight
        self.hasExperience = hasExperience
        self.hasGoal = hasGoal
        self.hasEquipment = hasEquipment
        self.hasInjuryConstraints = hasInjuryConstraints
        self.hasStrengthBaseline = hasStrengthBaseline
        self.hasHealthKitConsentState = hasHealthKitConsentState
        self.score = min(max(score, 0), 100)
        self.missingRecommendedFields = missingRecommendedFields
    }
}

public enum CycleTrainingDataSource: String, Codable, CaseIterable, Sendable {
    case manual
    case healthKit
    case notSet
}

public enum CyclePhase: String, Codable, CaseIterable, Sendable {
    case unknown
    case menstrual
    case follicular
    case ovulatory
    case luteal
}

public struct CycleTrainingContext: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var dataSource: CycleTrainingDataSource
    public var currentPhase: CyclePhase
    public var symptomsSeverity: Double?
    public var confidence: Double
    public var userWantsCycleAwareSuggestions: Bool

    public init(
        enabled: Bool = false,
        dataSource: CycleTrainingDataSource = .notSet,
        currentPhase: CyclePhase = .unknown,
        symptomsSeverity: Double? = nil,
        confidence: Double = 0,
        userWantsCycleAwareSuggestions: Bool = false
    ) {
        self.enabled = enabled
        self.dataSource = dataSource
        self.currentPhase = currentPhase
        self.symptomsSeverity = symptomsSeverity.map { min(max($0, 0), 10) }
        self.confidence = min(max(confidence, 0), 1)
        self.userWantsCycleAwareSuggestions = userWantsCycleAwareSuggestions
    }
}
