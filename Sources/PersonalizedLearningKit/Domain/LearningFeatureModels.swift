import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public enum LearningContextWindow: String, Codable, CaseIterable, Sendable {
    case daily
    case last3Days
    case last7Days
    case last14Days
    case last28Days
    case mesocycle
}

public struct LearningFeatureSnapshot: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var contextWindow: LearningContextWindow
    public var muscleFeatures: [MuscleFeatureVector]
    public var exerciseFeatures: [ExerciseFeatureVector]
    public var recoveryFeatures: RecoveryFeatureVector
    public var cardioFeatures: CardioFeatureVector
    public var nutritionContextFeatures: NutritionContextFeatureVector
    public var adherenceFeatures: AdherenceFeatureVector
    public var profileContext: ProfileLearningContext?
    public var generatedAt: Date
    public var featureSchemaVersion: String

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        contextWindow: LearningContextWindow,
        muscleFeatures: [MuscleFeatureVector],
        exerciseFeatures: [ExerciseFeatureVector],
        recoveryFeatures: RecoveryFeatureVector,
        cardioFeatures: CardioFeatureVector,
        nutritionContextFeatures: NutritionContextFeatureVector,
        adherenceFeatures: AdherenceFeatureVector,
        profileContext: ProfileLearningContext? = nil,
        generatedAt: Date = Date(),
        featureSchemaVersion: String
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.contextWindow = contextWindow
        self.muscleFeatures = muscleFeatures
        self.exerciseFeatures = exerciseFeatures
        self.recoveryFeatures = recoveryFeatures
        self.cardioFeatures = cardioFeatures
        self.nutritionContextFeatures = nutritionContextFeatures
        self.adherenceFeatures = adherenceFeatures
        self.profileContext = profileContext
        self.generatedAt = generatedAt
        self.featureSchemaVersion = featureSchemaVersion
    }
}

public struct MuscleFeatureVector: Codable, Equatable, Sendable {
    public var muscleId: MuscleId
    public var directSets7d: Double
    public var fractionalSets7d: Double
    public var effectiveSets7d: Double
    public var effectiveSets28d: Double
    public var lengthenedEffectiveSets7d: Double
    public var shortenedEffectiveSets7d: Double
    public var averageRIR7d: Double?
    public var failureExposure7d: Double
    public var advancedMethodExposure7d: Double
    public var localFatigueScore7d: Double
    public var recoveryDebt: Double
    public var sorenessAverage: Double
    public var sorenessDurationHours: Double
    public var painAverage: Double
    public var performanceTrend: PerformanceTrend
    public var plateauRisk: Double
    public var frequency7d: Int
    public var frequency28d: Int
    public var lastTrainedHoursAgo: Double?
    public var readinessForTraining: Double

    public init(
        muscleId: MuscleId,
        directSets7d: Double,
        fractionalSets7d: Double,
        effectiveSets7d: Double,
        effectiveSets28d: Double,
        lengthenedEffectiveSets7d: Double,
        shortenedEffectiveSets7d: Double,
        averageRIR7d: Double? = nil,
        failureExposure7d: Double,
        advancedMethodExposure7d: Double,
        localFatigueScore7d: Double,
        recoveryDebt: Double,
        sorenessAverage: Double,
        sorenessDurationHours: Double,
        painAverage: Double,
        performanceTrend: PerformanceTrend,
        plateauRisk: Double,
        frequency7d: Int,
        frequency28d: Int,
        lastTrainedHoursAgo: Double? = nil,
        readinessForTraining: Double
    ) {
        self.muscleId = muscleId
        self.directSets7d = max(0, directSets7d)
        self.fractionalSets7d = max(0, fractionalSets7d)
        self.effectiveSets7d = max(0, effectiveSets7d)
        self.effectiveSets28d = max(0, effectiveSets28d)
        self.lengthenedEffectiveSets7d = max(0, lengthenedEffectiveSets7d)
        self.shortenedEffectiveSets7d = max(0, shortenedEffectiveSets7d)
        self.averageRIR7d = averageRIR7d
        self.failureExposure7d = failureExposure7d.plClampedScore()
        self.advancedMethodExposure7d = advancedMethodExposure7d.plClampedScore()
        self.localFatigueScore7d = localFatigueScore7d.plClampedScore()
        self.recoveryDebt = recoveryDebt.plClampedScore()
        self.sorenessAverage = sorenessAverage.plClamped(to: 0...10)
        self.sorenessDurationHours = max(0, sorenessDurationHours)
        self.painAverage = painAverage.plClamped(to: 0...10)
        self.performanceTrend = performanceTrend
        self.plateauRisk = plateauRisk.plClamped01()
        self.frequency7d = max(0, frequency7d)
        self.frequency28d = max(0, frequency28d)
        self.lastTrainedHoursAgo = lastTrainedHoursAgo
        self.readinessForTraining = readinessForTraining.plClampedScore()
    }
}

public struct ExerciseFeatureVector: Codable, Equatable, Sendable {
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var exposures28d: Int
    public var exposures90d: Int
    public var averageLoad: Double
    public var averageReps: Double
    public var averageRIR: Double?
    public var e1RMTrend: PerformanceTrend
    public var repsAtLoadTrend: PerformanceTrend
    public var volumeLoadTrend: PerformanceTrend
    public var techniqueScoreAverage: Double?
    public var romQualityAverage: Double?
    public var painAverage: Double
    public var sorenessCostAverage: Double
    public var pumpScoreAverage: Double?
    public var performanceDropWithinSession: Double
    public var restTimeNeed: Double
    public var progressionRate: Double
    public var plateauRisk: Double
    public var fatigueCostPersonalized: Double
    public var userPreferenceScore: Double
    public var keepRotateRemoveState: KeepRotateOrRemove

    public init(
        exerciseId: EntityID,
        muscleId: MuscleId,
        exposures28d: Int,
        exposures90d: Int,
        averageLoad: Double,
        averageReps: Double,
        averageRIR: Double? = nil,
        e1RMTrend: PerformanceTrend,
        repsAtLoadTrend: PerformanceTrend,
        volumeLoadTrend: PerformanceTrend,
        techniqueScoreAverage: Double? = nil,
        romQualityAverage: Double? = nil,
        painAverage: Double,
        sorenessCostAverage: Double,
        pumpScoreAverage: Double? = nil,
        performanceDropWithinSession: Double,
        restTimeNeed: Double,
        progressionRate: Double,
        plateauRisk: Double,
        fatigueCostPersonalized: Double,
        userPreferenceScore: Double,
        keepRotateRemoveState: KeepRotateOrRemove
    ) {
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.exposures28d = max(0, exposures28d)
        self.exposures90d = max(exposures28d, exposures90d)
        self.averageLoad = max(0, averageLoad)
        self.averageReps = max(0, averageReps)
        self.averageRIR = averageRIR
        self.e1RMTrend = e1RMTrend
        self.repsAtLoadTrend = repsAtLoadTrend
        self.volumeLoadTrend = volumeLoadTrend
        self.techniqueScoreAverage = techniqueScoreAverage?.plClamped(to: 0...1)
        self.romQualityAverage = romQualityAverage?.plClamped(to: 0...1)
        self.painAverage = painAverage.plClamped(to: 0...10)
        self.sorenessCostAverage = sorenessCostAverage.plClamped(to: 0...10)
        self.pumpScoreAverage = pumpScoreAverage?.plClamped(to: 0...10)
        self.performanceDropWithinSession = performanceDropWithinSession.plClamped01()
        self.restTimeNeed = max(0, restTimeNeed)
        self.progressionRate = progressionRate
        self.plateauRisk = plateauRisk.plClamped01()
        self.fatigueCostPersonalized = fatigueCostPersonalized.plClamped(to: 0...10)
        self.userPreferenceScore = userPreferenceScore.plClamped(to: 0...10)
        self.keepRotateRemoveState = keepRotateRemoveState
    }
}

public struct RecoveryFeatureVector: Codable, Equatable, Sendable {
    public var hrvZScore: Double?
    public var restingHeartRateDelta: Double?
    public var sleepDuration: Double?
    public var sleepEfficiency: Double?
    public var subjectiveReadiness: Double?
    public var sorenessGlobal: Double?
    public var stressScore: Double?
    public var previousSessionRPE: Double?
    public var neuromuscularFatigueScore: Double
    public var systemicFatigueScore: Double
    public var axialFatigueScore: Double
    public var localFatigueByMuscle: [MuscleId: Double]
    public var recoveryTrend7d: AdaptiveTrend
    public var recoveryTrend28d: AdaptiveTrend

    public init(
        hrvZScore: Double? = nil,
        restingHeartRateDelta: Double? = nil,
        sleepDuration: Double? = nil,
        sleepEfficiency: Double? = nil,
        subjectiveReadiness: Double? = nil,
        sorenessGlobal: Double? = nil,
        stressScore: Double? = nil,
        previousSessionRPE: Double? = nil,
        neuromuscularFatigueScore: Double,
        systemicFatigueScore: Double,
        axialFatigueScore: Double,
        localFatigueByMuscle: [MuscleId: Double] = [:],
        recoveryTrend7d: AdaptiveTrend,
        recoveryTrend28d: AdaptiveTrend
    ) {
        self.hrvZScore = hrvZScore
        self.restingHeartRateDelta = restingHeartRateDelta
        self.sleepDuration = sleepDuration
        self.sleepEfficiency = sleepEfficiency?.plClamped01()
        self.subjectiveReadiness = subjectiveReadiness?.plClamped(to: 0...10)
        self.sorenessGlobal = sorenessGlobal?.plClamped(to: 0...10)
        self.stressScore = stressScore?.plClamped(to: 0...10)
        self.previousSessionRPE = previousSessionRPE?.plClamped(to: 0...10)
        self.neuromuscularFatigueScore = neuromuscularFatigueScore.plClampedScore()
        self.systemicFatigueScore = systemicFatigueScore.plClampedScore()
        self.axialFatigueScore = axialFatigueScore.plClampedScore()
        self.localFatigueByMuscle = localFatigueByMuscle.mapValues { $0.plClampedScore() }
        self.recoveryTrend7d = recoveryTrend7d
        self.recoveryTrend28d = recoveryTrend28d
    }
}

public struct CardioFeatureVector: Codable, Equatable, Sendable {
    public var cardioStatus: CardioConditioningStatus
    public var aerobicBaseScore: Double
    public var weeklyZone1Minutes: Double
    public var weeklyZone2Minutes: Double
    public var weeklyZone3PlusMinutes: Double
    public var cardioLoad7d: Double
    public var cardioLoad28d: Double
    public var walkingHeartRateTrend: AdaptiveTrend
    public var restingHeartRateTrend: AdaptiveTrend
    public var vo2MaxTrend: AdaptiveTrend
    public var steps7dAverage: Int
    public var interferenceRiskRecent: Double
    public var lowerBodyCardioFatigue: Double
    public var cardioAdherence: Double

    public init(
        cardioStatus: CardioConditioningStatus,
        aerobicBaseScore: Double,
        weeklyZone1Minutes: Double,
        weeklyZone2Minutes: Double,
        weeklyZone3PlusMinutes: Double,
        cardioLoad7d: Double,
        cardioLoad28d: Double,
        walkingHeartRateTrend: AdaptiveTrend,
        restingHeartRateTrend: AdaptiveTrend,
        vo2MaxTrend: AdaptiveTrend,
        steps7dAverage: Int,
        interferenceRiskRecent: Double,
        lowerBodyCardioFatigue: Double,
        cardioAdherence: Double
    ) {
        self.cardioStatus = cardioStatus
        self.aerobicBaseScore = aerobicBaseScore.plClampedScore()
        self.weeklyZone1Minutes = max(0, weeklyZone1Minutes)
        self.weeklyZone2Minutes = max(0, weeklyZone2Minutes)
        self.weeklyZone3PlusMinutes = max(0, weeklyZone3PlusMinutes)
        self.cardioLoad7d = cardioLoad7d.plClampedScore()
        self.cardioLoad28d = cardioLoad28d.plClampedScore()
        self.walkingHeartRateTrend = walkingHeartRateTrend
        self.restingHeartRateTrend = restingHeartRateTrend
        self.vo2MaxTrend = vo2MaxTrend
        self.steps7dAverage = max(0, steps7dAverage)
        self.interferenceRiskRecent = interferenceRiskRecent.plClampedScore()
        self.lowerBodyCardioFatigue = lowerBodyCardioFatigue.plClampedScore()
        self.cardioAdherence = cardioAdherence.plClamped01()
    }
}

public struct NutritionContextFeatureVector: Codable, Equatable, Sendable {
    public var energyPhase: EnergyPhase
    public var bodyweightTrend: Double?
    public var weightLossRatePercentPerWeek: Double?
    public var proteinAdherence: ProteinAdherence
    public var confidence: Double

    public init(energyPhase: EnergyPhase, bodyweightTrend: Double? = nil, weightLossRatePercentPerWeek: Double? = nil, proteinAdherence: ProteinAdherence, confidence: Double) {
        self.energyPhase = energyPhase
        self.bodyweightTrend = bodyweightTrend
        self.weightLossRatePercentPerWeek = weightLossRatePercentPerWeek
        self.proteinAdherence = proteinAdherence
        self.confidence = confidence.plClamped01()
    }
}

public struct AdherenceFeatureVector: Codable, Equatable, Sendable {
    public var plannedSessions7d: Int
    public var completedSessions7d: Int
    public var modifiedSessions7d: Int
    public var skippedSessions7d: Int
    public var acceptedRecommendations28d: Int
    public var dismissedRecommendations28d: Int
    public var adherenceScore: Double

    public init(plannedSessions7d: Int, completedSessions7d: Int, modifiedSessions7d: Int, skippedSessions7d: Int, acceptedRecommendations28d: Int, dismissedRecommendations28d: Int, adherenceScore: Double) {
        self.plannedSessions7d = max(0, plannedSessions7d)
        self.completedSessions7d = max(0, completedSessions7d)
        self.modifiedSessions7d = max(0, modifiedSessions7d)
        self.skippedSessions7d = max(0, skippedSessions7d)
        self.acceptedRecommendations28d = max(0, acceptedRecommendations28d)
        self.dismissedRecommendations28d = max(0, dismissedRecommendations28d)
        self.adherenceScore = adherenceScore.plClamped01()
    }
}
