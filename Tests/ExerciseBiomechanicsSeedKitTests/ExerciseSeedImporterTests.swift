import XCTest
@testable import ExerciseBiomechanicsSeedKit

final class ExerciseSeedImporterTests: XCTestCase {
    func testBundledSeedLoadsAtMinimumCoverage() throws {
        let result = try ExerciseSeedImporter().loadBundledSeed()

        XCTAssertGreaterThanOrEqual(result.bundle.exercises.count, 250)
        XCTAssertEqual(result.validationReport.errors, [])
        XCTAssertGreaterThanOrEqual(result.bundle.muscles.count, 45)
        XCTAssertGreaterThan(result.bundle.substitutionGroups.count, 30)
        XCTAssertEqual(result.qualityReport.totalExerciseCount, result.bundle.exercises.count)
    }

    func testCoreMappingProducesPT3CoreRecords() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let bench = try SeedTestSupport.exercise("Barbell Bench Press", in: bundle)
        let biomechanics = try SeedTestSupport.biomechanics(for: bench, in: bundle)
        let coreExercise = bench.makeCoreExercise(biomechanics: biomechanics)
        let midPecProfile = try SeedTestSupport.profile("mid-pec", for: bench, in: bundle)
        let muscleMap = midPecProfile.makeCoreExerciseMuscleMap()

        XCTAssertEqual(coreExercise.id, bench.id)
        XCTAssertEqual(coreExercise.substitutionGroupId, "mid_chest_press")
        XCTAssertEqual(muscleMap.exerciseId, bench.id)
        XCTAssertEqual(muscleMap.muscleId, "mid-pec")
    }
}
