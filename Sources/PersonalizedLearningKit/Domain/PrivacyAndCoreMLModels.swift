import Foundation

public struct PersonalizationPrivacySettings: Codable, Equatable, Sendable {
    public var localLearningEnabled: Bool
    public var cloudSyncPersonalizationEnabled: Bool
    public var shareAnonymousTrainingPatternsEnabled: Bool
    public var shareHealthDerivedSignalsEnabled: Bool
    public var allowOnDeviceCoreMLUpdates: Bool
    public var allowLLMExplanationPersonalization: Bool
    public var lastConsentUpdatedAt: Date

    public init(
        localLearningEnabled: Bool = true,
        cloudSyncPersonalizationEnabled: Bool = false,
        shareAnonymousTrainingPatternsEnabled: Bool = false,
        shareHealthDerivedSignalsEnabled: Bool = false,
        allowOnDeviceCoreMLUpdates: Bool = false,
        allowLLMExplanationPersonalization: Bool = false,
        lastConsentUpdatedAt: Date = Date()
    ) {
        self.localLearningEnabled = localLearningEnabled
        self.cloudSyncPersonalizationEnabled = cloudSyncPersonalizationEnabled
        self.shareAnonymousTrainingPatternsEnabled = shareAnonymousTrainingPatternsEnabled
        self.shareHealthDerivedSignalsEnabled = shareHealthDerivedSignalsEnabled
        self.allowOnDeviceCoreMLUpdates = allowOnDeviceCoreMLUpdates
        self.allowLLMExplanationPersonalization = allowLLMExplanationPersonalization
        self.lastConsentUpdatedAt = lastConsentUpdatedAt
    }
}

public struct PersonalizationResetResult: Codable, Equatable, Sendable {
    public var removedModelState: Bool
    public var removedAuditRecords: Bool
    public var removedCloudSyncQueue: Bool
    public var explanation: String

    public init(removedModelState: Bool, removedAuditRecords: Bool, removedCloudSyncQueue: Bool, explanation: String) {
        self.removedModelState = removedModelState
        self.removedAuditRecords = removedAuditRecords
        self.removedCloudSyncQueue = removedCloudSyncQueue
        self.explanation = explanation
    }
}

public struct ModelPrediction: Codable, Equatable, Sendable {
    public var value: Double
    public var label: String
    public var confidence: Double
    public var explanation: String

    public init(value: Double, label: String, confidence: Double, explanation: String) {
        self.value = value
        self.label = label
        self.confidence = confidence.plClamped01()
        self.explanation = explanation
    }
}

public struct CoreMLTrainingBatch: Codable, Equatable, Sendable {
    public var featureSnapshots: [LearningFeatureSnapshot]
    public var labels: [TrainingOutcomeLabel]
    public var featureSchemaVersion: String

    public init(featureSnapshots: [LearningFeatureSnapshot], labels: [TrainingOutcomeLabel], featureSchemaVersion: String) {
        self.featureSnapshots = featureSnapshots
        self.labels = labels
        self.featureSchemaVersion = featureSchemaVersion
    }
}

public struct CoreMLModelMetadata: Codable, Equatable, Sendable {
    public var modelType: String
    public var modelVersion: String
    public var featureSchemaVersion: String
    public var lastUpdated: Date
    public var rollbackAvailable: Bool

    public init(modelType: String, modelVersion: String, featureSchemaVersion: String, lastUpdated: Date = Date(), rollbackAvailable: Bool = false) {
        self.modelType = modelType
        self.modelVersion = modelVersion
        self.featureSchemaVersion = featureSchemaVersion
        self.lastUpdated = lastUpdated
        self.rollbackAvailable = rollbackAvailable
    }
}

public enum CoreMLPersonalizationError: Error, Equatable, Sendable {
    case modelUnavailable
    case schemaMismatch(expected: String, actual: String)
    case consentMissing
    case insufficientData
    case updateFailed
    case rollbackUnavailable
}

public protocol OnDevicePredictiveModelProtocol: Sendable {
    var metadata: CoreMLModelMetadata? { get }
    func predictProgressionProbability(features: LearningFeatureSnapshot) throws -> ModelPrediction
    func predictExcessiveFatigueRisk(features: LearningFeatureSnapshot) throws -> ModelPrediction
    func predictPainRisk(features: LearningFeatureSnapshot) throws -> ModelPrediction
    func predictCardioInterferenceRisk(features: LearningFeatureSnapshot) throws -> ModelPrediction
    func updateModel(trainingBatch: CoreMLTrainingBatch) throws -> CoreMLModelMetadata
    func exportModelState() throws -> Data
    func rollback() throws -> CoreMLModelMetadata
}

public struct CoreMLPersonalizationAdapter: OnDevicePredictiveModelProtocol {
    public var metadata: CoreMLModelMetadata?

    public init(metadata: CoreMLModelMetadata? = nil) {
        self.metadata = metadata
    }

    public func predictProgressionProbability(features: LearningFeatureSnapshot) throws -> ModelPrediction {
        try unavailableOrValidate(features)
        return ModelPrediction(value: 0.5, label: "fallback", confidence: 0.1, explanation: "Core ML model is abstract; interpretable fallback should be used.")
    }

    public func predictExcessiveFatigueRisk(features: LearningFeatureSnapshot) throws -> ModelPrediction {
        try unavailableOrValidate(features)
        return ModelPrediction(value: 0.5, label: "fallback", confidence: 0.1, explanation: "Core ML model is abstract; interpretable fallback should be used.")
    }

    public func predictPainRisk(features: LearningFeatureSnapshot) throws -> ModelPrediction {
        try unavailableOrValidate(features)
        return ModelPrediction(value: 0.5, label: "fallback", confidence: 0.1, explanation: "Core ML model is abstract; interpretable fallback should be used.")
    }

    public func predictCardioInterferenceRisk(features: LearningFeatureSnapshot) throws -> ModelPrediction {
        try unavailableOrValidate(features)
        return ModelPrediction(value: 0.5, label: "fallback", confidence: 0.1, explanation: "Core ML model is abstract; interpretable fallback should be used.")
    }

    public func updateModel(trainingBatch: CoreMLTrainingBatch) throws -> CoreMLModelMetadata {
        guard let metadata else { throw CoreMLPersonalizationError.modelUnavailable }
        guard metadata.featureSchemaVersion == trainingBatch.featureSchemaVersion else {
            throw CoreMLPersonalizationError.schemaMismatch(expected: metadata.featureSchemaVersion, actual: trainingBatch.featureSchemaVersion)
        }
        guard trainingBatch.labels.count >= 24 else { throw CoreMLPersonalizationError.insufficientData }
        throw CoreMLPersonalizationError.updateFailed
    }

    public func exportModelState() throws -> Data {
        guard let metadata else { throw CoreMLPersonalizationError.modelUnavailable }
        return try JSONEncoder().encode(metadata)
    }

    public func rollback() throws -> CoreMLModelMetadata {
        guard var metadata else { throw CoreMLPersonalizationError.modelUnavailable }
        guard metadata.rollbackAvailable else { throw CoreMLPersonalizationError.rollbackUnavailable }
        metadata.modelVersion += "-rollback"
        return metadata
    }

    private func unavailableOrValidate(_ features: LearningFeatureSnapshot) throws {
        guard let metadata else { throw CoreMLPersonalizationError.modelUnavailable }
        guard metadata.featureSchemaVersion == features.featureSchemaVersion else {
            throw CoreMLPersonalizationError.schemaMismatch(expected: metadata.featureSchemaVersion, actual: features.featureSchemaVersion)
        }
    }
}

