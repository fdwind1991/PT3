import XCTest
import PT3Core
@testable import HypertrophyScienceKit

final class NeuromuscularFatigueServiceTests: XCTestCase {
    private let service = NeuromuscularFatigueService()
    private let seed = ExerciseSeedData.makeSeed()

    func testHRVLowAloneDoesNotTriggerDeload() {
        let input = makeInput(hrvTrend: .negative)

        let profile = service.profile(for: input)
        let decision = service.decision(for: input)

        XCTAssertLessThanOrEqual(profile.centralFatigueProxyScore, 45)
        XCTAssertTrue([.low, .normal, .elevated].contains(decision.classification))
        XCTAssertNotEqual(decision.action, .deload)
    }

    func testSingleMusclePerformanceDropIsLocalNotCentral() {
        let input = makeInput(
            performanceDropsAcrossMuscles: [MuscleID.upperChest: 0.08],
            sorenessByMuscle: [MuscleID.upperChest: 8]
        )

        let profile = service.profile(for: input)

        XCTAssertGreaterThan(profile.peripheralFatigueScore, profile.centralFatigueProxyScore)
        XCTAssertLessThanOrEqual(profile.centralFatigueProxyScore, 40)
        XCTAssertTrue(profile.detectedSignals.contains("lokale prestatiedaling"))
    }

    func testMultipleMuscleDropsWithPoorSleepAndHighRPECreatesHighNeuromuscularFatigue() {
        let input = makeInput(
            completedWorkoutsLast7Days: 6,
            highLoadSetsLast7Days: 12,
            compoundSetsLast7Days: 28,
            setsToFailureLast7Days: 7,
            sessionRPEAverage: 8.8,
            sleepTrend: .severelyNegative,
            hrvTrend: .negative,
            restingHeartRateTrend: .negative,
            subjectiveReadiness: 4,
            performanceDropsAcrossMuscles: [
                MuscleID.upperChest: 0.07,
                MuscleID.latsLower: 0.08,
                MuscleID.vastusLateralis: 0.09
            ]
        )

        let decision = service.decision(for: input)
        let profile = service.profile(for: input)

        XCTAssertTrue([.high, .excessive].contains(decision.classification))
        XCTAssertGreaterThanOrEqual(profile.centralFatigueProxyScore, 65)
        XCTAssertTrue(profile.explanation.contains("globale herstelbelasting"))
    }

    func testHighDeadliftRDLSquatVolumeRaisesAxialAndLumbarWithoutAutomaticallyHighCentralProxy() {
        let input = makeInput(
            highLoadSetsLast7Days: 14,
            compoundSetsLast7Days: 20,
            axialLoadedSetsLast7Days: 18,
            heavyHingeSetsLast7Days: 6,
            heavySquatSetsLast7Days: 6,
            sessionRPEAverage: 7,
            subjectiveReadiness: 7
        )

        let profile = service.profile(for: input)

        XCTAssertGreaterThanOrEqual(profile.axialFatigueScore, 65)
        XCTAssertGreaterThanOrEqual(profile.lumbarFatigueScore, 65)
        XCTAssertLessThan(profile.centralFatigueProxyScore, 65)
    }

    func testRIRZeroDeadliftCostsMuchMoreThanRIRZeroCableCurl() throws {
        let deadlift = try exercise("Conventional Deadlift")
        let cableCurl = try exercise("Cable Curl")

        let deadliftCost = service.failureCostMultiplier(exercise: deadlift, rir: 0)
        let cableCurlCost = service.failureCostMultiplier(exercise: cableCurl, rir: 0)

        XCTAssertGreaterThan(deadliftCost, cableCurlCost * 2)
    }

    func testLowReadinessReplacesHighNeuralDemandExerciseWithLowerSystemicAlternative() throws {
        let squat = try exercise("Back Squat")
        let input = makeInput(
            completedWorkoutsLast7Days: 6,
            highLoadSetsLast7Days: 14,
            compoundSetsLast7Days: 28,
            setsToFailureLast7Days: 8,
            axialLoadedSetsLast7Days: 14,
            heavySquatSetsLast7Days: 5,
            sessionRPEAverage: 9,
            sleepTrend: .negative,
            hrvTrend: .negative,
            restingHeartRateTrend: .negative,
            subjectiveReadiness: 3,
            performanceDropsAcrossMuscles: [
                MuscleID.vastusLateralis: 0.08,
                MuscleID.latsLower: 0.08
            ]
        )

        let swaps = service.recommendedSubstitutions(
            for: [squat.id],
            targetMusclesByExerciseId: [squat.id: MuscleID.vastusLateralis],
            input: input,
            exercisesById: seed.exercisesByID
        )

        XCTAssertEqual(swaps.first?.replacementExerciseId, ExerciseSeedData.exerciseID(for: "Hack Squat"))
        XCTAssertTrue(swaps.first?.reason.contains("lagere systemische belasting") == true)
    }

    func testUnderdosedMuscleWithHighSystemicFatigueDoesNotAddVolumeAndSeeksBetterStimulusToFatigue() throws {
        let row = try exercise("Barbell Row")
        let input = makeInput(
            completedWorkoutsLast7Days: 6,
            highLoadSetsLast7Days: 14,
            compoundSetsLast7Days: 30,
            setsToFailureLast7Days: 7,
            axialLoadedSetsLast7Days: 12,
            sessionRPEAverage: 8.7,
            sleepTrend: .negative,
            hrvTrend: .negative,
            restingHeartRateTrend: .negative,
            subjectiveReadiness: 4,
            performanceDropsAcrossMuscles: [
                MuscleID.latsLower: 0.07,
                MuscleID.vastusLateralis: 0.06
            ]
        )

        let swaps = service.recommendedSubstitutions(
            for: [row.id],
            targetMusclesByExerciseId: [row.id: MuscleID.latsLower],
            input: input,
            muscleStatuses: [MuscleID.latsLower: .underdosed],
            exercisesById: seed.exercisesByID
        )

        XCTAssertEqual(swaps.first?.replacementExerciseId, ExerciseSeedData.exerciseID(for: "Chest-Supported Dumbbell Row"))
        XCTAssertTrue(swaps.first?.reason.contains("voeg geen volume toe") == true)
    }

    func testHighLocalHamstringFatigueReplacesRDLWithoutFullBodyDeload() throws {
        let rdl = try exercise("Romanian Deadlift")
        let input = makeInput(
            subjectiveReadiness: 7,
            performanceDropsAcrossMuscles: [MuscleID.bicepsFemoris: 0.09],
            sorenessByMuscle: [MuscleID.bicepsFemoris: 8]
        )

        let decision = service.decision(for: input)
        let swaps = service.recommendedSubstitutions(
            for: [rdl.id],
            targetMusclesByExerciseId: [rdl.id: MuscleID.bicepsFemoris],
            input: input,
            exercisesById: seed.exercisesByID
        )

        XCTAssertNotEqual(decision.action, NeuromuscularFatigueAction.deload)
        XCTAssertEqual(swaps.first?.replacementExerciseId, ExerciseSeedData.exerciseID(for: "Seated Leg Curl"))
        XCTAssertEqual(swaps.first?.avoidsFullBodyDeload, true)
    }

    private func makeInput(
        completedWorkoutsLast7Days: Int = 4,
        completedWorkoutsLast14Days: Int = 8,
        highLoadSetsLast7Days: Int = 0,
        compoundSetsLast7Days: Int = 0,
        setsToFailureLast7Days: Int = 0,
        axialLoadedSetsLast7Days: Int = 0,
        heavyHingeSetsLast7Days: Int = 0,
        heavySquatSetsLast7Days: Int = 0,
        sessionRPEAverage: Double? = 6.5,
        sleepTrend: FatigueTrendSignal = .neutral,
        hrvTrend: FatigueTrendSignal = .neutral,
        restingHeartRateTrend: FatigueTrendSignal = .neutral,
        subjectiveReadiness: Double? = 7,
        motivationScore: Double? = 7,
        performanceDropsAcrossMuscles: [MuscleId: Double] = [:],
        sorenessByMuscle: [MuscleId: Double] = [:],
        painScores: [String: Double] = [:]
    ) -> NeuromuscularFatigueInput {
        NeuromuscularFatigueInput(
            completedWorkoutsLast7Days: completedWorkoutsLast7Days,
            completedWorkoutsLast14Days: completedWorkoutsLast14Days,
            highLoadSetsLast7Days: highLoadSetsLast7Days,
            compoundSetsLast7Days: compoundSetsLast7Days,
            setsToFailureLast7Days: setsToFailureLast7Days,
            axialLoadedSetsLast7Days: axialLoadedSetsLast7Days,
            heavyHingeSetsLast7Days: heavyHingeSetsLast7Days,
            heavySquatSetsLast7Days: heavySquatSetsLast7Days,
            sessionRPEAverage: sessionRPEAverage,
            sleepTrend: sleepTrend,
            hrvTrend: hrvTrend,
            restingHeartRateTrend: restingHeartRateTrend,
            subjectiveReadiness: subjectiveReadiness,
            motivationScore: motivationScore,
            performanceDropsAcrossMuscles: performanceDropsAcrossMuscles,
            sorenessByMuscle: sorenessByMuscle,
            painScores: painScores
        )
    }

    private func exercise(_ canonicalName: String) throws -> PT3Core.Exercise {
        let id = ExerciseSeedData.exerciseID(for: canonicalName)
        return try XCTUnwrap(seed.exercisesByID[id], "Missing \(canonicalName)")
    }
}
