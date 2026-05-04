import Foundation
import PT3Core

public enum FeatureSnapshotError: Error, Equatable, Sendable {
    case consentRequired(String)
}

public struct ServerFeatureSnapshotService: Sendable {
    private let configuration: ServerAnalysisConfiguration

    public init(configuration: ServerAnalysisConfiguration = .standard) {
        self.configuration = configuration
    }

    public func weeklyUserSnapshot(
        userId: EntityID,
        date: Date,
        workoutCount: Int,
        setCount: Int,
        effectiveSetEstimate: Double,
        containsHealthKitDerivedData: Bool = false,
        containsPersonalizationData: Bool = false,
        cloudSyncAllowed: Bool = false
    ) throws -> FeatureSnapshot {
        if containsHealthKitDerivedData && !cloudSyncAllowed {
            throw FeatureSnapshotError.consentRequired("HealthKit-derived features require explicit cloud consent.")
        }
        if containsPersonalizationData && !cloudSyncAllowed {
            throw FeatureSnapshotError.consentRequired("Personalization features require explicit cloud consent.")
        }
        return FeatureSnapshot(
            userId: userId,
            snapshotDate: date,
            scope: .user,
            scopeId: "weekly_training_summary",
            featureSchemaVersion: configuration.featureSchemaVersion,
            features: [
                "workoutCount": Double(workoutCount),
                "setCount": Double(setCount),
                "effectiveSetEstimate": effectiveSetEstimate
            ],
            source: .serverAnalysis,
            containsHealthKitDerivedData: containsHealthKitDerivedData,
            containsPersonalizationData: containsPersonalizationData,
            cloudSyncAllowed: cloudSyncAllowed,
            confidence: setCount > 0 ? 0.5 : 0.2
        )
    }
}
