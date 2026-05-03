import Foundation
import PT3Core
import HypertrophyScienceKit

public struct ModelVersioningService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func currentVersion(userId: EntityID, modelType: String) -> PersonalizationModelVersion {
        PersonalizationModelVersion(
            userId: userId,
            modelType: modelType,
            version: configuration.versions.modelStateVersion,
            featureSchemaVersion: configuration.versions.featureSchemaVersion,
            scienceRuleVersion: configuration.versions.scienceRuleVersion,
            guardrailVersion: configuration.versions.guardrailVersion,
            active: true
        )
    }

    public func migrateIfNeeded(_ version: PersonalizationModelVersion) -> PersonalizationModelVersion {
        guard version.featureSchemaVersion != configuration.versions.featureSchemaVersion ||
            version.scienceRuleVersion != configuration.versions.scienceRuleVersion ||
            version.guardrailVersion != configuration.versions.guardrailVersion else {
            return version
        }

        return PersonalizationModelVersion(
            userId: version.userId,
            modelType: version.modelType,
            version: configuration.versions.modelStateVersion,
            featureSchemaVersion: configuration.versions.featureSchemaVersion,
            scienceRuleVersion: configuration.versions.scienceRuleVersion,
            guardrailVersion: configuration.versions.guardrailVersion,
            migratedFrom: version.version,
            migrationNotes: "Model state migrated or invalidated because feature/science/guardrail versions changed. Confidence should be temporarily lowered by callers.",
            active: true
        )
    }

    public func trainingRun(
        userId: EntityID,
        modelType: String,
        method: ModelTrainingMethod,
        dataPoints: Int,
        metrics: [String: Double],
        validationResult: String,
        rollbackAvailable: Bool
    ) -> ModelTrainingRun {
        ModelTrainingRun(
            userId: userId,
            modelType: modelType,
            dataPoints: dataPoints,
            featureSchemaVersion: configuration.versions.featureSchemaVersion,
            modelVersionBefore: configuration.versions.modelStateVersion,
            modelVersionAfter: configuration.versions.modelStateVersion,
            trainingMethod: method,
            metrics: metrics,
            validationResult: validationResult,
            rollbackAvailable: rollbackAvailable
        )
    }
}

public struct OnDeviceModelTrainingService: Sendable {
    public var configuration: PersonalizedLearningConfiguration
    public var model: OnDevicePredictiveModelProtocol?

    public init(
        configuration: PersonalizedLearningConfiguration = .standard,
        model: OnDevicePredictiveModelProtocol? = nil
    ) {
        self.configuration = configuration
        self.model = model
    }

    public func predictFatigueRisk(
        features: LearningFeatureSnapshot,
        privacySettings: PersonalizationPrivacySettings
    ) -> Result<ModelPrediction, CoreMLPersonalizationError> {
        guard privacySettings.localLearningEnabled, privacySettings.allowOnDeviceCoreMLUpdates else {
            return .success(ModelPrediction(value: 0.5, label: "interpretableFallback", confidence: 0.1, explanation: "Core ML is disabled; interpretable personalization remains active."))
        }
        guard let model else {
            return .success(ModelPrediction(value: 0.5, label: "interpretableFallback", confidence: 0.1, explanation: "No on-device model is available; using interpretable fallback."))
        }
        do {
            return .success(try model.predictExcessiveFatigueRisk(features: features))
        } catch let error as CoreMLPersonalizationError {
            return .failure(error)
        } catch {
            return .failure(.updateFailed)
        }
    }

    public func update(
        batch: CoreMLTrainingBatch,
        privacySettings: PersonalizationPrivacySettings
    ) -> Result<CoreMLModelMetadata, CoreMLPersonalizationError> {
        guard privacySettings.localLearningEnabled, privacySettings.allowOnDeviceCoreMLUpdates else {
            return .failure(.consentMissing)
        }
        guard batch.labels.count >= 24 else { return .failure(.insufficientData) }
        guard let model else { return .failure(.modelUnavailable) }
        do {
            return .success(try model.updateModel(trainingBatch: batch))
        } catch let error as CoreMLPersonalizationError {
            return .failure(error)
        } catch {
            return .failure(.updateFailed)
        }
    }

    public func rollback() -> Result<CoreMLModelMetadata, CoreMLPersonalizationError> {
        guard let model else { return .failure(.modelUnavailable) }
        do {
            return .success(try model.rollback())
        } catch let error as CoreMLPersonalizationError {
            return .failure(error)
        } catch {
            return .failure(.rollbackUnavailable)
        }
    }
}

public struct PrivacyConsentService: Sendable {
    public init() {}

    public func defaultSettings(date: Date = Date()) -> PersonalizationPrivacySettings {
        PersonalizationPrivacySettings(lastConsentUpdatedAt: date)
    }

    public func setLocalLearning(_ enabled: Bool, settings: PersonalizationPrivacySettings, date: Date = Date()) -> PersonalizationPrivacySettings {
        PersonalizationPrivacySettings(
            localLearningEnabled: enabled,
            cloudSyncPersonalizationEnabled: enabled ? settings.cloudSyncPersonalizationEnabled : false,
            shareAnonymousTrainingPatternsEnabled: enabled ? settings.shareAnonymousTrainingPatternsEnabled : false,
            shareHealthDerivedSignalsEnabled: enabled ? settings.shareHealthDerivedSignalsEnabled : false,
            allowOnDeviceCoreMLUpdates: enabled ? settings.allowOnDeviceCoreMLUpdates : false,
            allowLLMExplanationPersonalization: settings.allowLLMExplanationPersonalization,
            lastConsentUpdatedAt: date
        )
    }

    public func setCloudSync(_ enabled: Bool, settings: PersonalizationPrivacySettings, date: Date = Date()) -> PersonalizationPrivacySettings {
        PersonalizationPrivacySettings(
            localLearningEnabled: settings.localLearningEnabled,
            cloudSyncPersonalizationEnabled: enabled,
            shareAnonymousTrainingPatternsEnabled: enabled ? settings.shareAnonymousTrainingPatternsEnabled : false,
            shareHealthDerivedSignalsEnabled: enabled ? settings.shareHealthDerivedSignalsEnabled : false,
            allowOnDeviceCoreMLUpdates: settings.allowOnDeviceCoreMLUpdates,
            allowLLMExplanationPersonalization: settings.allowLLMExplanationPersonalization,
            lastConsentUpdatedAt: date
        )
    }

    public func setAnonymousSharing(
        trainingPatterns: Bool,
        healthDerivedSignals: Bool,
        settings: PersonalizationPrivacySettings,
        date: Date = Date()
    ) -> PersonalizationPrivacySettings {
        let canShareHealth = trainingPatterns && settings.cloudSyncPersonalizationEnabled && healthDerivedSignals
        return PersonalizationPrivacySettings(
            localLearningEnabled: settings.localLearningEnabled,
            cloudSyncPersonalizationEnabled: settings.cloudSyncPersonalizationEnabled,
            shareAnonymousTrainingPatternsEnabled: trainingPatterns && settings.cloudSyncPersonalizationEnabled,
            shareHealthDerivedSignalsEnabled: canShareHealth,
            allowOnDeviceCoreMLUpdates: settings.allowOnDeviceCoreMLUpdates,
            allowLLMExplanationPersonalization: settings.allowLLMExplanationPersonalization,
            lastConsentUpdatedAt: date
        )
    }

    public func resetPersonalization() -> PersonalizationResetResult {
        PersonalizationResetResult(
            removedModelState: true,
            removedAuditRecords: true,
            removedCloudSyncQueue: true,
            explanation: "Personalisatie is reset; HealthKit-afgeleide signalen worden niet gedeeld zonder nieuwe expliciete toestemming."
        )
    }
}

public struct PopulationPriorModelService: Sendable {
    public init() {}

    public func defaultPriors() -> [PopulationPrior] {
        [
            PopulationPrior(
                segment: .advancedNaturalBodybuilder,
                parameterName: "largeMuscleProductiveSets",
                priorMean: 14,
                priorVariance: 8,
                evidenceGrade: .moderateMetaAnalysis,
                sampleSize: 0,
                privacyLevel: .aggregateOnly
            ),
            PopulationPrior(
                segment: .advancedNaturalBodybuilder,
                parameterName: "lowInterferenceWalkingReward",
                priorMean: 0.6,
                priorVariance: 0.08,
                evidenceGrade: .coachingHeuristic,
                sampleSize: 0,
                privacyLevel: .aggregateOnly
            )
        ]
    }

    public func mergePrior(personalMean: Double, personalVariance: Double, populationPrior: PopulationPrior, personalDataPoints: Int) -> (mean: Double, variance: Double) {
        let personalWeight = min(0.85, Double(max(0, personalDataPoints)) / 24)
        let priorWeight = 1 - personalWeight
        let mean = personalMean * personalWeight + populationPrior.priorMean * priorWeight
        let variance = max(0.001, personalVariance * personalWeight + populationPrior.priorVariance * priorWeight)
        return (mean, variance)
    }
}

public struct FederatedPriorSyncService: Sendable {
    public init() {}

    public func canShare(settings: PersonalizationPrivacySettings) -> Bool {
        settings.cloudSyncPersonalizationEnabled && settings.shareAnonymousTrainingPatternsEnabled
    }

    public func exportAnonymousUpdate(settings: PersonalizationPrivacySettings, stateSummary: [String: Double]) -> [String: Double]? {
        guard canShare(settings: settings) else { return nil }
        guard !settings.shareHealthDerivedSignalsEnabled else {
            return stateSummary.filter { !$0.key.lowercased().contains("raw") && !$0.key.lowercased().contains("healthkit") }
        }
        return stateSummary.filter {
            let key = $0.key.lowercased()
            return !key.contains("hrv") && !key.contains("rhr") && !key.contains("sleep") && !key.contains("healthkit") && !key.contains("raw")
        }
    }
}

public struct LLMExplanationService: Sendable {
    public init() {}

    public func rewriteExplanation(_ explanation: String, settings: PersonalizationPrivacySettings) -> String {
        guard settings.allowLLMExplanationPersonalization else {
            return explanation
        }
        return "\(explanation) Beslissing en guardrails blijven deterministisch; taalpersonalisatie wijzigt geen trainingsactie."
    }
}
