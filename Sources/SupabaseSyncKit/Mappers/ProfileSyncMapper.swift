import Foundation
import PT3Core

public struct ProfileSyncMapper: Sendable {
    public init() {}

    public func dto(from profile: UserProfile) -> SupabaseProfileDTO {
        SupabaseProfileDTO(
            id: profile.id,
            displayName: profile.displayName,
            preferredName: profile.preferredName,
            genderIdentity: profile.genderIdentity?.rawValue,
            biologicalSexForTraining: profile.biologicalSexForTraining.rawValue,
            trainingNormSex: profile.trainingNormSex.rawValue,
            birthYear: profile.birthYear,
            heightCm: profile.heightCm,
            currentBodyMassKg: profile.currentBodyMassKg,
            preferredUnits: profile.preferredUnits.rawValue,
            trainingExperience: profile.trainingExperience.rawValue,
            primaryGoal: profile.primaryGoal.rawValue,
            naturalBodybuildingAssumption: profile.naturalBodybuildingAssumption,
            profileCompletenessScore: profile.profileCompletenessScore,
            healthKitProfileSyncEnabled: profile.healthKitProfileSyncEnabled,
            bodyMassAutoSyncEnabled: profile.bodyMassAutoSyncEnabled,
            deletedAt: nil
        )
    }

    public func dto(from snapshot: BodyMetricsSnapshot) -> SupabaseBodyMetricSnapshotDTO {
        SupabaseBodyMetricSnapshotDTO(
            userId: snapshot.userId,
            clientGeneratedId: snapshot.id,
            measuredAt: snapshot.date,
            bodyMassKg: snapshot.bodyMassKg,
            heightCm: snapshot.heightCm,
            bodyFatPercentage: snapshot.bodyFatPercentage,
            leanBodyMassKg: snapshot.leanBodyMassKg,
            source: snapshot.source.rawValue,
            confidence: snapshot.confidence,
            userConfirmed: snapshot.userConfirmed
        )
    }
}
