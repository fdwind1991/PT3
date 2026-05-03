import XCTest
@testable import PT3Core
import PT3TestingSupport

final class PT3CoreTests: XCTestCase {
    func testEffectiveSetCalculationWeightsRIRAndQuality() throws {
        let seed = PT3Fixtures.seed
        let exercise = try XCTUnwrap(seed.exercisesByID[ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press")])
        let map = try XCTUnwrap(seed.muscleMapsByExerciseID[exercise.id]?.first { $0.muscleId == MuscleID.upperChest })
        let calculator = EffectiveSetCalculator()

        let hardSet = WorkoutSet(
            workoutExerciseId: "we-1",
            setNumber: 1,
            setType: .working,
            loadKg: 40,
            reps: 9,
            rir: 1,
            techniqueScore: 9,
            romQualityScore: 9
        )
        let easySet = WorkoutSet(
            workoutExerciseId: "we-1",
            setNumber: 2,
            setType: .working,
            loadKg: 40,
            reps: 9,
            rir: 5,
            techniqueScore: 9,
            romQualityScore: 9
        )
        let warmup = WorkoutSet(
            workoutExerciseId: "we-1",
            setNumber: 0,
            setType: .warmup,
            loadKg: 20,
            reps: 8,
            rir: 6
        )

        let hardScore = calculator.score(set: hardSet, exercise: exercise, muscleMap: map)
        let easyScore = calculator.score(set: easySet, exercise: exercise, muscleMap: map)
        let warmupScore = calculator.score(set: warmup, exercise: exercise, muscleMap: map)

        XCTAssertGreaterThan(hardScore.effectiveSetScore, easyScore.effectiveSetScore)
        XCTAssertLessThan(warmupScore.effectiveSetScore, 0.1)
        XCTAssertGreaterThan(hardScore.lengthenedSetScore, hardScore.shortenedSetScore)
    }

    func testMuscleVolumeDistributionUsesContributionNotJustTonnage() throws {
        let seed = PT3Fixtures.seed
        let exerciseID = ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press")
        let session = makeSingleExerciseSession(exerciseID: exerciseID, sets: 3, rir: 2)
        let result = MuscleAnalyticsService().calculate(
            userId: PT3Fixtures.advancedLifter.id,
            sessions: [session],
            exercisesByID: seed.exercisesByID,
            muscleMapsByExerciseID: seed.muscleMapsByExerciseID,
            muscles: seed.muscles,
            dateRange: Date.distantPast...Date.distantFuture
        )

        let upperChest = try XCTUnwrap(result.snapshots.first { $0.muscleId == MuscleID.upperChest })
        let triceps = try XCTUnwrap(result.snapshots.first { $0.muscleId == MuscleID.tricepsLateralHead })

        XCTAssertGreaterThan(upperChest.effectiveSets, triceps.effectiveSets)
        XCTAssertGreaterThan(upperChest.lengthenedSets, 0)
    }

    func testReadinessCombinesSignalsAndDoesNotUseHRVAlone() {
        let engine = RecoveryEngine()
        let low = engine.calculateReadiness(
            metric: PT3Fixtures.lowReadinessMetric,
            baseline: RecoveryBaseline(hrvSDNN: 56, restingHeartRate: 51)
        )
        let high = engine.calculateReadiness(
            metric: PT3Fixtures.highReadinessMetric,
            baseline: RecoveryBaseline(hrvSDNN: 56, restingHeartRate: 51)
        )

        XCTAssertLessThan(low.score, 60)
        XCTAssertGreaterThan(high.score, low.score)
        XCTAssertGreaterThan(low.contributors.count, 4)
    }

    func testPlateauDetectionRequiresMultipleReliableExposures() throws {
        let seed = PT3Fixtures.seed
        let detector = PlateauDetector()
        let events = detector.detectPlateaus(
            userId: PT3Fixtures.advancedLifter.id,
            sessions: PT3Fixtures.plateauCaseSessions(),
            exercisesByID: seed.exercisesByID,
            minExposures: 4
        )

        XCTAssertEqual(events.count, 1)
        XCTAssertGreaterThan(events[0].confidence, 0.6)
    }

    func testAdaptiveCoachGeneratesVolumeSubstitutionAndDeloadRecommendations() throws {
        let seed = PT3Fixtures.seed
        let readiness = RecoveryEngine().calculateReadiness(
            metric: PT3Fixtures.lowReadinessMetric,
            baseline: RecoveryBaseline(hrvSDNN: 56, restingHeartRate: 51)
        )
        let excessiveSnapshot = MuscleAnalyticsSnapshot(
            userId: PT3Fixtures.advancedLifter.id,
            dateRangeStart: Date.distantPast,
            dateRangeEnd: Date(),
            muscleId: MuscleID.upperChest,
            directSets: 24,
            indirectSets: 4,
            effectiveSets: 22,
            lengthenedSets: 14,
            shortenedSets: 3,
            volumeLoad: 18_000,
            averageRIR: 1.4,
            fatigueScore: 80,
            recoveryDebt: 120,
            targetSetRangeMin: 10,
            targetSetRangeMax: 18,
            status: .excessive
        )
        let plateau = PlateauEvent(
            userId: PT3Fixtures.advancedLifter.id,
            exerciseId: ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press"),
            muscleId: MuscleID.upperChest,
            reason: "test plateau",
            confidence: 0.8,
            recommendationType: .exerciseSubstitution
        )

        let recommendations = AdaptiveCoachService().recommendations(for: AdaptiveCoachInput(
            userId: PT3Fixtures.advancedLifter.id,
            readiness: readiness,
            analytics: [excessiveSnapshot],
            plateauEvents: [plateau],
            exercisesByID: seed.exercisesByID,
            allExercises: seed.exercises
        ))

        XCTAssertTrue(recommendations.contains { $0.type == .deload || $0.type == .lightDay })
        XCTAssertTrue(recommendations.contains { $0.type == .volumeAdjustment })
    }

    func testRestTimerLogicExtendsHeavyCompoundsAndShortensIsolation() throws {
        let seed = PT3Fixtures.seed
        let squat = try XCTUnwrap(seed.exercisesByID[ExerciseSeedData.exerciseID(for: "Back Squat")])
        let lateralRaise = try XCTUnwrap(seed.exercisesByID[ExerciseSeedData.exerciseID(for: "Cable Lateral Raise")])
        let service = RestTimerService()

        let heavy = service.recommendation(for: RestTimerInput(
            exercise: squat,
            setType: .topSet,
            targetRepRange: 5...8,
            lastRPE: 9.5,
            readinessScore: 48
        ))
        let isolation = service.recommendation(for: RestTimerInput(
            exercise: lateralRaise,
            setType: .working,
            targetRepRange: 12...20,
            lastRPE: 8,
            readinessScore: 80
        ))

        XCTAssertGreaterThanOrEqual(heavy.seconds, 240)
        XCTAssertLessThanOrEqual(isolation.seconds, 90)
    }

    func testSyncConflictResolutionMergesSetsWithoutDroppingOfflineWatchData() {
        let local = makeSingleExerciseSession(exerciseID: ExerciseSeedData.exerciseID(for: "Cable Lateral Raise"), sets: 2, rir: 1)
        var remote = makeSingleExerciseSession(exerciseID: ExerciseSeedData.exerciseID(for: "Cable Lateral Raise"), sets: 1, rir: 2)
        remote.syncMetadata.updatedAt = Date.distantFuture

        let resolved = SyncConflictResolver().resolveWorkoutSession(local: local, remote: remote)
        XCTAssertEqual(resolved.exercises.first?.actualSets.count, 2)
    }

    func testExerciseSubstitutionMatchingPrefersBiomechanicallyLogicalAlternatives() throws {
        let seed = PT3Fixtures.seed
        let current = try XCTUnwrap(seed.exercisesByID[ExerciseSeedData.exerciseID(for: "Barbell Bench Press")])
        let service = ExerciseSubstitutionService()

        let candidate = try XCTUnwrap(service.bestCandidate(for: SubstitutionRequest(
            currentExercise: current,
            availableExercises: seed.exercises,
            targetMuscleId: MuscleID.midPec,
            avoidHighJointStress: true,
            preferLowerFatigue: true,
            availableEquipment: [.machine, .cable, .dumbbell, .smithMachine]
        )))

        XCTAssertTrue(candidate.exercise.primaryMuscles.contains(MuscleID.midPec))
        XCTAssertLessThanOrEqual(candidate.exercise.fatigueCost, current.fatigueCost)
    }

    private func makeSingleExerciseSession(exerciseID: EntityID, sets: Int, rir: Double) -> WorkoutSession {
        let sessionID = UUID().uuidString
        let workoutExerciseID = UUID().uuidString
        let workoutSets = (1...sets).map { setNumber in
            WorkoutSet(
                id: "set-\(setNumber)",
                workoutExerciseId: workoutExerciseID,
                setNumber: setNumber,
                setType: .working,
                loadKg: 100,
                reps: 8,
                rir: rir,
                rpe: 10 - rir,
                painScore: 1,
                techniqueScore: 9,
                romQualityScore: 9
            )
        }
        return WorkoutSession(
            id: sessionID,
            userId: PT3Fixtures.advancedLifter.id,
            dayType: .pushA,
            startedAt: Date(),
            readinessScore: 75,
            exercises: [
                WorkoutExercise(
                    id: workoutExerciseID,
                    sessionId: sessionID,
                    exerciseId: exerciseID,
                    order: 1,
                    targetSets: sets,
                    targetRepRangeMin: 6,
                    targetRepRangeMax: 10,
                    targetRIR: rir,
                    actualSets: workoutSets
                )
            ]
        )
    }
}
