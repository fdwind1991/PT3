import Foundation

public struct ProfileValidationService: Sendable {
    public var configuration: ProfileConfiguration

    public init(configuration: ProfileConfiguration = .standard) {
        self.configuration = configuration
    }

    public func completeness(
        for profile: UserProfile,
        strengthBaselines: [StrengthBaselineEntry] = [],
        healthKitConsentStateKnown: Bool
    ) -> ProfileCompleteness {
        let hasName = !profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasTrainingNormSex = profile.trainingNormSex != .unspecified
        let hasBodyMass = (profile.currentBodyMassKg ?? profile.bodyweightKg) > 0
        let hasHeight = (profile.heightCm ?? 0) > 0
        let hasExperience = profile.trainingExperience != .unknown
        let hasGoal = true
        let hasEquipment = !profile.availableEquipment.isEmpty
        let hasInjuryConstraints = true
        let hasStrengthBaseline = !strengthBaselines.isEmpty
        let hasHealthKitConsentState = healthKitConsentStateKnown

        let weights = configuration.completenessWeights
        let scored: [(Bool, Double, String)] = [
            (hasName, weights.name, "naam"),
            (hasTrainingNormSex, weights.trainingNormSex, "geslacht voor trainingsnormen"),
            (hasBodyMass, weights.bodyMass, "lichaamsgewicht"),
            (hasHeight, weights.height, "lengte"),
            (hasExperience, weights.experience, "trainingsniveau"),
            (hasGoal, weights.goal, "doel"),
            (hasEquipment, weights.equipment, "apparatuur"),
            (hasInjuryConstraints, weights.injuryConstraints, "blessures/beperkingen"),
            (hasStrengthBaseline, weights.strengthBaseline, "strength baseline"),
            (hasHealthKitConsentState, weights.healthKitConsentState, "HealthKit-keuze")
        ]
        let totalWeight = scored.map(\.1).reduce(0, +)
        let score = scored.filter(\.0).map(\.1).reduce(0, +) / max(1, totalWeight) * 100
        let missing = scored.filter { !$0.0 }.map(\.2)

        return ProfileCompleteness(
            hasName: hasName,
            hasTrainingNormSex: hasTrainingNormSex,
            hasBodyMass: hasBodyMass,
            hasHeight: hasHeight,
            hasExperience: hasExperience,
            hasGoal: hasGoal,
            hasEquipment: hasEquipment,
            hasInjuryConstraints: hasInjuryConstraints,
            hasStrengthBaseline: hasStrengthBaseline,
            hasHealthKitConsentState: hasHealthKitConsentState,
            score: score,
            missingRecommendedFields: missing
        )
    }

    public func validated(_ profile: UserProfile, completeness: ProfileCompleteness) -> UserProfile {
        var updated = profile
        updated.profileCompletenessScore = completeness.score
        return updated
    }
}
