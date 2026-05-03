import Foundation
import PT3Core
import HypertrophyScienceKit

public enum KeepRotateOrRemove: String, Codable, CaseIterable, Sendable {
    case keep
    case rotateSoon
    case remove
    case insufficientData
}

public struct RepRangePreference: Codable, Equatable, Sendable {
    public var minReps: Int
    public var maxReps: Int
    public var confidence: Double

    public init(minReps: Int, maxReps: Int, confidence: Double) {
        self.minReps = max(1, minReps)
        self.maxReps = max(self.minReps, maxReps)
        self.confidence = confidence.adaptiveClamped01()
    }
}

public struct IndividualResponseProfile: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var muscleId: MuscleId
    public var averageProductiveVolume: Double
    public var estimatedMEV: Double
    public var estimatedMAV: Double
    public var estimatedMRV: Double
    public var bestFrequency: Int
    public var bestRepRanges: [RepRangePreference]
    public var bestExerciseProfiles: [ExerciseProfilePreference]
    public var poorExerciseProfiles: [ExerciseProfilePreference]
    public var lengthenedStimulusResponsiveness: Double
    public var failureTolerance: Double
    public var systemicFatigueSensitivity: Double
    public var localFatigueSensitivity: Double
    public var sorenessSensitivity: Double
    public var recoveryTimeEstimateHours: Double
    public var confidence: Double
    public var dataPoints: Int
    public var lastUpdated: Date

    public init(
        userId: EntityID,
        muscleId: MuscleId,
        averageProductiveVolume: Double,
        estimatedMEV: Double,
        estimatedMAV: Double,
        estimatedMRV: Double,
        bestFrequency: Int,
        bestRepRanges: [RepRangePreference],
        bestExerciseProfiles: [ExerciseProfilePreference],
        poorExerciseProfiles: [ExerciseProfilePreference],
        lengthenedStimulusResponsiveness: Double,
        failureTolerance: Double,
        systemicFatigueSensitivity: Double,
        localFatigueSensitivity: Double,
        sorenessSensitivity: Double,
        recoveryTimeEstimateHours: Double,
        confidence: Double,
        dataPoints: Int,
        lastUpdated: Date = Date()
    ) {
        self.userId = userId
        self.muscleId = muscleId
        self.averageProductiveVolume = max(0, averageProductiveVolume)
        self.estimatedMEV = max(0, estimatedMEV)
        self.estimatedMAV = max(estimatedMEV, estimatedMAV)
        self.estimatedMRV = max(estimatedMAV, estimatedMRV)
        self.bestFrequency = max(1, bestFrequency)
        self.bestRepRanges = bestRepRanges
        self.bestExerciseProfiles = bestExerciseProfiles
        self.poorExerciseProfiles = poorExerciseProfiles
        self.lengthenedStimulusResponsiveness = lengthenedStimulusResponsiveness.adaptiveClamped01()
        self.failureTolerance = failureTolerance.adaptiveClamped01()
        self.systemicFatigueSensitivity = systemicFatigueSensitivity.adaptiveClamped01()
        self.localFatigueSensitivity = localFatigueSensitivity.adaptiveClamped01()
        self.sorenessSensitivity = sorenessSensitivity.adaptiveClamped01()
        self.recoveryTimeEstimateHours = max(0, recoveryTimeEstimateHours)
        self.confidence = confidence.adaptiveClamped01()
        self.dataPoints = max(0, dataPoints)
        self.lastUpdated = lastUpdated
    }
}

public struct ExerciseResponseProfile: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var performanceTrend: PerformanceTrend
    public var stimulusScoreTrend: AdaptiveTrend
    public var sorenessCostTrend: AdaptiveTrend
    public var jointPainTrend: AdaptiveTrend
    public var pumpScoreAverage: Double?
    public var techniqueScoreAverage: Double?
    public var progressionRate: Double
    public var plateauRisk: Double
    public var fatigueCostPersonalized: Double
    public var keepRotateOrRemove: KeepRotateOrRemove
    public var confidence: Double

    public init(
        userId: EntityID,
        exerciseId: EntityID,
        muscleId: MuscleId,
        performanceTrend: PerformanceTrend,
        stimulusScoreTrend: AdaptiveTrend,
        sorenessCostTrend: AdaptiveTrend,
        jointPainTrend: AdaptiveTrend,
        pumpScoreAverage: Double? = nil,
        techniqueScoreAverage: Double? = nil,
        progressionRate: Double,
        plateauRisk: Double,
        fatigueCostPersonalized: Double,
        keepRotateOrRemove: KeepRotateOrRemove,
        confidence: Double
    ) {
        self.userId = userId
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.performanceTrend = performanceTrend
        self.stimulusScoreTrend = stimulusScoreTrend
        self.sorenessCostTrend = sorenessCostTrend
        self.jointPainTrend = jointPainTrend
        self.pumpScoreAverage = pumpScoreAverage?.adaptiveClamped(to: 0...10)
        self.techniqueScoreAverage = techniqueScoreAverage?.adaptiveClamped(to: 0...10)
        self.progressionRate = progressionRate
        self.plateauRisk = plateauRisk.adaptiveClamped01()
        self.fatigueCostPersonalized = fatigueCostPersonalized.adaptiveClamped(to: 0...10)
        self.keepRotateOrRemove = keepRotateOrRemove
        self.confidence = confidence.adaptiveClamped01()
    }
}

public struct WorkCapacityProfile: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var score: Double
    public var trend: AdaptiveTrend
    public var averageSessionDurationTolerance: Double
    public var restTimeEfficiency: Double
    public var intraSessionPerformanceDrop: Double
    public var postSessionRecoveryQuality: Double
    public var cardioSupportScore: Double
    public var confidence: Double

    public init(
        userId: EntityID,
        score: Double,
        trend: AdaptiveTrend,
        averageSessionDurationTolerance: Double,
        restTimeEfficiency: Double,
        intraSessionPerformanceDrop: Double,
        postSessionRecoveryQuality: Double,
        cardioSupportScore: Double,
        confidence: Double
    ) {
        self.userId = userId
        self.score = score.adaptiveClampedScore()
        self.trend = trend
        self.averageSessionDurationTolerance = max(0, averageSessionDurationTolerance)
        self.restTimeEfficiency = restTimeEfficiency.adaptiveClamped01()
        self.intraSessionPerformanceDrop = intraSessionPerformanceDrop.adaptiveClamped01()
        self.postSessionRecoveryQuality = postSessionRecoveryQuality.adaptiveClampedScore()
        self.cardioSupportScore = cardioSupportScore.adaptiveClampedScore()
        self.confidence = confidence.adaptiveClamped01()
    }
}

public struct MuscleResponseObservation: Codable, Equatable, Sendable {
    public var weekStart: Date
    public var effectiveSets: Double
    public var frequency: Int
    public var lengthenedStimulusRatio: Double
    public var failureExposure: Double
    public var performanceTrend: PerformanceTrend
    public var sorenessAverage: Double
    public var recoveryTimeHours: Double
    public var systemicFatigueScore: Double

    public init(
        weekStart: Date = Date(),
        effectiveSets: Double,
        frequency: Int,
        lengthenedStimulusRatio: Double,
        failureExposure: Double,
        performanceTrend: PerformanceTrend,
        sorenessAverage: Double,
        recoveryTimeHours: Double,
        systemicFatigueScore: Double
    ) {
        self.weekStart = weekStart
        self.effectiveSets = max(0, effectiveSets)
        self.frequency = max(0, frequency)
        self.lengthenedStimulusRatio = lengthenedStimulusRatio.adaptiveClamped01()
        self.failureExposure = failureExposure.adaptiveClampedScore()
        self.performanceTrend = performanceTrend
        self.sorenessAverage = sorenessAverage.adaptiveClamped(to: 0...10)
        self.recoveryTimeHours = max(0, recoveryTimeHours)
        self.systemicFatigueScore = systemicFatigueScore.adaptiveClampedScore()
    }
}

public struct ExerciseResponseObservation: Codable, Equatable, Sendable {
    public var date: Date
    public var e1RMChangePercent: Double
    public var repsAtLoadChange: Double
    public var rirReliability: Double
    public var stimulusScore: Double
    public var sorenessCost: Double
    public var jointPain: Double
    public var pumpScore: Double?
    public var techniqueScore: Double?
    public var fatigueCost: Double

    public init(
        date: Date = Date(),
        e1RMChangePercent: Double,
        repsAtLoadChange: Double,
        rirReliability: Double,
        stimulusScore: Double,
        sorenessCost: Double,
        jointPain: Double,
        pumpScore: Double? = nil,
        techniqueScore: Double? = nil,
        fatigueCost: Double
    ) {
        self.date = date
        self.e1RMChangePercent = e1RMChangePercent
        self.repsAtLoadChange = repsAtLoadChange
        self.rirReliability = rirReliability.adaptiveClamped01()
        self.stimulusScore = stimulusScore.adaptiveClampedScore()
        self.sorenessCost = sorenessCost.adaptiveClamped(to: 0...10)
        self.jointPain = jointPain.adaptiveClamped(to: 0...10)
        self.pumpScore = pumpScore?.adaptiveClamped(to: 0...10)
        self.techniqueScore = techniqueScore?.adaptiveClamped(to: 0...10)
        self.fatigueCost = fatigueCost.adaptiveClamped(to: 0...10)
    }
}

public struct WorkCapacityInput: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var averageRestTimeEfficiency: Double
    public var intraSessionPerformanceDrop: Double
    public var heartRateRecoveryBetweenSets: Double?
    public var sessionRPEAverage: Double
    public var volumeToleranceScore: Double
    public var cardioStatus: CardioStatusSnapshot
    public var averageDailySteps: Int
    public var postSessionRecoveryQuality: Double
    public var averageSessionDurationMinutes: Double
    public var dataPoints: Int

    public init(
        userId: EntityID,
        averageRestTimeEfficiency: Double,
        intraSessionPerformanceDrop: Double,
        heartRateRecoveryBetweenSets: Double? = nil,
        sessionRPEAverage: Double,
        volumeToleranceScore: Double,
        cardioStatus: CardioStatusSnapshot,
        averageDailySteps: Int,
        postSessionRecoveryQuality: Double,
        averageSessionDurationMinutes: Double,
        dataPoints: Int
    ) {
        self.userId = userId
        self.averageRestTimeEfficiency = averageRestTimeEfficiency.adaptiveClamped01()
        self.intraSessionPerformanceDrop = intraSessionPerformanceDrop.adaptiveClamped01()
        self.heartRateRecoveryBetweenSets = heartRateRecoveryBetweenSets
        self.sessionRPEAverage = sessionRPEAverage.adaptiveClamped(to: 0...10)
        self.volumeToleranceScore = volumeToleranceScore.adaptiveClampedScore()
        self.cardioStatus = cardioStatus
        self.averageDailySteps = max(0, averageDailySteps)
        self.postSessionRecoveryQuality = postSessionRecoveryQuality.adaptiveClampedScore()
        self.averageSessionDurationMinutes = max(0, averageSessionDurationMinutes)
        self.dataPoints = max(0, dataPoints)
    }
}

