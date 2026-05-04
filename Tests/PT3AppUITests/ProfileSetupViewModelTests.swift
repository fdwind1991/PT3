import XCTest
@testable import PT3AppUI
import PT3Core

@MainActor
final class ProfileSetupViewModelTests: XCTestCase {
    private struct MockHealthKitProfileImporter: HealthKitProfileImporting {
        var authorizationStatus: HealthKitProfilePermissionStatus
        var importedProfile: HealthKitImportedProfile

        func requestProfileReadAuthorization(_ request: HealthKitProfilePermissionRequest) async throws -> HealthKitProfilePermissionStatus {
            authorizationStatus
        }

        func fetchBiologicalSex() async throws -> BiologicalSexForTraining {
            importedProfile.biologicalSex
        }

        func fetchDateOfBirth() async throws -> DateComponents? {
            importedProfile.dateOfBirthComponents
        }

        func fetchLatestBodyMass() async throws -> Double? {
            importedProfile.latestBodyMassKg
        }

        func fetchLatestHeight() async throws -> Double? {
            importedProfile.heightCm
        }

        func fetchLatestLeanBodyMass() async throws -> Double? {
            importedProfile.latestLeanBodyMassKg
        }

        func fetchLatestBodyFatPercentage() async throws -> Double? {
            importedProfile.latestBodyFatPercentage
        }

        func importAvailableProfileData() async throws -> HealthKitImportedProfile {
            importedProfile
        }
    }

    func testHealthKitImportShowsReviewState() {
        let viewModel = ProfileSetupViewModel()
        let imported = HealthKitImportedProfile(biologicalSex: .male, heightCm: 181, latestBodyMassKg: 82, permissionStatus: "authorized")

        viewModel.startHealthKitReview(imported: imported)

        XCTAssertTrue(viewModel.healthKitReviewPresented)
        XCTAssertEqual(viewModel.importedProfile, imported)
        XCTAssertTrue(viewModel.acceptedHealthKitFields.bodyMass)
        XCTAssertEqual(viewModel.bodyMassKgText, "")
    }

    func testHealthKitImportRequiresExplicitRequestAndReviewBeforeFieldsAreApplied() async {
        let viewModel = ProfileSetupViewModel()
        let imported = HealthKitImportedProfile(
            biologicalSex: .female,
            heightCm: 168,
            latestBodyMassKg: 64.5,
            permissionStatus: "authorized",
            confidence: 0.7
        )

        await viewModel.requestHealthKitImport(using: MockHealthKitProfileImporter(
            authorizationStatus: .authorized,
            importedProfile: imported
        ))

        XCTAssertTrue(viewModel.healthKitReviewPresented)
        XCTAssertEqual(viewModel.importedProfile, imported)
        XCTAssertEqual(viewModel.bodyMassKgText, "")
        XCTAssertEqual(viewModel.heightCmText, "")

        viewModel.acceptImportedFields()

        XCTAssertEqual(viewModel.bodyMassKgText, "64.5")
        XCTAssertEqual(viewModel.heightCmText, "168")
        XCTAssertEqual(viewModel.biologicalSexForTraining, .female)
        XCTAssertEqual(viewModel.sexDataSource, .healthKit)
    }

    func testHealthKitImportDeniedKeepsManualProfileEditable() async {
        let viewModel = ProfileSetupViewModel()

        await viewModel.requestHealthKitImport(using: MockHealthKitProfileImporter(
            authorizationStatus: .denied,
            importedProfile: HealthKitImportedProfile()
        ))

        XCTAssertFalse(viewModel.healthKitReviewPresented)
        XCTAssertNil(viewModel.importedProfile)
        XCTAssertEqual(viewModel.bodyMassKgText, "")
        XCTAssertNotNil(viewModel.healthKitImportError)
        XCTAssertFalse(viewModel.isImportingHealthKitProfile)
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

    func testExistingProfilePrefillsEditableSetupFields() {
        let profile = UserProfile(
            name: "Folkert",
            displayName: "Folkert",
            preferredName: "Folkert",
            genderIdentity: .male,
            biologicalSexForTraining: .male,
            trainingNormSex: .male,
            sexDataSource: .manual,
            bodyweightKg: 86,
            currentBodyMassKg: 86,
            heightCm: 184,
            bodyFatPercentage: 14,
            leanBodyMassKg: 74,
            trainingExperience: .advanced,
            goal: .hypertrophy,
            primaryGoal: .hypertrophy
        )

        let viewModel = ProfileSetupViewModel(profile: profile)

        XCTAssertEqual(viewModel.displayName, "Folkert")
        XCTAssertEqual(viewModel.preferredName, "Folkert")
        XCTAssertEqual(viewModel.trainingNormSex, .male)
        XCTAssertEqual(viewModel.biologicalSexForTraining, .male)
        XCTAssertEqual(viewModel.bodyMassKgText, "86.0")
        XCTAssertEqual(viewModel.heightCmText, "184")
        XCTAssertEqual(viewModel.bodyFatPercentageText, "14.0")
        XCTAssertEqual(viewModel.leanBodyMassKgText, "74.0")
    }

    func testStrengthBaselineSetupIncludesUpperAndLowerMovementPatterns() {
        let patterns = Set(StrengthBaselineMovementOption.profileSetupDefaults.map(\.movementPattern))

        XCTAssertTrue(patterns.contains(.horizontalPush))
        XCTAssertTrue(patterns.contains(.verticalPush))
        XCTAssertTrue(patterns.contains(.verticalPull))
        XCTAssertTrue(patterns.contains(.horizontalPull))
        XCTAssertTrue(patterns.contains(.squat))
        XCTAssertTrue(patterns.contains(.hinge))
        XCTAssertTrue(patterns.contains(.hipThrust))
        XCTAssertTrue(patterns.contains(.kneeFlexion))
        XCTAssertTrue(patterns.contains(.kneeExtension))
        XCTAssertTrue(patterns.contains(.calfRaise))
    }
}
