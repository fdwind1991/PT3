import XCTest
@testable import PersonalizedLearningKit
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

final class PersonalizedLearningKitTests: XCTestCase {
    private let userId = "user-advanced-natural"
    private let chest = "upper_chest"
    private let quads = "quads"
    private let hamstrings = "hamstrings"

    func testLearningDataPipelineMakesSnapshotWithoutHealthKitPermission() async {
        let source = LearningSourceData(
            userId: userId,
            nutritionContext: NutritionContextFeatureVector(energyPhase: .maintenance, proteinAdherence: .unknown, confidence: 0.3),
            adherence: AdherenceFeatureVector(plannedSessions7d: 6, completedSessions7d: 6, modifiedSessions7d: 0, skippedSessions7d: 0, acceptedRecommendations28d: 2, dismissedRecommendations28d: 1, adherenceScore: 0.9)
        )

        let result = await LearningDataPipelineService().process(source: source, privacySettings: PersonalizationPrivacySettings())

        XCTAssertNotNil(result.snapshot)
        XCTAssertEqual(result.snapshot?.cardioFeatures.cardioStatus, .unknown)
        XCTAssertEqual(result.snapshot?.featureSchemaVersion, PersonalizedLearningConfiguration.standard.versions.featureSchemaVersion)
    }

    func testLearningDataPipelineDoesNotLeakRawHealthKitSamplesToLogs() async {
        let source = LearningSourceData(
            userId: userId,
            nutritionContext: NutritionContextFeatureVector(energyPhase: .unknown, proteinAdherence: .unknown, confidence: 0.1),
            adherence: AdherenceFeatureVector(plannedSessions7d: 0, completedSessions7d: 0, modifiedSessions7d: 0, skippedSessions7d: 0, acceptedRecommendations28d: 0, dismissedRecommendations28d: 0, adherenceScore: 0.5)
        )

        let result = await LearningDataPipelineService().process(source: source, privacySettings: PersonalizationPrivacySettings())

        XCTAssertFalse(result.sanitizedLogMessages.joined(separator: " ").lowercased().contains("raw sample"))
        XCTAssertTrue(result.sanitizedLogMessages.joined(separator: " ").contains("Raw HealthKit samples are excluded"))
    }

    func testLearningDataPipelineFailsSafelyWhenLocalLearningDisabled() async {
        let source = LearningSourceData(
            userId: userId,
            nutritionContext: NutritionContextFeatureVector(energyPhase: .unknown, proteinAdherence: .unknown, confidence: 0.1),
            adherence: AdherenceFeatureVector(plannedSessions7d: 0, completedSessions7d: 0, modifiedSessions7d: 0, skippedSessions7d: 0, acceptedRecommendations28d: 0, dismissedRecommendations28d: 0, adherenceScore: 0.5)
        )

        let result = await LearningDataPipelineService().process(
            source: source,
            privacySettings: PersonalizationPrivacySettings(localLearningEnabled: false)
        )

        XCTAssertNil(result.snapshot)
        XCTAssertTrue(result.failedSafely)
    }

    func testOutcomeLabelingLabelsProgressionByRepsAndLoad() {
        let label = OutcomeLabelingService().label(from: OutcomeLabelInput(
            userId: userId,
            baselineE1RM: 100,
            followUpE1RM: 103,
            baselineRepsAtLoad: 8,
            followUpRepsAtLoad: 10,
            baselineRIR: 2,
            followUpRIR: 2,
            soreness24To72h: 4,
            painScore: 0,
            adherenceOutcome: .completed
        ))

        XCTAssertEqual(label.performanceOutcome, .improved)
        XCTAssertGreaterThan(label.compositeRewardScore, 20)
    }

    func testOutcomeLabelingLabelsExcessiveFatigueWithSorenessAndPerformanceDrop() {
        let label = OutcomeLabelingService().label(from: OutcomeLabelInput(
            userId: userId,
            baselineE1RM: 100,
            followUpE1RM: 94,
            withinSessionPerformanceDrop: 0.2,
            soreness24To72h: 9,
            sorenessDurationHours: 96,
            painScore: 1,
            sessionRPE: 9
        ))

        XCTAssertEqual(label.performanceOutcome, .declined)
        XCTAssertEqual(label.fatigueOutcome, .excessive)
        XCTAssertLessThan(label.compositeRewardScore, 0)
    }

    func testOutcomeLabelingPunishesPainEvenWhenPerformanceImproves() {
        let label = OutcomeLabelingService().label(from: OutcomeLabelInput(
            userId: userId,
            baselineE1RM: 100,
            followUpE1RM: 104,
            painScore: 7,
            adherenceOutcome: .completed
        ))

        XCTAssertEqual(label.performanceOutcome, .improved)
        XCTAssertEqual(label.painOutcome, .severe)
        XCTAssertLessThan(label.compositeRewardScore, 15)
    }

    func testOutcomeLabelingRequiresSequenceDataForCardioInterference() {
        let label = OutcomeLabelingService().label(from: OutcomeLabelInput(
            userId: userId,
            baselineE1RM: 100,
            followUpE1RM: 100,
            cardioSequenceCount: 1,
            lowerBodyPerformanceDropAfterCardio: 0.2,
            legHeavinessScore: 8
        ))

        XCTAssertEqual(label.cardioInterferenceOutcome, .unknown)
    }

    func testMuscleResponseRaisesTargetWithLowVolumeGoodRecoveryPlateau() {
        let prior = PersonalizedMuscleModelState(userId: userId, muscleId: chest, estimatedMAVMin: 12, estimatedMAVMax: 16, estimatedMRV: 18)
        let observations = repeatedMuscleObservations(
            muscleId: chest,
            count: 4,
            effectiveSets: 8,
            outcome: .declined,
            plateauRisk: 0.75,
            soreness: 3,
            recoveryDebt: 25
        )

        let state = MuscleResponseModelService().update(prior: prior, observations: observations, weeksOfData: 4)

        XCTAssertGreaterThan(state.estimatedMAVMin, prior.estimatedMAVMin)
        XCTAssertGreaterThan(state.confidence, 0.25)
    }

    func testMuscleResponseLowersMRVWithHighVolumePoorRecoveryAndPerformanceLoss() {
        let prior = PersonalizedMuscleModelState(userId: userId, muscleId: quads, estimatedMAVMin: 12, estimatedMAVMax: 18, estimatedMRV: 22)
        let observations = repeatedMuscleObservations(
            muscleId: quads,
            count: 5,
            effectiveSets: 20,
            outcome: .declined,
            plateauRisk: 0.65,
            soreness: 8,
            recoveryDebt: 82
        )

        let state = MuscleResponseModelService().update(prior: prior, observations: observations, weeksOfData: 6)

        XCTAssertLessThan(state.estimatedMRV, prior.estimatedMRV)
        XCTAssertGreaterThan(state.localFatigueSensitivity, prior.localFatigueSensitivity)
    }

    func testMuscleResponseDoesNotRaiseVolumeWhenLowVolumeAlreadyProgresses() {
        let prior = PersonalizedMuscleModelState(userId: userId, muscleId: chest, estimatedMAVMin: 12, estimatedMAVMax: 16, estimatedMRV: 18)
        let observations = repeatedMuscleObservations(
            muscleId: chest,
            count: 4,
            effectiveSets: 8,
            outcome: .improved,
            plateauRisk: 0.1,
            soreness: 3,
            recoveryDebt: 20
        )

        let state = MuscleResponseModelService().update(prior: prior, observations: observations, weeksOfData: 4)

        XCTAssertEqual(state.estimatedMAVMin, prior.estimatedMAVMin, accuracy: 0.001)
    }

    func testExerciseResponseKeepRotateRemoveRules() {
        let service = ExerciseResponseModelService()
        let prior = PersonalizedExerciseModelState(userId: userId, exerciseId: "incline_machine_press", muscleId: chest)

        let keep = service.update(prior: prior, observations: repeatedExerciseObservations(count: 5, progression: 0.04, plateauRisk: 0.1, fatigue: 4, pain: 1, adherence: 0.9, stimulus: 75))
        let rotate = service.update(prior: prior, observations: repeatedExerciseObservations(count: 5, progression: -0.01, plateauRisk: 0.8, fatigue: 8, pain: 2, adherence: 0.8, stimulus: 60))
        let remove = service.update(prior: prior, observations: repeatedExerciseObservations(count: 5, progression: 0.03, plateauRisk: 0.1, fatigue: 4, pain: 6, adherence: 0.8, stimulus: 70))
        let insufficient = service.update(prior: prior, observations: repeatedExerciseObservations(count: 3, progression: 0.03, plateauRisk: 0.1, fatigue: 4, pain: 1, adherence: 0.8, stimulus: 70))

        XCTAssertEqual(keep.keepRotateRemove, .keep)
        XCTAssertEqual(rotate.keepRotateRemove, .rotateSoon)
        XCTAssertEqual(remove.keepRotateRemove, .remove)
        XCTAssertEqual(insufficient.keepRotateRemove, .insufficientData)
    }

    func testRecoveryResponseDoesNotAggressivelyWeightHRVAlone() {
        let prior = PersonalizedRecoveryModelState(userId: userId, hrvSensitivity: 0.5)
        let observations = [
            RecoveryLearningObservation(hrvLow: true, performanceDeclined: false),
            RecoveryLearningObservation(hrvLow: true, performanceDeclined: false)
        ]

        let state = RecoveryResponseModelService().update(prior: prior, observations: observations)

        XCTAssertLessThan(state.hrvSensitivity, prior.hrvSensitivity)
    }

    func testRecoveryResponseLearnsCombinedSignalsAndRecoveryWalk() {
        let prior = PersonalizedRecoveryModelState(userId: userId, hrvSensitivity: 0.3, sleepSensitivity: 0.4)
        let observations = [
            RecoveryLearningObservation(hrvLow: true, rhrHigh: true, poorSleep: true, performanceDeclined: true),
            RecoveryLearningObservation(hrvLow: false, performanceDeclined: false, actionType: .addRecoveryWalk, nextReadinessImproved: true)
        ]

        let state = RecoveryResponseModelService().update(prior: prior, observations: observations)

        XCTAssertGreaterThan(state.hrvSensitivity, prior.hrvSensitivity)
        XCTAssertGreaterThan(state.sleepSensitivity, prior.sleepSensitivity)
        XCTAssertGreaterThan(state.recoveryWalkResponsiveness, prior.recoveryWalkResponsiveness)
    }

    func testCardioResponseRewardsWalkingAndFlagsCyclingInterference() {
        let prior = PersonalizedCardioModelState(userId: userId)
        let observations = [
            CardioLearningObservation(cardioType: .walk, durationMinutes: 35, intensityZone: 2, readinessImprovedNextDay: true, lowerBodyPerformanceDrop: 0, sequenceCount: 3),
            CardioLearningObservation(cardioType: .cycling, durationMinutes: 45, intensityZone: 2, readinessImprovedNextDay: false, lowerBodyPerformanceDrop: 0.12, sequenceCount: 3),
            CardioLearningObservation(cardioType: .cycling, durationMinutes: 45, intensityZone: 2, readinessImprovedNextDay: false, lowerBodyPerformanceDrop: 0.1, sequenceCount: 3)
        ]

        let state = CardioResponseModelService().update(prior: prior, observations: observations)

        XCTAssertGreaterThan(state.walkingDoseResponse, prior.walkingDoseResponse)
        XCTAssertGreaterThan(state.cardioInterferenceSensitivity, prior.cardioInterferenceSensitivity)
    }

    func testCardioResponseStaysLowConfidenceWithOneBadSession() {
        let prior = PersonalizedCardioModelState(userId: userId)
        let state = CardioResponseModelService().update(
            prior: prior,
            observations: [CardioLearningObservation(cardioType: .cycling, durationMinutes: 45, intensityZone: 2, readinessImprovedNextDay: false, lowerBodyPerformanceDrop: 0.2, sequenceCount: 1)]
        )

        XCTAssertLessThan(state.confidence, 0.3)
        XCTAssertEqual(state.cardioInterferenceSensitivity, prior.cardioInterferenceSensitivity, accuracy: 0.001)
    }

    func testBanditChoosesOnlyGuardrailApprovedAndLearnsHigherReward() {
        let service = TrainingActionBanditService()
        let maintain = TrainingActionCandidate(userId: userId, actionType: .maintainVolume, expectedReward: 8, expectedRisk: 5, modelConfidence: 0.7, reason: "safe")
        let add = TrainingActionCandidate(userId: userId, actionType: .addVolume, expectedReward: 20, expectedRisk: 10, modelConfidence: 0.8, reason: "underdosed", proposedSetDelta: 1)
        let blocked = TrainingActionCandidate(userId: userId, actionType: .addVolume, expectedReward: 40, expectedRisk: 20, modelConfidence: 0.8, reason: "too much", proposedSetDelta: 5)
        let states = [
            ContextualBanditState(userId: userId, actionType: .maintainVolume, contextClusterId: "highReadiness_underTarget", posteriorMeanReward: 5, timesSelected: 8, confidence: 0.7),
            ContextualBanditState(userId: userId, actionType: .addVolume, contextClusterId: "highReadiness_underTarget", posteriorMeanReward: 28, timesSelected: 8, confidence: 0.7)
        ]

        let selected = service.selectAction(
            candidates: [maintain, add, blocked],
            states: states,
            contextClusterId: "highReadiness_underTarget",
            guardrailContext: GuardrailEvaluationContext(currentWeeklyVolume: 12, estimatedMRV: 14, modelConfidence: 0.8)
        )

        XCTAssertEqual(selected?.actionType, .addVolume)
        XCTAssertEqual(selected?.proposedSetDelta, 1)
    }

    func testBanditDoesNotExploreWithHighPainOrDeloadRecommended() {
        let service = TrainingActionBanditService()
        let action = TrainingActionCandidate(userId: userId, actionType: .addVolume, expectedReward: 30, expectedRisk: 10, modelConfidence: 0.8, reason: "risky", proposedSetDelta: 1)

        let selectedHighPain = service.selectAction(
            candidates: [action],
            states: [],
            contextClusterId: "pain",
            guardrailContext: GuardrailEvaluationContext(currentWeeklyVolume: 8, estimatedMRV: 16, painScore: 6, modelConfidence: 0.8)
        )
        let selectedDeload = service.selectAction(
            candidates: [action],
            states: [],
            contextClusterId: "deload",
            guardrailContext: GuardrailEvaluationContext(currentWeeklyVolume: 8, estimatedMRV: 16, modelConfidence: 0.8, readinessClassification: .deloadRecommended)
        )

        XCTAssertNil(selectedHighPain)
        XCTAssertNotNil(selectedDeload)
    }

    func testGuardrailsBlockVolumeAboveMRVAndRIRZeroDeadliftAndHRVOnlyDeload() {
        let service = SafePolicyGuardrailService()
        let volume = TrainingActionCandidate(userId: userId, actionType: .addVolume, expectedReward: 20, expectedRisk: 10, modelConfidence: 0.8, reason: "add", proposedSetDelta: 3)
        let failureDeadlift = TrainingActionCandidate(userId: userId, actionType: .adjustRIR, targetExerciseId: "conventional_deadlift", expectedReward: 30, expectedRisk: 50, modelConfidence: 0.8, reason: "PR", proposedRIR: 0)
        let deload = TrainingActionCandidate(userId: userId, actionType: .deload, expectedReward: 10, expectedRisk: 5, modelConfidence: 0.8, reason: "low HRV")

        XCTAssertEqual(service.evaluate(volume, context: GuardrailEvaluationContext(currentWeeklyVolume: 17, estimatedMRV: 18)).decision, .blocked)
        XCTAssertEqual(service.evaluate(failureDeadlift, context: GuardrailEvaluationContext(exerciseName: "Conventional Deadlift")).decision, .blocked)
        XCTAssertEqual(service.evaluate(deload, context: GuardrailEvaluationContext(hrvOnlySignal: true)).decision, .blocked)
    }

    func testGuardrailsDowngradeHIITWithHighLowerBodyFatigueAndBlockLowConfidenceAggressivePersonalization() {
        let service = SafePolicyGuardrailService()
        let intervals = TrainingActionCandidate(userId: userId, actionType: .addCardioBase, expectedReward: 20, expectedRisk: 40, modelConfidence: 0.8, reason: "cardio", proposedCardioType: .intervals)
        let lowConfidenceAdd = TrainingActionCandidate(userId: userId, actionType: .addVolume, expectedReward: 20, expectedRisk: 10, modelConfidence: 0.2, reason: "uncertain", proposedSetDelta: 1)

        let downgraded = service.evaluate(intervals, context: GuardrailEvaluationContext(lowerBodyFatigue: 80, modelConfidence: 0.8))
        let lowConfidence = service.evaluate(lowConfidenceAdd, context: GuardrailEvaluationContext(currentWeeklyVolume: 8, estimatedMRV: 18, dataThresholdMet: false, modelConfidence: 0.2))

        XCTAssertEqual(downgraded.decision, .downgraded)
        XCTAssertEqual(downgraded.replacementAction?.proposedCardioType, .recoveryWalk)
        XCTAssertEqual(lowConfidence.decision, .downgraded)
        XCTAssertEqual(lowConfidence.replacementAction?.actionType, .maintainVolume)
    }

    func testModelConfidenceRespondsToDataMissingnessAndRIRReliability() {
        let service = ModelConfidenceService()
        let high = service.confidence(for: ModelConfidenceInput(dataPoints: 24, minimumDataPoints: 4, outcomeConsistency: 0.9, missingDataRatio: 0, rirReliability: .reliable, healthKitAvailability: 0.8, adherenceScore: 0.95, measurementQuality: 0.9))
        let low = service.confidence(for: ModelConfidenceInput(dataPoints: 2, minimumDataPoints: 4, outcomeConsistency: 0.4, missingDataRatio: 0.6, rirReliability: .unreliable, healthKitAvailability: 0.2, adherenceScore: 0.5, measurementQuality: 0.5))

        XCTAssertGreaterThan(high.score, low.score)
        XCTAssertEqual(low.band, .low)
    }

    func testRIRReliabilityWeightsUnreliableInputLower() {
        let reliable = RIRReliabilityService().evaluate(RIRReliabilityInput(predictedReps: [10, 9, 8, 8], actualReps: [10, 9, 8, 9], failureExposureCalibrationCount: 2))
        let unreliable = RIRReliabilityService().evaluate(RIRReliabilityInput(predictedReps: [10, 10, 10, 10], actualReps: [6, 15, 7, 14], rpeRIRMismatchAverage: 4, repeatedLoadVariation: 0.4, unexplainedPerformanceVariation: 0.5))

        XCTAssertEqual(reliable.classification, .reliable)
        XCTAssertEqual(unreliable.classification, .unreliable)
        XCTAssertLessThan(unreliable.suggestedRIRWeight, reliable.suggestedRIRWeight)
    }

    func testCoreMLFallbackSchemaMismatchAndRollback() {
        let snapshot = makeSnapshot(schemaVersion: "learning-features-v1")
        let fallback = OnDeviceModelTrainingService().predictFatigueRisk(features: snapshot, privacySettings: PersonalizationPrivacySettings(allowOnDeviceCoreMLUpdates: true))
        let mismatched = OnDeviceModelTrainingService(
            model: CoreMLPersonalizationAdapter(metadata: CoreMLModelMetadata(modelType: "fatigue", modelVersion: "1", featureSchemaVersion: "other"))
        ).predictFatigueRisk(features: snapshot, privacySettings: PersonalizationPrivacySettings(allowOnDeviceCoreMLUpdates: true))
        let rollback = OnDeviceModelTrainingService(
            model: CoreMLPersonalizationAdapter(metadata: CoreMLModelMetadata(modelType: "fatigue", modelVersion: "1", featureSchemaVersion: "learning-features-v1", rollbackAvailable: true))
        ).rollback()

        guard case .success(let fallbackPrediction) = fallback else { return XCTFail("Expected fallback success") }
        XCTAssertEqual(fallbackPrediction.label, "interpretableFallback")
        guard case .failure(.schemaMismatch) = mismatched else { return XCTFail("Expected schema mismatch") }
        guard case .success(let metadata) = rollback else { return XCTFail("Expected rollback success") }
        XCTAssertTrue(metadata.modelVersion.contains("rollback"))
    }

    func testPrivacyConsentDefaultsAndHealthDerivedSharing() {
        let service = PrivacyConsentService()
        let defaults = service.defaultSettings()
        let cloud = service.setCloudSync(true, settings: defaults)
        let sharing = service.setAnonymousSharing(trainingPatterns: true, healthDerivedSignals: true, settings: cloud)
        let reset = service.resetPersonalization()

        XCTAssertTrue(defaults.localLearningEnabled)
        XCTAssertFalse(defaults.cloudSyncPersonalizationEnabled)
        XCTAssertTrue(sharing.shareAnonymousTrainingPatternsEnabled)
        XCTAssertTrue(sharing.shareHealthDerivedSignalsEnabled)
        XCTAssertTrue(reset.removedModelState)
    }

    func testRecommendationPersonalizationExplainsPatternsAndGuardrails() {
        let action = TrainingActionCandidate(userId: userId, actionType: .swapExercise, targetExerciseId: "incline_dumbbell_press", expectedReward: 18, expectedRisk: 12, modelConfidence: 0.7, reason: "fatigue heavy")
        let snapshot = makeSnapshot()
        let muscle = PersonalizedMuscleModelState(userId: userId, muscleId: chest, estimatedMAVMin: 12, estimatedMAVMax: 14, confidence: 0.65)
        let exercise = PersonalizedExerciseModelState(userId: userId, exerciseId: "incline_dumbbell_press", muscleId: chest, personalizedFatigueCost: 8, personalizedJointStressRisk: 2, keepRotateRemove: .rotateSoon, confidence: 0.6)

        let recommendation = RecommendationPersonalizationService().personalize(
            action: action,
            snapshot: snapshot,
            muscleState: muscle,
            exerciseState: exercise,
            guardrailContext: GuardrailEvaluationContext(modelConfidence: 0.7)
        )

        XCTAssertTrue(recommendation.explanation.contains("geen ruwe HealthKit-samples"))
        XCTAssertTrue(recommendation.userCanAccept)
        XCTAssertGreaterThan(recommendation.confidence, 0.5)
    }

    private func repeatedMuscleObservations(
        muscleId: MuscleId,
        count: Int,
        effectiveSets: Double,
        outcome: PerformanceOutcome,
        plateauRisk: Double,
        soreness: Double,
        recoveryDebt: Double
    ) -> [MuscleLearningObservation] {
        (0..<count).map { _ in
            MuscleLearningObservation(
                muscleId: muscleId,
                effectiveSets: effectiveSets,
                frequency: 2,
                performanceOutcome: outcome,
                plateauRisk: plateauRisk,
                sorenessAverage: soreness,
                recoveryDebt: recoveryDebt,
                painAverage: 1,
                recoveryTimeHours: recoveryDebt > 70 ? 96 : 48,
                failureExposure: recoveryDebt > 70 ? 45 : 15,
                lengthenedStimulusRatio: 0.4
            )
        }
    }

    private func repeatedExerciseObservations(
        count: Int,
        progression: Double,
        plateauRisk: Double,
        fatigue: Double,
        pain: Double,
        adherence: Double,
        stimulus: Double
    ) -> [ExerciseLearningObservation] {
        (0..<count).map { _ in
            ExerciseLearningObservation(
                exerciseId: "exercise",
                muscleId: chest,
                progressionRate: progression,
                plateauRisk: plateauRisk,
                fatigueCost: fatigue,
                painAverage: pain,
                adherenceScore: adherence,
                stimulusScore: stimulus
            )
        }
    }

    private func makeSnapshot(schemaVersion: String = PersonalizedLearningConfiguration.standard.versions.featureSchemaVersion) -> LearningFeatureSnapshot {
        LearningFeatureSnapshot(
            userId: userId,
            contextWindow: .last7Days,
            muscleFeatures: [],
            exerciseFeatures: [],
            recoveryFeatures: RecoveryFeatureVector(
                neuromuscularFatigueScore: 20,
                systemicFatigueScore: 20,
                axialFatigueScore: 10,
                recoveryTrend7d: .stable,
                recoveryTrend28d: .stable
            ),
            cardioFeatures: CardioFeatureVector(
                cardioStatus: .adequate,
                aerobicBaseScore: 65,
                weeklyZone1Minutes: 60,
                weeklyZone2Minutes: 90,
                weeklyZone3PlusMinutes: 0,
                cardioLoad7d: 35,
                cardioLoad28d: 120,
                walkingHeartRateTrend: .stable,
                restingHeartRateTrend: .stable,
                vo2MaxTrend: .insufficientData,
                steps7dAverage: 8000,
                interferenceRiskRecent: 0,
                lowerBodyCardioFatigue: 0,
                cardioAdherence: 0.8
            ),
            nutritionContextFeatures: NutritionContextFeatureVector(energyPhase: .maintenance, proteinAdherence: .unknown, confidence: 0.3),
            adherenceFeatures: AdherenceFeatureVector(plannedSessions7d: 6, completedSessions7d: 6, modifiedSessions7d: 0, skippedSessions7d: 0, acceptedRecommendations28d: 1, dismissedRecommendations28d: 0, adherenceScore: 0.9),
            featureSchemaVersion: schemaVersion
        )
    }
}
