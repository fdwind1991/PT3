import Foundation

public struct HealthKitProfileAcceptedFields: Codable, Equatable, Sendable {
    public var biologicalSex: Bool
    public var birthYear: Bool
    public var height: Bool
    public var bodyMass: Bool
    public var leanBodyMass: Bool
    public var bodyFatPercentage: Bool

    public init(
        biologicalSex: Bool = false,
        birthYear: Bool = false,
        height: Bool = false,
        bodyMass: Bool = false,
        leanBodyMass: Bool = false,
        bodyFatPercentage: Bool = false
    ) {
        self.biologicalSex = biologicalSex
        self.birthYear = birthYear
        self.height = height
        self.bodyMass = bodyMass
        self.leanBodyMass = leanBodyMass
        self.bodyFatPercentage = bodyFatPercentage
    }
}

public struct BodyMetricsService: Sendable {
    public init() {}

    public func snapshot(
        userId: EntityID,
        bodyMassKg: Double?,
        heightCm: Double?,
        bodyFatPercentage: Double? = nil,
        leanBodyMassKg: Double? = nil,
        source: ProfileDataSource,
        userConfirmed: Bool,
        date: Date = Date()
    ) -> BodyMetricsSnapshot {
        BodyMetricsSnapshot(
            userId: userId,
            date: date,
            bodyMassKg: bodyMassKg,
            heightCm: heightCm,
            bodyFatPercentage: bodyFatPercentage,
            leanBodyMassKg: leanBodyMassKg,
            source: source,
            confidence: userConfirmed ? 0.78 : 0.42,
            userConfirmed: userConfirmed,
            createdAt: date
        )
    }

    public func applyConfirmedImport(
        _ imported: HealthKitImportedProfile,
        to profile: UserProfile,
        acceptedFields: HealthKitProfileAcceptedFields,
        now: Date = Date()
    ) -> UserProfile {
        var updated = profile
        if acceptedFields.biologicalSex, imported.biologicalSex != .notSet {
            updated.biologicalSexForTraining = imported.biologicalSex
            updated.sexDataSource = .healthKit
        }
        if acceptedFields.birthYear, let birthYear = imported.birthYear {
            updated.birthYear = birthYear
            updated.ageBand = AgeBand.fromBirthYear(birthYear, now: now)
        }
        if acceptedFields.height, let height = imported.heightCm {
            updated.heightCm = height
        }
        if acceptedFields.bodyMass, let bodyMass = imported.latestBodyMassKg {
            updated.bodyweightKg = bodyMass
            updated.currentBodyMassKg = bodyMass
        }
        if acceptedFields.leanBodyMass, let leanBodyMass = imported.latestLeanBodyMassKg {
            updated.leanBodyMassKg = leanBodyMass
        }
        if acceptedFields.bodyFatPercentage, let bodyFat = imported.latestBodyFatPercentage {
            updated.bodyFatPercentage = bodyFat
        }
        updated.lastHealthKitProfileImportAt = imported.importedAt
        updated.updatedAt = now
        return updated
    }

    public func applyBodyMassAutoSync(
        to profile: UserProfile,
        latestBodyMassKg: Double,
        source: ProfileDataSource = .healthKit,
        now: Date = Date()
    ) -> UserProfile {
        guard profile.bodyMassAutoSyncEnabled else { return profile }
        var updated = profile
        updated.bodyweightKg = max(0, latestBodyMassKg)
        updated.currentBodyMassKg = max(0, latestBodyMassKg)
        updated.lastHealthKitProfileImportAt = now
        updated.updatedAt = now
        return updated
    }

    public func shouldRecalculateStrength(previousBodyMassKg: Double?, currentBodyMassKg: Double?) -> Bool {
        guard let previousBodyMassKg, let currentBodyMassKg, previousBodyMassKg > 0 else {
            return currentBodyMassKg != nil
        }
        return abs(currentBodyMassKg - previousBodyMassKg) / previousBodyMassKg >= 0.01
    }
}
