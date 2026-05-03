import XCTest
import PT3Core
@testable import HypertrophyScienceKit

final class HypertrophyScienceKitTests: XCTestCase {
    private let seed = HypertrophyScienceMockData.seed
    private let resistanceService = ResistanceProfileService()
    private let scoringService = StimulusScoringService()
    private let volumeService = MuscleVolumeService()
    private let readinessService = RecoveryReadinessService()
    private let plateauService = PlateauDetectionService()
    private let substitutionService = HypertrophyScienceKit.ExerciseSubstitutionService()
    private let mesocycleService = MesocycleAdjustmentService()

    func testStimulusWarmupCountsAlmostNothing() throws {
        let output = try scoreSingle(
            exerciseName: "Incline Dumbbell Bench Press",
            muscleId: MuscleID.upperChest,
            setType: .warmup,
            rir: 6,
            isWarmup: true
        )

        XCTAssertLessThan(output.effectiveSetScore, 0.01)
        XCTAssertLessThan(output.fractionalSetEquivalent, 0.01)
    }

    func testStimulusRIR1CountsMoreThanRIR5() throws {
        let hard = try scoreSingle(exerciseName: "Incline Dumbbell Bench Press", muscleId: MuscleID.upperChest, rir: 1)
        let easy = try scoreSingle(exerciseName: "Incline Dumbbell Bench Press", muscleId: MuscleID.upperChest, rir: 5)

        XCTAssertGreaterThan(hard.effectiveSetScore, easy.effectiveSetScore)
        XCTAssertGreaterThan(hard.localFatigueScore, easy.localFatigueScore)
    }

    func testStimulusPainLowersStimulusAndFlagsJointStress() throws {
        let noPain = try scoreSingle(exerciseName: "EZ-Bar Skull Crusher", muscleId: MuscleID.tricepsLongHead, rir: 1, pain: 0)
        let pain = try scoreSingle(exerciseName: "EZ-Bar Skull Crusher", muscleId: MuscleID.tricepsLongHead, rir: 1, pain: 7)

        XCTAssertLessThan(pain.effectiveSetScore, noPain.effectiveSetScore)
        XCTAssertTrue(pain.limitingFactorFlags.contains(.jointStress))
        XCTAssertGreaterThan(pain.jointStressScore, 0)
    }

    func testStimulusIndirectSetsAreFractional() throws {
        let triceps = try scoreSingle(exerciseName: "Barbell Bench Press", muscleId: MuscleID.tricepsLateralHead, rir: 2)

        XCTAssertEqual(triceps.directSetEquivalent, 0, accuracy: 0.0001)
        XCTAssertGreaterThan(triceps.fractionalSetEquivalent, 0.05)
        XCTAssertLessThan(triceps.fractionalSetEquivalent, 0.7)
    }

    func testStimulusLengthenedScoreDoesNotBlindlyIncreaseTotalScore() throws {
        let exerciseId = ExerciseSeedData.exerciseID(for: "Cable Curl")
        let lowLengthened = ExerciseStimulusProfile(
            exerciseId: exerciseId,
            muscleId: MuscleID.bicepsLongHead,
            role: .primary,
            contributionCoefficient: 0.85,
            directnessCoefficient: 0.95,
            lengthenedStimulusCoefficient: 0.10,
            shortenedStimulusCoefficient: 0.80,
            fatigueCostLocal: 2,
            fatigueCostSystemic: 1
        )
        let highLengthened = ExerciseStimulusProfile(
            exerciseId: exerciseId,
            muscleId: MuscleID.bicepsLongHead,
            role: .primary,
            contributionCoefficient: 0.85,
            directnessCoefficient: 0.95,
            lengthenedStimulusCoefficient: 0.90,
            shortenedStimulusCoefficient: 0.10,
            fatigueCostLocal: 2,
            fatigueCostSystemic: 1
        )
        let input = SetStimulusInput(
            exerciseId: exerciseId,
            muscleId: MuscleID.bicepsLongHead,
            setType: .working,
            loadKg: 30,
            reps: 10,
            rir: 2,
            rpe: 8,
            romQualityScore: 0.95,
            techniqueScore: 0.95,
            painScore: 0,
            restSeconds: 90
        )

        let low = scoringService.score(input: input, stimulusProfile: lowLengthened, biomechanics: nil)
        let high = scoringService.score(input: input, stimulusProfile: highLengthened, biomechanics: nil)

        XCTAssertEqual(low.effectiveSetScore, high.effectiveSetScore, accuracy: 0.0001)
        XCTAssertGreaterThan(high.lengthenedEffectiveSetScore, low.lengthenedEffectiveSetScore)
    }

    func testMuscleVolumeBenchPressCountsChestDirectAndTricepsFrontDeltFractional() throws {
        let sets = repeatedScoredSets(exerciseName: "Barbell Bench Press", count: 3, rir: 2)
        let report = weeklyReport(scoredSets: sets)
        let chest = try XCTUnwrap(report.summary(for: MuscleID.midPec))
        let triceps = try XCTUnwrap(report.summary(for: MuscleID.tricepsLateralHead))
        let frontDelt = try XCTUnwrap(report.summary(for: MuscleID.anteriorDelt))

        XCTAssertGreaterThan(chest.directSets, 0)
        XCTAssertEqual(triceps.directSets, 0, accuracy: 0.0001)
        XCTAssertGreaterThan(triceps.indirectSets, 0)
        XCTAssertGreaterThan(frontDelt.indirectSets, 0)
        XCTAssertGreaterThan(chest.effectiveSets, triceps.effectiveSets)
    }

    func testMuscleVolumeSquatCountsQuadsGlutesAdductorsFractionally() throws {
        let sets = repeatedScoredSets(exerciseName: "Back Squat", count: 3, rir: 2)
        let report = weeklyReport(scoredSets: sets)
        let quad = try XCTUnwrap(report.summary(for: MuscleID.vastusLateralis))
        let glute = try XCTUnwrap(report.summary(for: MuscleID.gluteMax))
        let adductors = try XCTUnwrap(report.summary(for: MuscleID.adductors))

        XCTAssertGreaterThan(quad.effectiveSets, 0)
        XCTAssertGreaterThan(glute.fractionalSets, 0)
        XCTAssertGreaterThan(adductors.fractionalSets, 0)
        XCTAssertGreaterThan(quad.effectiveSets, glute.effectiveSets)
    }

    func testMuscleVolumeCableLateralRaiseCountsSideDeltDirectAndTrapsMinimal() throws {
        let sets = repeatedScoredSets(exerciseName: "Cable Lateral Raise", count: 4, rir: 1)
        let report = weeklyReport(scoredSets: sets)
        let sideDelt = try XCTUnwrap(report.summary(for: MuscleID.lateralDelt))
        let traps = try XCTUnwrap(report.summary(for: MuscleID.upperTraps))

        XCTAssertGreaterThan(sideDelt.directSets, 0)
        XCTAssertLessThan(traps.fractionalSets, sideDelt.fractionalSets * 0.35)
    }

    func testMuscleVolumeWeeklyTargetStatus() throws {
        let underdosed = weeklyReport(scoredSets: HypertrophyScienceMockData.sideDeltUnderdosedSets())
        let high = weeklyReport(scoredSets: HypertrophyScienceMockData.upperChestRecoveryLimitedSets())

        XCTAssertEqual(underdosed.summary(for: MuscleID.lateralDelt)?.status, .underdosed)
        let upperChestStatus = high.summary(for: MuscleID.upperChest)?.status
        XCTAssertTrue(upperChestStatus == .high || upperChestStatus == .excessive || upperChestStatus == .recoveryLimited)
    }

    func testReadinessHRVLowAloneGivesCautionNoDeload() {
        let decision = readinessService.calculateDecision(context: HypertrophyScienceMockData.hrvLowOnlyContext)

        XCTAssertEqual(decision.classification, .caution)
        XCTAssertGreaterThan(decision.volumeModifier, 0.75)
        XCTAssertFalse(decision.blockingSignals.contains("slaapduur laag"))
    }

    func testReadinessMultiplePoorSignalsGivesLowOrDeload() {
        let decision = readinessService.calculateDecision(context: HypertrophyScienceMockData.lowReadinessWeek)

        XCTAssertTrue(decision.classification == .low || decision.classification == .deloadRecommended)
        XCTAssertLessThanOrEqual(decision.volumeModifier, 0.7)
        XCTAssertLessThan(decision.failureExposureModifier, 0.5)
    }

    func testReadinessEnergyDeficitLowersMRV() {
        let high = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let deficit = readinessService.calculateDecision(context: HypertrophyScienceMockData.lowReadinessWeek)

        XCTAssertLessThan(deficit.adjustedMaximumRecoverableSetMultiplier, high.adjustedMaximumRecoverableSetMultiplier)
    }

    func testHighReadinessDoesNotAutomaticallyAddVolumeUnlessMuscleUnderdosed() {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let productiveSets = repeatedScoredSets(exerciseName: "Cable Lateral Raise", count: 20, rir: 2)
        let report = weeklyReport(scoredSets: productiveSets, readiness: readiness)
        let plan = mesocycleService.adjustmentPlan(weekNumber: 2, volumeReport: report, readiness: readiness)

        XCTAssertFalse(plan.adjustments.contains { $0.type == .addSets && $0.muscleId == MuscleID.lateralDelt })
    }

    func testPlateauOneBadSessionIsNotPlateau() {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let report = weeklyReport(scoredSets: repeatedScoredSets(exerciseName: "Incline Dumbbell Bench Press", count: 6, rir: 2), readiness: readiness)
        let exposures = HypertrophyScienceMockData.exposureSeries(
            exerciseName: "Incline Dumbbell Bench Press",
            muscleIds: [MuscleID.upperChest],
            loadKg: 40,
            reps: [7],
            e1RM: [49],
            rir: [2]
        )

        let plateau = plateauService.detectExercisePlateau(
            exerciseId: ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press"),
            targetMuscle: MuscleID.upperChest,
            exposures: exposures,
            volumeReport: report,
            recoveryContext: HypertrophyScienceMockData.highReadinessWeek,
            readiness: readiness
        )

        XCTAssertNil(plateau)
    }

    func testPlateauFourExposuresWithoutProgressDetectsPlateau() throws {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let report = weeklyReport(scoredSets: repeatedScoredSets(exerciseName: "Incline Dumbbell Bench Press", count: 10, rir: 2), readiness: readiness)

        let plateau = try XCTUnwrap(plateauService.detectExercisePlateau(
            exerciseId: ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press"),
            targetMuscle: MuscleID.upperChest,
            exposures: HypertrophyScienceMockData.upperChestPlateauExposures(),
            volumeReport: report,
            recoveryContext: HypertrophyScienceMockData.highReadinessWeek,
            readiness: readiness
        ))

        XCTAssertGreaterThanOrEqual(plateau.exposuresWithoutProgress, 4)
        XCTAssertGreaterThan(plateau.confidence, 0.6)
    }

    func testPlateauHighVolumePoorRecoveryIsRecoveryLimited() throws {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.lowReadinessWeek)
        let report = weeklyReport(scoredSets: HypertrophyScienceMockData.upperChestRecoveryLimitedSets(), readiness: readiness)

        let plateau = try XCTUnwrap(plateauService.detectExercisePlateau(
            exerciseId: ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press"),
            targetMuscle: MuscleID.upperChest,
            exposures: HypertrophyScienceMockData.upperChestPlateauExposures(),
            volumeReport: report,
            recoveryContext: HypertrophyScienceMockData.lowReadinessWeek,
            readiness: readiness
        ))

        XCTAssertEqual(plateau.likelyCause, .recoveryLimited)
    }

    func testPlateauLowVolumeGoodRecoveryIsUnderdosed() throws {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let report = weeklyReport(scoredSets: repeatedScoredSets(exerciseName: "Incline Dumbbell Bench Press", count: 2, rir: 2), readiness: readiness)

        let plateau = try XCTUnwrap(plateauService.detectExercisePlateau(
            exerciseId: ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press"),
            targetMuscle: MuscleID.upperChest,
            exposures: HypertrophyScienceMockData.upperChestPlateauExposures(),
            volumeReport: report,
            recoveryContext: HypertrophyScienceMockData.highReadinessWeek,
            readiness: readiness
        ))

        XCTAssertEqual(plateau.likelyCause, .underdosed)
    }

    func testExerciseSubstitutionStaysWithinSameTargetMuscle() throws {
        let request = substitutionRequest(
            current: "Incline Dumbbell Bench Press",
            target: MuscleID.upperChest,
            preferMachine: true
        )
        let candidate = try XCTUnwrap(bestSubstitution(request))
        let profiles = HypertrophyScienceMockData.stimulusProfilesByExerciseId()[candidate.exerciseId] ?? []

        XCTAssertTrue(profiles.contains { $0.muscleId == MuscleID.upperChest && $0.role == .primary })
    }

    func testExerciseSubstitutionChoosesLowerJointStressWithPain() throws {
        let request = substitutionRequest(
            current: "Guillotine Press",
            target: MuscleID.upperChest,
            preferLowerJointStress: true,
            injuryConstraints: ["shoulder"]
        )
        let candidate = try XCTUnwrap(bestSubstitution(request))
        let bios = HypertrophyScienceMockData.biomechanicsByExerciseId()
        let current = try XCTUnwrap(bios[ExerciseSeedData.exerciseID(for: "Guillotine Press")])
        let next = try XCTUnwrap(bios[candidate.exerciseId])

        XCTAssertLessThan(next.maxJointStress, current.maxJointStress)
    }

    func testExerciseSubstitutionChoosesLengthenedBiasedWhenLengthenedStimulusLow() throws {
        let request = substitutionRequest(
            current: "Cable Pullover",
            target: MuscleID.latsLower,
            preferLengthened: true
        )
        let candidate = try XCTUnwrap(bestSubstitution(request))
        let bio = try XCTUnwrap(HypertrophyScienceMockData.biomechanicsByExerciseId()[candidate.exerciseId])

        XCTAssertTrue(ResistanceProfileService().isLengthenedBiased(bio))
    }

    func testExerciseSubstitutionChoosesMachineCableWhenStabilityLimiter() throws {
        let request = substitutionRequest(
            current: "Incline Dumbbell Bench Press",
            target: MuscleID.upperChest,
            preferMachine: true
        )
        let candidate = try XCTUnwrap(bestSubstitution(request))
        let exercise = try XCTUnwrap(HypertrophyScienceMockData.exercisesById[candidate.exerciseId])

        XCTAssertTrue(exercise.equipment.contains(.machine) || exercise.equipment.contains(.smithMachine) || exercise.equipment.contains(.cable))
    }

    func testMesocycleAddsSetsForUnderdosedGoodRecovery() {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let report = weeklyReport(scoredSets: HypertrophyScienceMockData.sideDeltUnderdosedSets(), readiness: readiness)
        let plan = mesocycleService.adjustmentPlan(weekNumber: 2, volumeReport: report, readiness: readiness)

        XCTAssertTrue(plan.adjustments.contains { $0.type == .addSets && $0.muscleId == MuscleID.lateralDelt })
    }

    func testMesocycleReducesSetsForExcessivePoorPerformance() {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.lowReadinessWeek)
        let report = weeklyReport(scoredSets: HypertrophyScienceMockData.quadRecoveryLimitedSets(), readiness: readiness)
        let plan = mesocycleService.adjustmentPlan(weekNumber: 4, volumeReport: report, readiness: readiness)

        XCTAssertTrue(plan.adjustments.contains { $0.type == .removeSets && ($0.muscleId == MuscleID.vastusLateralis || $0.muscleId == MuscleID.rectusFemoris) })
    }

    func testMesocycleRedistributesVolumeWhenPerSessionCapExceeded() {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.highReadinessWeek)
        let sameDaySets = (0..<18).flatMap { _ in
            HypertrophyScienceMockData.scoredSet(exerciseName: "Cable Lateral Raise", rir: 1, date: Date())
        }
        let report = weeklyReport(scoredSets: sameDaySets, readiness: readiness)
        let plan = mesocycleService.adjustmentPlan(weekNumber: 3, volumeReport: report, readiness: readiness)

        XCTAssertTrue(plan.adjustments.contains { $0.type == .redistributeVolume && $0.muscleId == MuscleID.lateralDelt })
    }

    func testMesocyclePreventsAdvancedMethodsAtLowReadiness() throws {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.lowReadinessWeek)
        let report = weeklyReport(scoredSets: HypertrophyScienceMockData.sideDeltUnderdosedSets(), readiness: readiness)
        let summary = try XCTUnwrap(report.summary(for: MuscleID.lateralDelt))

        XCTAssertFalse(mesocycleService.advancedMethodsAllowed(readiness: readiness, summary: summary, painScore: 0, techniqueScore: 0.95))
    }

    func testCoachEngineProducesExplainableRecommendationAndAdjustedPlan() async throws {
        let readiness = readinessService.calculateDecision(context: HypertrophyScienceMockData.lowReadinessWeek)
        let scoredSets = HypertrophyScienceMockData.upperChestRecoveryLimitedSets()
        let report = weeklyReport(scoredSets: scoredSets, readiness: readiness)
        XCTAssertNotNil(report.summary(for: MuscleID.upperChest))

        let input = HypertrophyCoachEngineInput(
            userId: HypertrophyScienceMockData.advancedNaturalBodybuilder.id,
            recoveryContext: HypertrophyScienceMockData.lowReadinessWeek,
            scoredSets: scoredSets,
            performanceExposures: HypertrophyScienceMockData.upperChestPlateauExposures(),
            weekStart: Date.distantPast,
            weekEnd: Date.distantFuture,
            currentPlan: PPLABTemplateGenerator().makeDefaultPlan(request: ProgramTemplateRequest(userId: HypertrophyScienceMockData.advancedNaturalBodybuilder.id)),
            exercisesById: HypertrophyScienceMockData.exercisesById,
            muscleMapsByExerciseId: HypertrophyScienceMockData.muscleMapsByExerciseId
        )

        let output = await HypertrophyCoachEngine().analyze(input: input)

        XCTAssertFalse(output.recommendations.isEmpty)
        XCTAssertTrue(output.recommendations.allSatisfy { !$0.shortExplanation.isEmpty && !$0.detectedSignals.isEmpty })
        XCTAssertNotNil(output.adjustedPlan)
    }

    private func scoreSingle(
        exerciseName: String,
        muscleId: MuscleId,
        setType: HypertrophySetType = .working,
        rir: Double,
        pain: Double = 0,
        isWarmup: Bool = false
    ) throws -> SetStimulusOutput {
        let exercise = try XCTUnwrap(seed.exercisesByID[ExerciseSeedData.exerciseID(for: exerciseName)])
        let bio = resistanceService.biomechanics(for: exercise)
        let profiles = resistanceService.stimulusProfiles(for: exercise, muscleMaps: seed.muscleMapsByExerciseID[exercise.id] ?? [])
        let profile = try XCTUnwrap(profiles.first { $0.muscleId == muscleId })
        let input = SetStimulusInput(
            exerciseId: exercise.id,
            muscleId: muscleId,
            setType: setType,
            loadKg: 80,
            reps: 10,
            rir: rir,
            rpe: 10 - rir,
            romQualityScore: 0.95,
            techniqueScore: 0.95,
            painScore: pain,
            isWarmup: isWarmup,
            restSeconds: 120
        )
        return scoringService.score(input: input, stimulusProfile: profile, biomechanics: bio)
    }

    private func repeatedScoredSets(exerciseName: String, count: Int, rir: Double) -> [ScoredSetStimulus] {
        (0..<count).flatMap { index in
            HypertrophyScienceMockData.scoredSet(
                exerciseName: exerciseName,
                rir: rir,
                date: Calendar.current.date(byAdding: .hour, value: index, to: Date()) ?? Date()
            )
        }
    }

    private func weeklyReport(scoredSets: [ScoredSetStimulus], readiness: ReadinessDecision? = nil) -> WeeklyMuscleVolumeReport {
        volumeService.calculateWeeklyVolume(
            scoredSets: scoredSets,
            weekStart: Date.distantPast,
            weekEnd: Date.distantFuture,
            recoveryDecision: readiness
        )
    }

    private func substitutionRequest(
        current: String,
        target: MuscleId,
        preferLengthened: Bool = false,
        preferLowerJointStress: Bool = false,
        preferMachine: Bool = false,
        injuryConstraints: [String] = []
    ) -> ExerciseSubstitutionRequest {
        ExerciseSubstitutionRequest(
            currentExerciseId: ExerciseSeedData.exerciseID(for: current),
            targetMuscleId: target,
            candidateExerciseIds: Array(HypertrophyScienceMockData.exercisesById.keys),
            availableEquipment: [.barbell, .dumbbell, .machine, .cable, .smithMachine, .bodyweight],
            injuryConstraints: injuryConstraints,
            currentBiomechanics: HypertrophyScienceMockData.biomechanicsByExerciseId()[ExerciseSeedData.exerciseID(for: current)],
            preferLengthenedStimulus: preferLengthened,
            preferLowerJointStress: preferLowerJointStress,
            preferLowerStabilityDemand: preferMachine
        )
    }

    private func bestSubstitution(_ request: ExerciseSubstitutionRequest) -> ExerciseSubstitutionCandidate? {
        substitutionService.bestCandidate(
            request: request,
            exercisesById: HypertrophyScienceMockData.exercisesById,
            biomechanicsByExerciseId: HypertrophyScienceMockData.biomechanicsByExerciseId(),
            stimulusProfilesByExerciseId: HypertrophyScienceMockData.stimulusProfilesByExerciseId()
        )
    }
}
