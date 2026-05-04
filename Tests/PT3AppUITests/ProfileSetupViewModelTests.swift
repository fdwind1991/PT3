import XCTest
@testable import PT3AppUI
import PT3Core

@MainActor
final class ProfileSetupViewModelTests: XCTestCase {
    func testHealthKitImportShowsReviewState() {
        let viewModel = ProfileSetupViewModel()
        let imported = HealthKitImportedProfile(biologicalSex: .male, heightCm: 181, latestBodyMassKg: 82, permissionStatus: "authorized")

        viewModel.startHealthKitReview(imported: imported)

        XCTAssertTrue(viewModel.healthKitReviewPresented)
        XCTAssertEqual(viewModel.importedProfile, imported)
        XCTAssertTrue(viewModel.acceptedHealthKitFields.bodyMass)
    }

    func testUserCanAdjustImportedWeight() {
        let viewModel = ProfileSetupViewModel()

        viewModel.updateImportedBodyMass(84.5)

        XCTAssertEqual(viewModel.bodyMassKg ?? 0, 84.5, accuracy: 0.01)
        XCTAssertTrue(viewModel.acceptedHealthKitFields.bodyMass)
    }

    func testUserCanSkipSexAndTrainingNorm() {
        let viewModel = ProfileSetupViewModel()
        viewModel.genderIdentity = .male
        viewModel.trainingNormSex = .male

        viewModel.skipSexAndNorms()

        XCTAssertEqual(viewModel.trainingNormSex, .unspecified)
        XCTAssertEqual(viewModel.biologicalSexForTraining, .preferNotToSay)
    }

    func testSaveProfileWorksWithMinimalData() {
        let viewModel = ProfileSetupViewModel()

        let profile = viewModel.makeProfile()

        XCTAssertEqual(profile.displayName, "Atleet")
        XCTAssertEqual(profile.trainingNormSex, .unspecified)
        XCTAssertFalse(profile.bodyMassAutoSyncEnabled)
    }

    func testStrengthBaselineIsOptional() {
        let viewModel = ProfileSetupViewModel()

        XCTAssertTrue(viewModel.strengthBaselines.isEmpty)
        XCTAssertTrue(viewModel.canSaveMinimalProfile)
    }

    func testCTACopyIsDutch() {
        let viewModel = ProfileSetupViewModel()
        viewModel.step = .review

        XCTAssertEqual(viewModel.primaryCTATitle, "Profiel opslaan")
    }
}
