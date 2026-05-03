import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public struct PersonalizedMuscleModelState: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var muscleId: MuscleId
    public var estimatedMEV: Double
    public var estimatedMAVMin: Double
    public var estimatedMAVMax: Double
    public var estimatedMRV: Double
    public var bestFrequency: Int
    public var preferredRepRanges: [RepRangePreference]
    public var lengthenedStimulusResponsiveness: Double
    public var shortenedStimulusNeed: Double
    public var failureTolerance: Double
    public var localFatigueSensitivity: Double
    public var sorenessSensitivity: Double
    public var recoveryTimeEstimateHours: Double
    public var productiveVolumePosteriorMean: Double
    public var productiveVolumePosteriorVariance: Double
    public var confidence: Double
    public var dataPoints: Int
    public var lastUpdated: Date
    public var modelVersion: String

    public init(userId: EntityID, muscleId: MuscleId, estimatedMEV: Double = 8, estimatedMAVMin: Double = 10, estimatedMAVMax: Double = 16, estimatedMRV: Double = 18, bestFrequency: Int = 2, preferredRepRanges: [RepRangePreference] = [RepRangePreference(minReps: 8, maxReps: 15, confidence: 0.35)], lengthenedStimulusResponsiveness: Double = 0.5, shortenedStimulusNeed: Double = 0.3, failureTolerance: Double = 0.45, localFatigueSensitivity: Double = 0.5, sorenessSensitivity: Double = 0.5, recoveryTimeEstimateHours: Double = 72, productiveVolumePosteriorMean: Double = 12, productiveVolumePosteriorVariance: Double = 8, confidence: Double = 0.2, dataPoints: Int = 0, lastUpdated: Date = Date(), modelVersion: String = "personalization-state-v1") {
        self.userId = userId
        self.muscleId = muscleId
        self.estimatedMEV = max(0, estimatedMEV)
        self.estimatedMAVMin = max(estimatedMEV, estimatedMAVMin)
        self.estimatedMAVMax = max(estimatedMAVMin, estimatedMAVMax)
        self.estimatedMRV = max(estimatedMAVMax, estimatedMRV)
        self.bestFrequency = max(1, bestFrequency)
        self.preferredRepRanges = preferredRepRanges
        self.lengthenedStimulusResponsiveness = lengthenedStimulusResponsiveness.plClamped01()
        self.shortenedStimulusNeed = shortenedStimulusNeed.plClamped01()
        self.failureTolerance = failureTolerance.plClamped01()
        self.localFatigueSensitivity = localFatigueSensitivity.plClamped01()
        self.sorenessSensitivity = sorenessSensitivity.plClamped01()
        self.recoveryTimeEstimateHours = max(0, recoveryTimeEstimateHours)
        self.productiveVolumePosteriorMean = max(0, productiveVolumePosteriorMean)
        self.productiveVolumePosteriorVariance = max(0.001, productiveVolumePosteriorVariance)
        self.confidence = confidence.plClamped01()
        self.dataPoints = max(0, dataPoints)
        self.lastUpdated = lastUpdated
        self.modelVersion = modelVersion
    }
}

public struct PersonalizedExerciseModelState: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var personalizedStimulusScore: Double
    public var personalizedFatigueCost: Double
    public var personalizedJointStressRisk: Double
    public var personalizedProgressionRate: Double
    public var personalizedAdherenceScore: Double
    public var bestRepRange: RepRangePreference
    public var bestRIRRange: ClosedDoubleRange
    public var keepRotateRemove: KeepRotateOrRemove
    public var posteriorRewardMean: Double
    public var posteriorRewardVariance: Double
    public var confidence: Double
    public var dataPoints: Int
    public var lastUpdated: Date
    public var modelVersion: String

    public init(userId: EntityID, exerciseId: EntityID, muscleId: MuscleId, personalizedStimulusScore: Double = 50, personalizedFatigueCost: Double = 5, personalizedJointStressRisk: Double = 2, personalizedProgressionRate: Double = 0, personalizedAdherenceScore: Double = 0.6, bestRepRange: RepRangePreference = RepRangePreference(minReps: 8, maxReps: 15, confidence: 0.3), bestRIRRange: ClosedDoubleRange = ClosedDoubleRange(min: 1, max: 3), keepRotateRemove: KeepRotateOrRemove = .insufficientData, posteriorRewardMean: Double = 0, posteriorRewardVariance: Double = 1, confidence: Double = 0.1, dataPoints: Int = 0, lastUpdated: Date = Date(), modelVersion: String = "personalization-state-v1") {
        self.userId = userId
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.personalizedStimulusScore = personalizedStimulusScore.plClampedScore()
        self.personalizedFatigueCost = personalizedFatigueCost.plClamped(to: 0...10)
        self.personalizedJointStressRisk = personalizedJointStressRisk.plClamped(to: 0...10)
        self.personalizedProgressionRate = personalizedProgressionRate
        self.personalizedAdherenceScore = personalizedAdherenceScore.plClamped01()
        self.bestRepRange = bestRepRange
        self.bestRIRRange = bestRIRRange
        self.keepRotateRemove = keepRotateRemove
        self.posteriorRewardMean = posteriorRewardMean.plClamped(to: -100...100)
        self.posteriorRewardVariance = max(0.001, posteriorRewardVariance)
        self.confidence = confidence.plClamped01()
        self.dataPoints = max(0, dataPoints)
        self.lastUpdated = lastUpdated
        self.modelVersion = modelVersion
    }
}

public struct ClosedDoubleRange: Codable, Equatable, Sendable {
    public var min: Double
    public var max: Double

    public init(min: Double, max: Double) {
        self.min = min
        self.max = Swift.max(min, max)
    }
}

public struct PersonalizedRecoveryModelState: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var hrvSensitivity: Double
    public var sleepSensitivity: Double
    public var stressSensitivity: Double
    public var sorenessRecoveryCurve: Double
    public var systemicFatigueSensitivity: Double
    public var axialFatigueSensitivity: Double
    public var deloadResponsiveness: Double
    public var lightDayResponsiveness: Double
    public var recoveryWalkResponsiveness: Double
    public var confidence: Double
    public var dataPoints: Int
    public var lastUpdated: Date

    public init(userId: EntityID, hrvSensitivity: Double = 0.3, sleepSensitivity: Double = 0.45, stressSensitivity: Double = 0.35, sorenessRecoveryCurve: Double = 0.5, systemicFatigueSensitivity: Double = 0.5, axialFatigueSensitivity: Double = 0.5, deloadResponsiveness: Double = 0.5, lightDayResponsiveness: Double = 0.5, recoveryWalkResponsiveness: Double = 0.5, confidence: Double = 0.1, dataPoints: Int = 0, lastUpdated: Date = Date()) {
        self.userId = userId
        self.hrvSensitivity = hrvSensitivity.plClamped01()
        self.sleepSensitivity = sleepSensitivity.plClamped01()
        self.stressSensitivity = stressSensitivity.plClamped01()
        self.sorenessRecoveryCurve = sorenessRecoveryCurve.plClamped01()
        self.systemicFatigueSensitivity = systemicFatigueSensitivity.plClamped01()
        self.axialFatigueSensitivity = axialFatigueSensitivity.plClamped01()
        self.deloadResponsiveness = deloadResponsiveness.plClamped01()
        self.lightDayResponsiveness = lightDayResponsiveness.plClamped01()
        self.recoveryWalkResponsiveness = recoveryWalkResponsiveness.plClamped01()
        self.confidence = confidence.plClamped01()
        self.dataPoints = max(0, dataPoints)
        self.lastUpdated = lastUpdated
    }
}

public struct PersonalizedCardioModelState: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var aerobicBaseResponsiveness: Double
    public var cardioInterferenceSensitivity: Double
    public var preferredLowInterferenceModalities: [CardioPrescriptionType]
    public var walkingDoseResponse: Double
    public var cyclingDoseResponse: Double
    public var runningInterferenceRisk: Double
    public var intervalTolerance: Double
    public var lowerBodyCardioFatigueSensitivity: Double
    public var cardioAdherencePattern: Double
    public var confidence: Double
    public var dataPoints: Int
    public var lastUpdated: Date

    public init(userId: EntityID, aerobicBaseResponsiveness: Double = 0.5, cardioInterferenceSensitivity: Double = 0.4, preferredLowInterferenceModalities: [CardioPrescriptionType] = [.walk, .recoveryWalk], walkingDoseResponse: Double = 0.5, cyclingDoseResponse: Double = 0.4, runningInterferenceRisk: Double = 0.6, intervalTolerance: Double = 0.3, lowerBodyCardioFatigueSensitivity: Double = 0.5, cardioAdherencePattern: Double = 0.5, confidence: Double = 0.1, dataPoints: Int = 0, lastUpdated: Date = Date()) {
        self.userId = userId
        self.aerobicBaseResponsiveness = aerobicBaseResponsiveness.plClamped01()
        self.cardioInterferenceSensitivity = cardioInterferenceSensitivity.plClamped01()
        self.preferredLowInterferenceModalities = preferredLowInterferenceModalities.plUniquedPreservingOrder()
        self.walkingDoseResponse = walkingDoseResponse.plClamped01()
        self.cyclingDoseResponse = cyclingDoseResponse.plClamped01()
        self.runningInterferenceRisk = runningInterferenceRisk.plClamped01()
        self.intervalTolerance = intervalTolerance.plClamped01()
        self.lowerBodyCardioFatigueSensitivity = lowerBodyCardioFatigueSensitivity.plClamped01()
        self.cardioAdherencePattern = cardioAdherencePattern.plClamped01()
        self.confidence = confidence.plClamped01()
        self.dataPoints = max(0, dataPoints)
        self.lastUpdated = lastUpdated
    }
}

public enum ModelTrainingMethod: String, Codable, CaseIterable, Sendable {
    case ewma
    case bayesianUpdate
    case contextualBandit
    case coreMLUpdate
    case populationPriorMerge
}

public struct ModelTrainingRun: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var modelType: String
    public var startedAt: Date
    public var endedAt: Date?
    public var trainingDataStart: Date?
    public var trainingDataEnd: Date?
    public var dataPoints: Int
    public var featureSchemaVersion: String
    public var modelVersionBefore: String
    public var modelVersionAfter: String
    public var trainingMethod: ModelTrainingMethod
    public var metrics: [String: Double]
    public var validationResult: String
    public var rollbackAvailable: Bool
    public var notes: String

    public init(id: EntityID = UUID().uuidString, userId: EntityID, modelType: String, startedAt: Date = Date(), endedAt: Date? = nil, trainingDataStart: Date? = nil, trainingDataEnd: Date? = nil, dataPoints: Int, featureSchemaVersion: String, modelVersionBefore: String, modelVersionAfter: String, trainingMethod: ModelTrainingMethod, metrics: [String: Double] = [:], validationResult: String, rollbackAvailable: Bool, notes: String = "") {
        self.id = id
        self.userId = userId
        self.modelType = modelType
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.trainingDataStart = trainingDataStart
        self.trainingDataEnd = trainingDataEnd
        self.dataPoints = max(0, dataPoints)
        self.featureSchemaVersion = featureSchemaVersion
        self.modelVersionBefore = modelVersionBefore
        self.modelVersionAfter = modelVersionAfter
        self.trainingMethod = trainingMethod
        self.metrics = metrics
        self.validationResult = validationResult
        self.rollbackAvailable = rollbackAvailable
        self.notes = notes
    }
}

public struct PersonalizationModelVersion: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var modelType: String
    public var version: String
    public var featureSchemaVersion: String
    public var scienceRuleVersion: String
    public var guardrailVersion: String
    public var createdAt: Date
    public var migratedFrom: String?
    public var migrationNotes: String
    public var active: Bool

    public init(id: EntityID = UUID().uuidString, userId: EntityID, modelType: String, version: String, featureSchemaVersion: String, scienceRuleVersion: String, guardrailVersion: String, createdAt: Date = Date(), migratedFrom: String? = nil, migrationNotes: String = "", active: Bool = true) {
        self.id = id
        self.userId = userId
        self.modelType = modelType
        self.version = version
        self.featureSchemaVersion = featureSchemaVersion
        self.scienceRuleVersion = scienceRuleVersion
        self.guardrailVersion = guardrailVersion
        self.createdAt = createdAt
        self.migratedFrom = migratedFrom
        self.migrationNotes = migrationNotes
        self.active = active
    }
}

public enum PopulationSegment: String, Codable, CaseIterable, Sendable {
    case advancedNaturalBodybuilder
    case intermediateNaturalBodybuilder
    case deficitPhase
    case surplusPhase
    case highCardioNeed
    case lowRecoveryCapacity
}

public enum PriorPrivacyLevel: String, Codable, CaseIterable, Sendable {
    case aggregateOnly
    case anonymousModelUpdate
    case localOnly
}

public struct PopulationPrior: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var segment: PopulationSegment
    public var parameterName: String
    public var priorMean: Double
    public var priorVariance: Double
    public var evidenceGrade: EvidenceGrade
    public var sampleSize: Int
    public var lastUpdated: Date
    public var privacyLevel: PriorPrivacyLevel

    public init(id: EntityID = UUID().uuidString, segment: PopulationSegment, parameterName: String, priorMean: Double, priorVariance: Double, evidenceGrade: EvidenceGrade, sampleSize: Int, lastUpdated: Date = Date(), privacyLevel: PriorPrivacyLevel) {
        self.id = id
        self.segment = segment
        self.parameterName = parameterName
        self.priorMean = priorMean
        self.priorVariance = max(0.001, priorVariance)
        self.evidenceGrade = evidenceGrade
        self.sampleSize = max(0, sampleSize)
        self.lastUpdated = lastUpdated
        self.privacyLevel = privacyLevel
    }
}
