import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public struct LearningSourceData: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var date: Date
    public var weeklyVolumeReport: WeeklyMuscleVolumeReport?
    public var exerciseFeatures: [ExerciseFeatureVector]
    public var recoveryContext: RecoveryContext?
    public var neuromuscularProfile: NeuromuscularFatigueProfile?
    public var cardioStatus: CardioStatusSnapshot?
    public var nutritionContext: NutritionContextFeatureVector
    public var adherence: AdherenceFeatureVector
    public var profileContext: ProfileLearningContext?
    public var contextWindow: LearningContextWindow

    public init(
        userId: EntityID,
        date: Date = Date(),
        weeklyVolumeReport: WeeklyMuscleVolumeReport? = nil,
        exerciseFeatures: [ExerciseFeatureVector] = [],
        recoveryContext: RecoveryContext? = nil,
        neuromuscularProfile: NeuromuscularFatigueProfile? = nil,
        cardioStatus: CardioStatusSnapshot? = nil,
        nutritionContext: NutritionContextFeatureVector,
        adherence: AdherenceFeatureVector,
        profileContext: ProfileLearningContext? = nil,
        contextWindow: LearningContextWindow = .last7Days
    ) {
        self.userId = userId
        self.date = date
        self.weeklyVolumeReport = weeklyVolumeReport
        self.exerciseFeatures = exerciseFeatures
        self.recoveryContext = recoveryContext
        self.neuromuscularProfile = neuromuscularProfile
        self.cardioStatus = cardioStatus
        self.nutritionContext = nutritionContext
        self.adherence = adherence
        self.profileContext = profileContext
        self.contextWindow = contextWindow
    }
}

public struct LearningPipelineResult: Codable, Equatable, Sendable {
    public var snapshot: LearningFeatureSnapshot?
    public var sanitizedLogMessages: [String]
    public var warnings: [String]
    public var failedSafely: Bool

    public init(snapshot: LearningFeatureSnapshot?, sanitizedLogMessages: [String], warnings: [String] = [], failedSafely: Bool = false) {
        self.snapshot = snapshot
        self.sanitizedLogMessages = sanitizedLogMessages
        self.warnings = warnings
        self.failedSafely = failedSafely
    }
}

public struct OutcomeLabelInput: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var date: Date
    public var linkedActionCandidateId: EntityID?
    public var linkedWorkoutSessionId: EntityID?
    public var outcomeWindow: OutcomeWindow
    public var baselineE1RM: Double?
    public var followUpE1RM: Double?
    public var baselineRepsAtLoad: Double?
    public var followUpRepsAtLoad: Double?
    public var baselineRIR: Double?
    public var followUpRIR: Double?
    public var withinSessionPerformanceDrop: Double
    public var soreness24To72h: Double?
    public var sorenessDurationHours: Double?
    public var painScore: Double?
    public var hrvZScore: Double?
    public var restingHeartRateDelta: Double?
    public var sleepDuration: Double?
    public var subjectiveReadiness: Double?
    public var sessionRPE: Double?
    public var adherenceOutcome: AdherenceOutcome
    public var cardioSequenceCount: Int
    public var lowerBodyPerformanceDropAfterCardio: Double?
    public var legHeavinessScore: Double?
    public var subjectiveOutcomeScore: Double?
    public var hypertrophyNeedFulfillment: Double
    public var ruleViolationPenalty: Double

    public init(
        userId: EntityID,
        date: Date = Date(),
        linkedActionCandidateId: EntityID? = nil,
        linkedWorkoutSessionId: EntityID? = nil,
        outcomeWindow: OutcomeWindow = .nextSession,
        baselineE1RM: Double? = nil,
        followUpE1RM: Double? = nil,
        baselineRepsAtLoad: Double? = nil,
        followUpRepsAtLoad: Double? = nil,
        baselineRIR: Double? = nil,
        followUpRIR: Double? = nil,
        withinSessionPerformanceDrop: Double = 0,
        soreness24To72h: Double? = nil,
        sorenessDurationHours: Double? = nil,
        painScore: Double? = nil,
        hrvZScore: Double? = nil,
        restingHeartRateDelta: Double? = nil,
        sleepDuration: Double? = nil,
        subjectiveReadiness: Double? = nil,
        sessionRPE: Double? = nil,
        adherenceOutcome: AdherenceOutcome = .completed,
        cardioSequenceCount: Int = 0,
        lowerBodyPerformanceDropAfterCardio: Double? = nil,
        legHeavinessScore: Double? = nil,
        subjectiveOutcomeScore: Double? = nil,
        hypertrophyNeedFulfillment: Double = 0,
        ruleViolationPenalty: Double = 0
    ) {
        self.userId = userId
        self.date = date
        self.linkedActionCandidateId = linkedActionCandidateId
        self.linkedWorkoutSessionId = linkedWorkoutSessionId
        self.outcomeWindow = outcomeWindow
        self.baselineE1RM = baselineE1RM
        self.followUpE1RM = followUpE1RM
        self.baselineRepsAtLoad = baselineRepsAtLoad
        self.followUpRepsAtLoad = followUpRepsAtLoad
        self.baselineRIR = baselineRIR
        self.followUpRIR = followUpRIR
        self.withinSessionPerformanceDrop = withinSessionPerformanceDrop.plClamped01()
        self.soreness24To72h = soreness24To72h?.plClamped(to: 0...10)
        self.sorenessDurationHours = sorenessDurationHours
        self.painScore = painScore?.plClamped(to: 0...10)
        self.hrvZScore = hrvZScore
        self.restingHeartRateDelta = restingHeartRateDelta
        self.sleepDuration = sleepDuration
        self.subjectiveReadiness = subjectiveReadiness?.plClamped(to: 0...10)
        self.sessionRPE = sessionRPE?.plClamped(to: 0...10)
        self.adherenceOutcome = adherenceOutcome
        self.cardioSequenceCount = max(0, cardioSequenceCount)
        self.lowerBodyPerformanceDropAfterCardio = lowerBodyPerformanceDropAfterCardio?.plClamped01()
        self.legHeavinessScore = legHeavinessScore?.plClamped(to: 0...10)
        self.subjectiveOutcomeScore = subjectiveOutcomeScore?.plClamped(to: 0...10)
        self.hypertrophyNeedFulfillment = hypertrophyNeedFulfillment.plClamped(to: -20...20)
        self.ruleViolationPenalty = max(0, ruleViolationPenalty)
    }
}

public struct MuscleLearningObservation: Codable, Equatable, Sendable {
    public var muscleId: MuscleId
    public var effectiveSets: Double
    public var frequency: Int
    public var performanceOutcome: PerformanceOutcome
    public var plateauRisk: Double
    public var sorenessAverage: Double
    public var recoveryDebt: Double
    public var painAverage: Double
    public var recoveryTimeHours: Double
    public var failureExposure: Double
    public var lengthenedStimulusRatio: Double

    public init(muscleId: MuscleId, effectiveSets: Double, frequency: Int, performanceOutcome: PerformanceOutcome, plateauRisk: Double, sorenessAverage: Double, recoveryDebt: Double, painAverage: Double = 0, recoveryTimeHours: Double = 72, failureExposure: Double = 0, lengthenedStimulusRatio: Double = 0.35) {
        self.muscleId = muscleId
        self.effectiveSets = max(0, effectiveSets)
        self.frequency = max(0, frequency)
        self.performanceOutcome = performanceOutcome
        self.plateauRisk = plateauRisk.plClamped01()
        self.sorenessAverage = sorenessAverage.plClamped(to: 0...10)
        self.recoveryDebt = recoveryDebt.plClampedScore()
        self.painAverage = painAverage.plClamped(to: 0...10)
        self.recoveryTimeHours = max(0, recoveryTimeHours)
        self.failureExposure = failureExposure.plClampedScore()
        self.lengthenedStimulusRatio = lengthenedStimulusRatio.plClamped01()
    }
}

public struct ExerciseLearningObservation: Codable, Equatable, Sendable {
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var progressionRate: Double
    public var plateauRisk: Double
    public var fatigueCost: Double
    public var painAverage: Double
    public var adherenceScore: Double
    public var stimulusScore: Double
    public var techniqueScore: Double
    public var preferredRepRange: RepRangePreference
    public var preferredRIRRange: ClosedDoubleRange

    public init(exerciseId: EntityID, muscleId: MuscleId, progressionRate: Double, plateauRisk: Double, fatigueCost: Double, painAverage: Double, adherenceScore: Double, stimulusScore: Double, techniqueScore: Double = 0.8, preferredRepRange: RepRangePreference = RepRangePreference(minReps: 8, maxReps: 15, confidence: 0.4), preferredRIRRange: ClosedDoubleRange = ClosedDoubleRange(min: 1, max: 3)) {
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.progressionRate = progressionRate
        self.plateauRisk = plateauRisk.plClamped01()
        self.fatigueCost = fatigueCost.plClamped(to: 0...10)
        self.painAverage = painAverage.plClamped(to: 0...10)
        self.adherenceScore = adherenceScore.plClamped01()
        self.stimulusScore = stimulusScore.plClampedScore()
        self.techniqueScore = techniqueScore.plClamped01()
        self.preferredRepRange = preferredRepRange
        self.preferredRIRRange = preferredRIRRange
    }
}

public struct RecoveryLearningObservation: Codable, Equatable, Sendable {
    public var hrvLow: Bool
    public var rhrHigh: Bool
    public var poorSleep: Bool
    public var highStress: Bool
    public var performanceDeclined: Bool
    public var actionType: TrainingActionType?
    public var nextReadinessImproved: Bool

    public init(hrvLow: Bool, rhrHigh: Bool = false, poorSleep: Bool = false, highStress: Bool = false, performanceDeclined: Bool, actionType: TrainingActionType? = nil, nextReadinessImproved: Bool = false) {
        self.hrvLow = hrvLow
        self.rhrHigh = rhrHigh
        self.poorSleep = poorSleep
        self.highStress = highStress
        self.performanceDeclined = performanceDeclined
        self.actionType = actionType
        self.nextReadinessImproved = nextReadinessImproved
    }
}

public struct CardioLearningObservation: Codable, Equatable, Sendable {
    public var cardioType: CardioPrescriptionType
    public var durationMinutes: Int
    public var intensityZone: Int
    public var readinessImprovedNextDay: Bool
    public var lowerBodyPerformanceDrop: Double
    public var lowerBodySorenessIncrease: Double
    public var adherenceCompleted: Bool
    public var sequenceCount: Int

    public init(cardioType: CardioPrescriptionType, durationMinutes: Int, intensityZone: Int, readinessImprovedNextDay: Bool, lowerBodyPerformanceDrop: Double, lowerBodySorenessIncrease: Double = 0, adherenceCompleted: Bool = true, sequenceCount: Int = 1) {
        self.cardioType = cardioType
        self.durationMinutes = max(0, durationMinutes)
        self.intensityZone = max(1, min(5, intensityZone))
        self.readinessImprovedNextDay = readinessImprovedNextDay
        self.lowerBodyPerformanceDrop = lowerBodyPerformanceDrop.plClamped01()
        self.lowerBodySorenessIncrease = lowerBodySorenessIncrease.plClamped(to: 0...10)
        self.adherenceCompleted = adherenceCompleted
        self.sequenceCount = max(0, sequenceCount)
    }
}

public struct GuardrailEvaluationContext: Codable, Equatable, Sendable {
    public var currentWeeklyVolume: Double
    public var estimatedMRV: Double
    public var painScore: Double
    public var hrvOnlySignal: Bool
    public var exerciseName: String?
    public var daysUntilHeavyLegTraining: Double?
    public var lowerBodyFatigue: Double
    public var energyPhase: EnergyPhase
    public var weightLossRatePercentPerWeek: Double?
    public var strengthDeclining: Bool
    public var systemicFatigue: Double
    public var localRecoveryDebt: Double
    public var evidenceRuleViolation: Bool
    public var dataThresholdMet: Bool
    public var modelConfidence: Double
    public var readinessClassification: ReadinessClassification
    public var cardioInterferenceRisk: Double

    public init(currentWeeklyVolume: Double = 0, estimatedMRV: Double = 18, painScore: Double = 0, hrvOnlySignal: Bool = false, exerciseName: String? = nil, daysUntilHeavyLegTraining: Double? = nil, lowerBodyFatigue: Double = 0, energyPhase: EnergyPhase = .unknown, weightLossRatePercentPerWeek: Double? = nil, strengthDeclining: Bool = false, systemicFatigue: Double = 0, localRecoveryDebt: Double = 0, evidenceRuleViolation: Bool = false, dataThresholdMet: Bool = true, modelConfidence: Double = 0.7, readinessClassification: ReadinessClassification = .normal, cardioInterferenceRisk: Double = 0) {
        self.currentWeeklyVolume = max(0, currentWeeklyVolume)
        self.estimatedMRV = max(0, estimatedMRV)
        self.painScore = painScore.plClamped(to: 0...10)
        self.hrvOnlySignal = hrvOnlySignal
        self.exerciseName = exerciseName
        self.daysUntilHeavyLegTraining = daysUntilHeavyLegTraining
        self.lowerBodyFatigue = lowerBodyFatigue.plClampedScore()
        self.energyPhase = energyPhase
        self.weightLossRatePercentPerWeek = weightLossRatePercentPerWeek
        self.strengthDeclining = strengthDeclining
        self.systemicFatigue = systemicFatigue.plClampedScore()
        self.localRecoveryDebt = localRecoveryDebt.plClampedScore()
        self.evidenceRuleViolation = evidenceRuleViolation
        self.dataThresholdMet = dataThresholdMet
        self.modelConfidence = modelConfidence.plClamped01()
        self.readinessClassification = readinessClassification
        self.cardioInterferenceRisk = cardioInterferenceRisk.plClampedScore()
    }
}
