import XCTest
import PT3Core
@testable import ExerciseBiomechanicsSeedKit

final class ExerciseBiomechanicsRegressionTests: XCTestCase {
    func testBenchPressIsChestPrimaryWithFractionalTricepsAndAnteriorDelt() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let bench = try SeedTestSupport.exercise("Barbell Bench Press", in: bundle)
        let profiles = SeedTestSupport.profiles(for: bench, in: bundle)

        XCTAssertEqual(bench.substitutionGroupId, "mid_chest_press")
        XCTAssertTrue(bench.primaryMuscles.contains("mid-pec"))
        XCTAssertEqual(try SeedTestSupport.profile("mid-pec", for: bench, in: bundle).role, .primary)

        let triceps = try SeedTestSupport.profile("triceps-lateral-head", for: bench, in: bundle)
        let anteriorDelt = try SeedTestSupport.profile("anterior-delt", for: bench, in: bundle)
        XCTAssertEqual(triceps.role, .secondary)
        XCTAssertEqual(anteriorDelt.role, .secondary)
        XCTAssertLessThan(triceps.directnessCoefficient, 0.50)
        XCTAssertFalse(profiles.contains { $0.muscleId.hasPrefix("triceps") && $0.role == .primary })
    }

    func testInclineDumbbellPressHasUpperChestBiasAndHigherStabilityDemandThanMachine() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let inclineDB = try SeedTestSupport.exercise("Incline Dumbbell Press", in: bundle)
        let inclineMachine = try SeedTestSupport.exercise("Incline Machine Press", in: bundle)
        let dbBio = try SeedTestSupport.biomechanics(for: inclineDB, in: bundle)
        let machineBio = try SeedTestSupport.biomechanics(for: inclineMachine, in: bundle)
        let upperProfile = try SeedTestSupport.profile("upper-chest-clavicular-pec", for: inclineDB, in: bundle)

        XCTAssertEqual(inclineDB.substitutionGroupId, "upper_chest_press")
        XCTAssertEqual(inclineMachine.substitutionGroupId, "upper_chest_press")
        XCTAssertEqual(upperProfile.role, .primary)
        XCTAssertGreaterThanOrEqual(upperProfile.contributionCoefficient, 0.70)
        XCTAssertTrue(inclineDB.secondaryMuscles.contains("anterior-delt"))
        XCTAssertTrue(inclineDB.secondaryMuscles.contains("triceps-lateral-head"))
        XCTAssertGreaterThan(dbBio.stabilityDemand, machineBio.stabilityDemand)
    }

    func testCableLateralRaiseIsDirectSideDeltWithLowSystemicFatigue() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let cableRaise = try SeedTestSupport.exercise("Cable Lateral Raise", in: bundle)
        let lateral = try SeedTestSupport.profile("lateral-delt", for: cableRaise, in: bundle)
        let traps = try SeedTestSupport.profile("upper-traps", for: cableRaise, in: bundle)
        let bio = try SeedTestSupport.biomechanics(for: cableRaise, in: bundle)

        XCTAssertEqual(cableRaise.substitutionGroupId, "lateral_delt_isolation")
        XCTAssertEqual(lateral.role, .primary)
        XCTAssertGreaterThanOrEqual(lateral.directnessCoefficient, 0.90)
        XCTAssertLessThanOrEqual(traps.contributionCoefficient, 0.10)
        XCTAssertLessThanOrEqual(bio.fatigueCostSystemic, 1.5)
    }

    func testRomanianDeadliftAndSeatedLegCurlAreNotEquivalent() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let rdl = try SeedTestSupport.exercise("Romanian Deadlift", in: bundle)
        let seatedCurl = try SeedTestSupport.exercise("Seated Leg Curl", in: bundle)
        let rdlBio = try SeedTestSupport.biomechanics(for: rdl, in: bundle)
        let curlBio = try SeedTestSupport.biomechanics(for: seatedCurl, in: bundle)
        let rdlHamstring = try SeedTestSupport.profile("biceps-femoris", for: rdl, in: bundle)
        let curlHamstring = try SeedTestSupport.profile("semitendinosus", for: seatedCurl, in: bundle)

        XCTAssertEqual(rdl.substitutionGroupId, "hamstring_hinge")
        XCTAssertEqual(seatedCurl.substitutionGroupId, "hamstring_curl")
        XCTAssertGreaterThanOrEqual(rdlHamstring.lengthenedStimulusCoefficient, 0.85)
        XCTAssertGreaterThanOrEqual(curlHamstring.lengthenedStimulusCoefficient, 0.80)
        XCTAssertGreaterThan(rdlBio.fatigueCostSystemic, curlBio.fatigueCostSystemic)
        XCTAssertGreaterThanOrEqual(rdlBio.lowerBackFatigue, 7)
        XCTAssertGreaterThanOrEqual(rdlBio.neuralDemand, 7)
        XCTAssertGreaterThanOrEqual(rdlBio.axialFatigueCost, 7)
        XCTAssertTrue(rdlBio.avoidWhenNeuromuscularFatigueHigh)
        XCTAssertTrue(curlBio.preferredWhenNeuromuscularFatigueHigh)
    }

    func testHipThrustIsShortenedGluteBiasedWithLowerAxialFatigue() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let hipThrust = try SeedTestSupport.exercise("Hip Thrust", in: bundle)
        let rdl = try SeedTestSupport.exercise("Romanian Deadlift", in: bundle)
        let squat = try SeedTestSupport.exercise("Back Squat", in: bundle)
        let hipBio = try SeedTestSupport.biomechanics(for: hipThrust, in: bundle)
        let rdlBio = try SeedTestSupport.biomechanics(for: rdl, in: bundle)
        let squatBio = try SeedTestSupport.biomechanics(for: squat, in: bundle)
        let gluteProfile = try SeedTestSupport.profile("glute-max", for: hipThrust, in: bundle)
        let hipHamstring = try SeedTestSupport.profile("biceps-femoris", for: hipThrust, in: bundle)
        let rdlHamstring = try SeedTestSupport.profile("biceps-femoris", for: rdl, in: bundle)

        XCTAssertEqual(gluteProfile.role, .primary)
        XCTAssertEqual(hipBio.hardestPosition, .lockout)
        XCTAssertEqual(hipBio.muscleLengthBias, .shortened)
        XCTAssertLessThan(hipHamstring.contributionCoefficient, rdlHamstring.contributionCoefficient)
        XCTAssertLessThan(hipBio.axialLoading, squatBio.axialLoading)
        XCTAssertLessThan(hipBio.axialLoading, rdlBio.axialLoading)
    }
}
