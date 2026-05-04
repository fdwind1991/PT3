import XCTest
@testable import PT3Core

final class TrainingNormProfileServiceTests: XCTestCase {
    func testIncompleteProfileGivesLowConfidence() {
        let profile = UserProfile(name: "", trainingNormSex: .unspecified, bodyweightKg: 0, trainingExperience: .unknown, goal: .hypertrophy)
        let norm = TrainingNormProfileService().makeTrainingNormProfile(userProfile: profile)

        XCTAssertLessThan(norm.strengthNormalizationConfidence, 0.4)
        XCTAssertEqual(norm.trainingNormSex, .unspecified)
    }

    func testBodyweightKnownRaisesStrengthNormalizationConfidence() {
        let incomplete = UserProfile(name: "A", trainingNormSex: .unspecified, bodyweightKg: 0, trainingExperience: .unknown, goal: .hypertrophy)
        let withBodyMass = UserProfile(name: "A", trainingNormSex: .unspecified, bodyweightKg: 82, trainingExperience: .unknown, goal: .hypertrophy)
        let service = TrainingNormProfileService()

        XCTAssertGreaterThan(
            service.makeTrainingNormProfile(userProfile: withBodyMass).strengthNormalizationConfidence,
            service.makeTrainingNormProfile(userProfile: incomplete).strengthNormalizationConfidence
        )
    }

    func testTrainingNormSexUnspecifiedRemainsAllowed() {
        let profile = UserProfile(name: "A", trainingNormSex: .unspecified, bodyweightKg: 82, trainingExperience: .advanced, goal: .hypertrophy)
        let norm = TrainingNormProfileService().makeTrainingNormProfile(userProfile: profile)

        XCTAssertEqual(norm.trainingNormSex, .unspecified)
        XCTAssertTrue(norm.notes.contains { $0.localizedCaseInsensitiveContains("overgeslagen") })
    }

    func testPersonalizedDataOverridesWeakProfilePriors() {
        let profile = UserProfile(name: "A", trainingNormSex: .male, bodyweightKg: 82, trainingExperience: .advanced, goal: .hypertrophy)
        let movementProfile = MovementStrengthProfile(
            userId: profile.id,
            movementPattern: .horizontalPush,
            bodyMassRelativeStrength: 1.4,
            strengthLevel: .advanced,
            sexBodyweightNormalizedScore: 72,
            upperLowerCategory: .upper,
            confidence: 0.8
        )

        let norm = TrainingNormProfileService().makeTrainingNormProfile(
            userProfile: profile,
            strengthProfiles: [.horizontalPush: movementProfile],
            hasPersonalizedTrainingData: true
        )

        XCTAssertEqual(norm.profilePriors.defaultVolumeToleranceModifier, 1)
        XCTAssertGreaterThan(norm.profilePriors.defaultUpperBodyStrengthPrior, 0.6)
        XCTAssertTrue(norm.notes.contains { $0.localizedCaseInsensitiveContains("Eigen trainingsdata") })
    }

    func testPriorsDoNotBlockTraining() {
        let profile = UserProfile(name: "A", trainingNormSex: .unspecified, bodyweightKg: 0, trainingExperience: .unknown, goal: .hypertrophy)
        let norm = TrainingNormProfileService().makeTrainingNormProfile(userProfile: profile)

        XCTAssertGreaterThan(norm.profilePriors.defaultVolumeToleranceModifier, 0)
        XCTAssertGreaterThan(norm.profilePriors.defaultFailureTolerancePrior, 0)
    }
}
