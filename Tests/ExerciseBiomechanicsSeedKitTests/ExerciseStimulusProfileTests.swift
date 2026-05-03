import XCTest
@testable import ExerciseBiomechanicsSeedKit

final class ExerciseStimulusProfileTests: XCTestCase {
    func testLatPulldownIsLatWorkWithFractionalBiceps() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let pulldown = try SeedTestSupport.exercise("Lat Pulldown", in: bundle)
        let profiles = SeedTestSupport.profiles(for: pulldown, in: bundle)
        let lat = try SeedTestSupport.profile("lats-lower", for: pulldown, in: bundle)

        XCTAssertEqual(pulldown.substitutionGroupId, "lat_vertical_pull")
        XCTAssertEqual(lat.role, .primary)
        XCTAssertTrue(profiles.contains { $0.muscleId.hasPrefix("biceps") && $0.role == .secondary })
        XCTAssertFalse(profiles.contains { $0.muscleId.hasPrefix("biceps") && $0.role == .primary })
    }

    func testStraightArmPulldownIsLatDirectWithLowBicepsLimitation() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let pulldown = try SeedTestSupport.exercise("Straight-Arm Pulldown", in: bundle)
        let bio = try SeedTestSupport.biomechanics(for: pulldown, in: bundle)
        let lat = try SeedTestSupport.profile("lats-lower", for: pulldown, in: bundle)

        XCTAssertEqual(pulldown.substitutionGroupId, "lat_isolation_pullover")
        XCTAssertEqual(lat.role, .primary)
        XCTAssertGreaterThanOrEqual(lat.directnessCoefficient, 0.80)
        XCTAssertLessThanOrEqual(bio.gripLimitation, 1.5)
        XCTAssertFalse(SeedTestSupport.profiles(for: pulldown, in: bundle).contains { $0.muscleId.hasPrefix("biceps") })
    }

    func testLegExtensionIsDirectQuadWorkWithRectusFemorisAndModerateKneeStress() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let legExtension = try SeedTestSupport.exercise("Leg Extension", in: bundle)
        let rectus = try SeedTestSupport.profile("rectus-femoris", for: legExtension, in: bundle)
        let bio = try SeedTestSupport.biomechanics(for: legExtension, in: bundle)

        XCTAssertEqual(legExtension.substitutionGroupId, "quad_isolation")
        XCTAssertEqual(rectus.role, .primary)
        XCTAssertGreaterThanOrEqual(rectus.directnessCoefficient, 0.90)
        XCTAssertLessThanOrEqual(bio.fatigueCostSystemic, 2)
        XCTAssertGreaterThanOrEqual(bio.jointStressKnee, 3)
        XCTAssertLessThanOrEqual(bio.jointStressKnee, 5)
    }

    func testHackSquatIsQuadPrimaryWithLengthenedStimulusAndLowerLumbarFatigueThanBackSquat() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let hackSquat = try SeedTestSupport.exercise("Hack Squat", in: bundle)
        let backSquat = try SeedTestSupport.exercise("Back Squat", in: bundle)
        let hackBio = try SeedTestSupport.biomechanics(for: hackSquat, in: bundle)
        let squatBio = try SeedTestSupport.biomechanics(for: backSquat, in: bundle)
        let quad = try SeedTestSupport.profile("vastus-lateralis", for: hackSquat, in: bundle)
        let glute = try SeedTestSupport.profile("glute-max", for: hackSquat, in: bundle)

        XCTAssertEqual(hackSquat.substitutionGroupId, "quad_compound")
        XCTAssertEqual(quad.role, .primary)
        XCTAssertEqual(glute.role, .secondary)
        XCTAssertGreaterThanOrEqual(quad.lengthenedStimulusCoefficient, 0.75)
        XCTAssertLessThan(hackBio.lowerBackFatigue, squatBio.lowerBackFatigue)
    }
}
