import XCTest
@testable import PT3Core
import PT3HealthKitIntegration

final class BodyMetricsServiceTests: XCTestCase {
    func testBiologicalSexNotSetIsHandledSafelyInUnavailableImporter() async throws {
        let imported = try await HealthKitProfileImportService().importAvailableProfileData()

        XCTAssertEqual(imported.biologicalSex, .notSet)
        XCTAssertTrue(imported.missingFields.contains("biologicalSex"))
    }

    func testMissingWeightAndHeightDoNotCrashImporter() async throws {
        let imported = try await HealthKitProfileImportService().importAvailableProfileData()

        XCTAssertNil(imported.latestBodyMassKg)
        XCTAssertNil(imported.heightCm)
    }

    func testImportedFieldsUseHealthKitSourceAfterConfirmation() {
        let profile = UserProfile(name: "Folkert", bodyweightKg: 82, trainingExperience: .advanced, goal: .hypertrophy)
        let imported = HealthKitImportedProfile(biologicalSex: .male, heightCm: 181, latestBodyMassKg: 83, permissionStatus: "authorized")

        let updated = BodyMetricsService().applyConfirmedImport(
            imported,
            to: profile,
            acceptedFields: HealthKitProfileAcceptedFields(biologicalSex: true, height: true, bodyMass: true)
        )

        XCTAssertEqual(updated.sexDataSource, .healthKit)
        XCTAssertEqual(updated.bodyweightKg, 83)
        XCTAssertEqual(updated.heightCm, 181)
    }

    func testAutoSyncIsOffByDefaultAndRequiresConsent() {
        let profile = UserProfile(name: "Folkert", bodyweightKg: 82, trainingExperience: .advanced, goal: .hypertrophy)
        let unchanged = BodyMetricsService().applyBodyMassAutoSync(to: profile, latestBodyMassKg: 85)
        var optedIn = profile
        optedIn.bodyMassAutoSyncEnabled = true
        let changed = BodyMetricsService().applyBodyMassAutoSync(to: optedIn, latestBodyMassKg: 85)

        XCTAssertFalse(profile.bodyMassAutoSyncEnabled)
        XCTAssertEqual(unchanged.bodyweightKg, 82)
        XCTAssertEqual(changed.bodyweightKg, 85)
    }
}
