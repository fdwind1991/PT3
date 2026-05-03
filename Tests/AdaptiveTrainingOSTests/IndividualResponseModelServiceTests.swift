import XCTest
import PT3Core
import HypertrophyScienceKit
@testable import AdaptiveTrainingOS

final class IndividualResponseModelServiceTests: XCTestCase {
    func testDoesNotDrawConclusionsBelowMinimumDataThreshold() {
        let profile = IndividualResponseModelService().estimateExerciseProfile(
            userId: AdaptiveTrainingOSTestSupport.userId,
            exerciseId: "incline-dumbbell-press",
            muscleId: MuscleID.upperChest,
            observations: [
                ExerciseResponseObservation(e1RMChangePercent: 1, repsAtLoadChange: 1, rirReliability: 0.8, stimulusScore: 75, sorenessCost: 4, jointPain: 1, fatigueCost: 5)
            ]
        )

        XCTAssertEqual(profile.keepRotateOrRemove, .insufficientData)
        XCTAssertLessThan(profile.confidence, 0.5)
    }

    func testLearnsProductiveVolumePerMuscle() {
        let observations = (0..<5).map { index -> MuscleResponseObservation in
            let offset = Double(-index * 7 * 86_400)
            let weekStart = AdaptiveTrainingOSTestSupport.date.addingTimeInterval(offset)
            let sets = 13 + Double(index % 2)
            return MuscleResponseObservation(
                weekStart: weekStart,
                effectiveSets: sets,
                frequency: 2,
                lengthenedStimulusRatio: 0.42,
                failureExposure: 12,
                performanceTrend: .improving,
                sorenessAverage: 4,
                recoveryTimeHours: 60,
                systemicFatigueScore: 35
            )
        }

        let profile = IndividualResponseModelService().estimateMuscleProfile(
            userId: AdaptiveTrainingOSTestSupport.userId,
            muscleId: MuscleID.latsUpper,
            observations: observations
        )

        XCTAssertGreaterThan(profile.averageProductiveVolume, 12)
        XCTAssertGreaterThan(profile.confidence, 0.7)
        XCTAssertEqual(profile.bestFrequency, 2)
    }

    func testMarksExerciseRotateSoonWithPlateauAndHighFatigue() {
        let observations = (0..<5).map { _ in
            ExerciseResponseObservation(
                e1RMChangePercent: 0,
                repsAtLoadChange: 0,
                rirReliability: 0.75,
                stimulusScore: 58,
                sorenessCost: 7,
                jointPain: 3,
                fatigueCost: 8
            )
        }

        let profile = IndividualResponseModelService().estimateExerciseProfile(
            userId: AdaptiveTrainingOSTestSupport.userId,
            exerciseId: "barbell-row",
            muscleId: MuscleID.rhomboids,
            observations: observations
        )

        XCTAssertEqual(profile.keepRotateOrRemove, .rotateSoon)
        XCTAssertGreaterThan(profile.plateauRisk, 0.65)
    }

    func testMarksExerciseKeepWithProgressionLowPainAndGoodStimulus() {
        let observations = (0..<5).map { _ in
            ExerciseResponseObservation(
                e1RMChangePercent: 1.2,
                repsAtLoadChange: 1,
                rirReliability: 0.85,
                stimulusScore: 78,
                sorenessCost: 4,
                jointPain: 1,
                pumpScore: 8,
                techniqueScore: 8,
                fatigueCost: 4.5
            )
        }

        let profile = IndividualResponseModelService().estimateExerciseProfile(
            userId: AdaptiveTrainingOSTestSupport.userId,
            exerciseId: "cable-lateral-raise",
            muscleId: MuscleID.lateralDelt,
            observations: observations
        )

        XCTAssertEqual(profile.keepRotateOrRemove, .keep)
        XCTAssertEqual(profile.performanceTrend, .improving)
        XCTAssertLessThan(profile.plateauRisk, 0.4)
    }

    func testLowersConfidenceWhenRIRDataIsInconsistent() {
        let consistent = (0..<5).map { _ in
            ExerciseResponseObservation(e1RMChangePercent: 0.6, repsAtLoadChange: 0.5, rirReliability: 0.85, stimulusScore: 70, sorenessCost: 4, jointPain: 1, fatigueCost: 5)
        }
        let inconsistent = (0..<5).map { _ in
            ExerciseResponseObservation(e1RMChangePercent: 0.6, repsAtLoadChange: 0.5, rirReliability: 0.3, stimulusScore: 70, sorenessCost: 4, jointPain: 1, fatigueCost: 5)
        }

        let service = IndividualResponseModelService()
        let consistentProfile = service.estimateExerciseProfile(userId: AdaptiveTrainingOSTestSupport.userId, exerciseId: "bench", muscleId: MuscleID.midPec, observations: consistent)
        let inconsistentProfile = service.estimateExerciseProfile(userId: AdaptiveTrainingOSTestSupport.userId, exerciseId: "bench", muscleId: MuscleID.midPec, observations: inconsistent)

        XCTAssertLessThan(inconsistentProfile.confidence, consistentProfile.confidence)
    }
}
