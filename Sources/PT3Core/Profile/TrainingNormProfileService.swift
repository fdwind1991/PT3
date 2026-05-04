import Foundation

public struct TrainingNormProfileService: Sendable {
    public var configuration: ProfileConfiguration

    public init(configuration: ProfileConfiguration = .standard) {
        self.configuration = configuration
    }

    public func makeTrainingNormProfile(
        userProfile: UserProfile,
        strengthProfiles: [MovementPattern: MovementStrengthProfile] = [:],
        hasPersonalizedTrainingData: Bool = false
    ) -> TrainingNormProfile {
        let bodyMass = userProfile.currentBodyMassKg ?? userProfile.bodyweightKg
        var confidence = configuration.priors.incompleteProfileConfidence
        var notes: [String] = []

        if bodyMass > 0 {
            confidence += configuration.priors.bodyMassKnownConfidenceBonus
            notes.append("Lichaamsgewicht bekend; strength normalization kan bodyweight-relative starten.")
        } else {
            notes.append("Lichaamsgewicht ontbreekt; strength normalization blijft laag in confidence.")
        }

        if userProfile.trainingNormSex != .unspecified {
            confidence += configuration.priors.trainingNormKnownConfidenceBonus
            notes.append("Trainingsnorm-sekse is ingevuld en wordt alleen voor normalisatie gebruikt.")
        } else {
            notes.append("Trainingsnorm-sekse is overgeslagen; profiel blijft bruikbaar met lagere confidence.")
        }

        if hasPersonalizedTrainingData || !strengthProfiles.isEmpty {
            confidence += configuration.priors.personalizedDataConfidenceBonus
            notes.append("Eigen trainingsdata weegt zwaarder dan algemene profiel-priors.")
        }

        return TrainingNormProfile(
            userId: userProfile.id,
            trainingNormSex: userProfile.trainingNormSex,
            ageBand: userProfile.ageBand ?? .unknown,
            bodyMassKg: bodyMass > 0 ? bodyMass : nil,
            heightCm: userProfile.heightCm,
            experience: userProfile.trainingExperience,
            strengthNormalizationConfidence: confidence.pt3Clamped01(),
            profilePriors: priors(for: userProfile, strengthProfiles: strengthProfiles, hasPersonalizedTrainingData: hasPersonalizedTrainingData),
            notes: notes
        )
    }

    private func priors(
        for profile: UserProfile,
        strengthProfiles: [MovementPattern: MovementStrengthProfile],
        hasPersonalizedTrainingData: Bool
    ) -> ProfilePriors {
        if hasPersonalizedTrainingData {
            return ProfilePriors(
                defaultVolumeToleranceModifier: 1,
                defaultRecoverySensitivityModifier: 1,
                defaultUpperBodyStrengthPrior: averageStrength(for: .upper, strengthProfiles: strengthProfiles) ?? 0.5,
                defaultLowerBodyStrengthPrior: averageStrength(for: .lower, strengthProfiles: strengthProfiles) ?? 0.5,
                defaultFailureTolerancePrior: 0.5
            )
        }

        let experienceModifier: Double
        switch profile.trainingExperience {
        case .beginner:
            experienceModifier = 0.92
        case .intermediate:
            experienceModifier = 0.98
        case .advanced, .elite:
            experienceModifier = 1
        case .unknown:
            experienceModifier = 0.95
        }

        return ProfilePriors(
            defaultVolumeToleranceModifier: experienceModifier,
            defaultRecoverySensitivityModifier: profile.currentBodyMassKg == nil ? 1.06 : 1,
            defaultUpperBodyStrengthPrior: 0.5,
            defaultLowerBodyStrengthPrior: 0.5,
            defaultFailureTolerancePrior: profile.trainingExperience == .elite ? 0.58 : 0.5
        )
    }

    private func averageStrength(for category: UpperLowerCategory, strengthProfiles: [MovementPattern: MovementStrengthProfile]) -> Double? {
        let scores = strengthProfiles.values
            .filter { $0.upperLowerCategory == category }
            .compactMap(\.sexBodyweightNormalizedScore)
            .map { $0 / 100 }
        guard !scores.isEmpty else { return nil }
        return (scores.reduce(0, +) / Double(scores.count)).pt3Clamped01()
    }
}
