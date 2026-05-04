import Foundation

public struct SyncConsentState: Codable, Equatable, Sendable {
    public var workoutSyncEnabled: Bool
    public var profileSyncEnabled: Bool
    public var healthKitDerivedSyncEnabled: Bool
    public var personalizationCloudSyncEnabled: Bool
    public var analyticsSnapshotSyncEnabled: Bool
    public var recommendationSyncEnabled: Bool

    public init(
        workoutSyncEnabled: Bool = false,
        profileSyncEnabled: Bool = false,
        healthKitDerivedSyncEnabled: Bool = false,
        personalizationCloudSyncEnabled: Bool = false,
        analyticsSnapshotSyncEnabled: Bool = false,
        recommendationSyncEnabled: Bool = false
    ) {
        self.workoutSyncEnabled = workoutSyncEnabled
        self.profileSyncEnabled = profileSyncEnabled
        self.healthKitDerivedSyncEnabled = healthKitDerivedSyncEnabled
        self.personalizationCloudSyncEnabled = personalizationCloudSyncEnabled
        self.analyticsSnapshotSyncEnabled = analyticsSnapshotSyncEnabled
        self.recommendationSyncEnabled = recommendationSyncEnabled
    }

    public static let privacyFirstDefault = SyncConsentState()
}

public struct SyncConsentDecision: Codable, Equatable, Sendable {
    public var allowed: Bool
    public var reason: String?

    public init(allowed: Bool, reason: String? = nil) {
        self.allowed = allowed
        self.reason = reason
    }
}
