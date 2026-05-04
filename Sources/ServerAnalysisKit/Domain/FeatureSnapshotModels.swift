import Foundation
import PT3Core

public enum FeatureSnapshotScope: String, Codable, Sendable {
    case user
    case muscle
    case exercise
    case recovery
    case cardio
    case profile
    case recommendation
}

public enum FeatureSnapshotSource: String, Codable, Sendable {
    case serverAnalysis = "server_analysis"
    case appUpload = "app_upload"
    case recompute
}

public struct FeatureSnapshot: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var snapshotDate: Date
    public var scope: FeatureSnapshotScope
    public var scopeId: String?
    public var featureSchemaVersion: String
    public var features: [String: Double]
    public var source: FeatureSnapshotSource
    public var containsHealthKitDerivedData: Bool
    public var containsPersonalizationData: Bool
    public var cloudSyncAllowed: Bool
    public var confidence: Double

    public init(
        userId: EntityID,
        snapshotDate: Date,
        scope: FeatureSnapshotScope,
        scopeId: String? = nil,
        featureSchemaVersion: String,
        features: [String: Double],
        source: FeatureSnapshotSource = .serverAnalysis,
        containsHealthKitDerivedData: Bool = false,
        containsPersonalizationData: Bool = false,
        cloudSyncAllowed: Bool = false,
        confidence: Double
    ) {
        self.userId = userId
        self.snapshotDate = snapshotDate
        self.scope = scope
        self.scopeId = scopeId
        self.featureSchemaVersion = featureSchemaVersion
        self.features = features
        self.source = source
        self.containsHealthKitDerivedData = containsHealthKitDerivedData
        self.containsPersonalizationData = containsPersonalizationData
        self.cloudSyncAllowed = cloudSyncAllowed
        self.confidence = confidence
    }
}
