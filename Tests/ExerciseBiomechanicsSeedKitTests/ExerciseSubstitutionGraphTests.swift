import XCTest
@testable import ExerciseBiomechanicsSeedKit

final class ExerciseSubstitutionGraphTests: XCTestCase {
    func testEveryExerciseHasSubstitutionGroupMembership() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let graph = ExerciseSubstitutionGraphBuilder().buildGraph(from: bundle)

        XCTAssertEqual(graph.groupIdByExerciseId.count, bundle.exercises.count)
        for exercise in bundle.exercises {
            XCTAssertFalse(exercise.substitutionGroupId.isEmpty)
            XCTAssertNotNil(graph.groupIdByExerciseId[exercise.id])
        }
    }

    func testBenchPressFindsLowerJointStressAndMachineAlternatives() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let builder = ExerciseSubstitutionGraphBuilder()
        let bench = try SeedTestSupport.exercise("Barbell Bench Press", in: bundle)

        let lowerJointStress = builder.lowerJointStressAlternatives(for: bench.id, in: bundle)
        let machineCable = builder.machineCableAlternatives(for: bench.id, in: bundle)

        XCTAssertTrue(lowerJointStress.contains(try SeedTestSupport.exercise("Machine Chest Press", in: bundle).id))
        XCTAssertTrue(machineCable.contains(try SeedTestSupport.exercise("Machine Chest Press", in: bundle).id))
    }

    func testLengthenedAlternativesExistForRelevantMajorGroups() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let builder = ExerciseSubstitutionGraphBuilder()

        let machineChest = try SeedTestSupport.exercise("Machine Chest Press", in: bundle)
        let lateralRaise = try SeedTestSupport.exercise("Dumbbell Lateral Raise", in: bundle)
        let legPress = try SeedTestSupport.exercise("Leg Press", in: bundle)

        XCTAssertFalse(builder.lengthenedBiasedAlternatives(for: machineChest.id, in: bundle).isEmpty)
        XCTAssertFalse(builder.lengthenedBiasedAlternatives(for: lateralRaise.id, in: bundle).isEmpty)
        XCTAssertFalse(builder.lengthenedBiasedAlternatives(for: legPress.id, in: bundle).isEmpty)
    }

    func testMajorMusclesHaveStableMachineOrCableOptionsWhereRealistic() throws {
        let bundle = try SeedTestSupport.loadBundle()
        let checks = [
            "mid_chest_press",
            "upper_chest_press",
            "lat_vertical_pull",
            "mid_back_row",
            "lateral_delt_isolation",
            "triceps_pushdown",
            "biceps_stable",
            "quad_compound",
            "hamstring_curl",
            "glute_thrust_bridge",
            "calf_gastrocnemius",
            "core_flexion"
        ]

        for groupId in checks {
            let group = try XCTUnwrap(bundle.substitutionGroupsByID[groupId], "Missing \(groupId)")
            let hasStableOption = group.exercises.contains { exerciseId in
                bundle.exercisesByID[exerciseId]?.equipment.contains(where: ExerciseSeedNormalizationConfig.defaultAdvancedNaturalBodybuilding.stableEquipment.contains) == true
            }
            XCTAssertTrue(hasStableOption, "\(groupId) should have a realistic machine/cable/stable option")
        }
    }
}
