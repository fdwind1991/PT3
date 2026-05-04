import XCTest
@testable import PT3Core

final class UserProfileTests: XCTestCase {
    func testProfileAcceptsMissingOptionalFields() {
        let profile = UserProfile(
            name: "",
            trainingNormSex: .unspecified,
            bodyweightKg: 0,
            trainingExperience: .unknown,
            goal: .hypertrophy
        )

        XCTAssertEqual(profile.trainingNormSex, .unspecified)
        XCTAssertNil(profile.heightCm)
        XCTAssertEqual(profile.currentBodyMassKg, 0)
    }

    func testTrainingNormSexCanBeUnspecified() {
        let profile = UserProfile(
            name: "Folkert",
            trainingNormSex: .unspecified,
            bodyweightKg: 82,
            trainingExperience: .advanced,
            goal: .hypertrophy
        )

        XCTAssertEqual(profile.trainingNormSex, .unspecified)
        XCTAssertEqual(profile.biologicalSexForTraining, .notSet)
    }

    func testHealthKitSourceDoesNotOverwriteManualDataWithoutUserConfirmation() {
        let profile = UserProfile(
            name: "Folkert",
            bodyweightKg: 84,
            heightCm: 181,
            trainingExperience: .advanced,
            goal: .hypertrophy
        )
        let imported = HealthKitImportedProfile(
            biologicalSex: .male,
            heightCm: 183,
            latestBodyMassKg: 88,
            permissionStatus: "authorized"
        )

        let updated = BodyMetricsService().applyConfirmedImport(
            imported,
            to: profile,
            acceptedFields: HealthKitProfileAcceptedFields()
        )

        XCTAssertEqual(updated.bodyweightKg, 84)
        XCTAssertEqual(updated.heightCm, 181)
        XCTAssertEqual(updated.biologicalSexForTraining, .notSet)
    }

    func testProfileCompletenessScoresRecommendedFields() {
        let profile = UserProfile(
            name: "Folkert",
            trainingNormSex: .male,
            bodyweightKg: 82,
            heightCm: 181,
            trainingExperience: .advanced,
            goal: .hypertrophy
        )
        let baseline = StrengthBaselineEntry(
            userId: profile.id,
            movementPattern: .horizontalPush,
            canonicalLiftName: "Bench Press",
            loadKg: 100,
            reps: 6,
            source: .manual
        )

        let completeness = ProfileValidationService().completeness(
            for: profile,
            strengthBaselines: [baseline],
            healthKitConsentStateKnown: true
        )

        XCTAssertGreaterThan(completeness.score, 85)
        XCTAssertTrue(completeness.missingRecommendedFields.isEmpty)
    }
}
