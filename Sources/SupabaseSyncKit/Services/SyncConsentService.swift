import Foundation

public struct SyncConsentService: Sendable {
    public init() {}

    public func decision(for item: SyncQueueItem, consent: SyncConsentState) -> SyncConsentDecision {
        if item.requiresHealthDataConsent && !consent.healthKitDerivedSyncEnabled {
            return SyncConsentDecision(allowed: false, reason: "HealthKit-derived data sync requires explicit consent.")
        }

        if item.requiresPersonalizationCloudConsent && !consent.personalizationCloudSyncEnabled {
            return SyncConsentDecision(allowed: false, reason: "Personalization cloud sync requires explicit consent.")
        }

        switch item.entityType {
        case .workoutSession, .workoutExercise, .workoutSet:
            return consent.workoutSyncEnabled
                ? SyncConsentDecision(allowed: true)
                : SyncConsentDecision(allowed: false, reason: "Workout sync is disabled.")
        case .profile, .bodyMetricSnapshot:
            return consent.profileSyncEnabled
                ? SyncConsentDecision(allowed: true)
                : SyncConsentDecision(allowed: false, reason: "Profile sync is disabled.")
        case .recoveryMetric:
            if item.requiresHealthDataConsent {
                return consent.healthKitDerivedSyncEnabled
                    ? SyncConsentDecision(allowed: true)
                    : SyncConsentDecision(allowed: false, reason: "HealthKit-derived recovery sync is disabled.")
            }
            return consent.analyticsSnapshotSyncEnabled || consent.workoutSyncEnabled
                ? SyncConsentDecision(allowed: true)
                : SyncConsentDecision(allowed: false, reason: "Recovery metric sync is disabled.")
        case .muscleAnalyticsSnapshot:
            return consent.analyticsSnapshotSyncEnabled
                ? SyncConsentDecision(allowed: true)
                : SyncConsentDecision(allowed: false, reason: "Analytics snapshot sync is disabled.")
        case .coachRecommendation, .dailyTrainingDecision, .cardioPrescription:
            return consent.recommendationSyncEnabled
                ? SyncConsentDecision(allowed: true)
                : SyncConsentDecision(allowed: false, reason: "Recommendation sync is disabled.")
        case .personalizationModelState:
            return consent.personalizationCloudSyncEnabled
                ? SyncConsentDecision(allowed: true)
                : SyncConsentDecision(allowed: false, reason: "Personalization cloud sync is disabled.")
        }
    }
}
