import Foundation
import PT3Core
import HypertrophyScienceKit

public struct IndividualResponseModelService: Sendable {
    public var configuration: AdaptiveTrainingConfiguration

    public init(configuration: AdaptiveTrainingConfiguration = .standard) {
        self.configuration = configuration
    }

    public func estimateMuscleProfile(
        userId: EntityID,
        muscleId: MuscleId,
        observations: [MuscleResponseObservation],
        date: Date = Date()
    ) -> IndividualResponseProfile {
        guard observations.count >= configuration.response.minimumMuscleVolumeWeeks else {
            return defaultMuscleProfile(userId: userId, muscleId: muscleId, dataPoints: observations.count, date: date)
        }

        let productive = observations.filter { $0.performanceTrend == .improving || $0.performanceTrend == .stable && $0.sorenessAverage <= 6 }
        let averageProductiveVolume = productive.map(\.effectiveSets).adaptiveAverage ?? observations.map(\.effectiveSets).adaptiveAverage ?? 12
        let highSorenessWeeks = observations.filter { $0.sorenessAverage >= 7 || $0.recoveryTimeHours > 96 }
        let mrvAdjustment = highSorenessWeeks.isEmpty ? 4 : -2
        let estimatedMEV = max(4, averageProductiveVolume * 0.65)
        let estimatedMAV = max(estimatedMEV + 2, averageProductiveVolume * 1.12)
        let estimatedMRV = max(estimatedMAV + 2, averageProductiveVolume + Double(mrvAdjustment))
        let bestFrequency = observations
            .filter { $0.performanceTrend == .improving && $0.sorenessAverage <= 6 }
            .map { Double($0.frequency) }
            .adaptiveAverage
            .map { Int($0.rounded()) } ?? 2

        let lengthenedGood = observations.filter { $0.lengthenedStimulusRatio >= 0.35 && $0.performanceTrend == .improving }.count
        let failureTolerated = observations.filter { $0.failureExposure >= 20 && $0.sorenessAverage <= 6 && $0.performanceTrend != .declining }.count
        let highSystemic = observations.filter { $0.systemicFatigueScore >= 65 }.count
        let highSoreness = highSorenessWeeks.count
        let confidence = min(0.9, 0.25 + Double(observations.count) * 0.1)

        return IndividualResponseProfile(
            userId: userId,
            muscleId: muscleId,
            averageProductiveVolume: averageProductiveVolume,
            estimatedMEV: estimatedMEV,
            estimatedMAV: estimatedMAV,
            estimatedMRV: estimatedMRV,
            bestFrequency: max(1, min(4, bestFrequency)),
            bestRepRanges: [RepRangePreference(minReps: 8, maxReps: 15, confidence: confidence)],
            bestExerciseProfiles: lengthenedGood > 0 ? [ExerciseProfilePreference(kind: .lengthenedBiased, targetMuscle: muscleId, reason: "Lengthened stimulus correleerde met betere prestatie weken.")] : [],
            poorExerciseProfiles: highSystemic > observations.count / 2 ? [ExerciseProfilePreference(kind: .lowAxial, targetMuscle: muscleId, reason: "Hoge systemische kosten vielen samen met slechter herstel.")] : [],
            lengthenedStimulusResponsiveness: Double(lengthenedGood) / Double(observations.count),
            failureTolerance: Double(failureTolerated) / Double(observations.count),
            systemicFatigueSensitivity: Double(highSystemic) / Double(observations.count),
            localFatigueSensitivity: Double(highSoreness) / Double(observations.count),
            sorenessSensitivity: Double(highSoreness) / Double(observations.count),
            recoveryTimeEstimateHours: observations.map(\.recoveryTimeHours).adaptiveAverage ?? 72,
            confidence: confidence,
            dataPoints: observations.count,
            lastUpdated: date
        )
    }

    public func estimateExerciseProfile(
        userId: EntityID,
        exerciseId: EntityID,
        muscleId: MuscleId,
        observations: [ExerciseResponseObservation]
    ) -> ExerciseResponseProfile {
        guard observations.count >= configuration.response.minimumExerciseExposures else {
            return ExerciseResponseProfile(
                userId: userId,
                exerciseId: exerciseId,
                muscleId: muscleId,
                performanceTrend: .insufficientData,
                stimulusScoreTrend: .insufficientData,
                sorenessCostTrend: .insufficientData,
                jointPainTrend: .insufficientData,
                progressionRate: 0,
                plateauRisk: 0,
                fatigueCostPersonalized: observations.map(\.fatigueCost).adaptiveAverage ?? 5,
                keepRotateOrRemove: .insufficientData,
                confidence: max(0.1, Double(observations.count) / Double(configuration.response.minimumExerciseExposures) * 0.35)
            )
        }

        let progression = observations.map { $0.e1RMChangePercent + $0.repsAtLoadChange * 0.4 }.adaptiveAverage ?? 0
        let averagePain = observations.map(\.jointPain).adaptiveAverage ?? 0
        let averageFatigue = observations.map(\.fatigueCost).adaptiveAverage ?? 5
        let averageStimulus = observations.map(\.stimulusScore).adaptiveAverage ?? 50
        let averageRIRReliability = observations.map(\.rirReliability).adaptiveAverage ?? 0.6
        let firstHalf = observations.prefix(observations.count / 2)
        let secondHalf = observations.suffix(observations.count / 2)
        let painTrend = trend(first: firstHalf.map(\.jointPain), second: secondHalf.map(\.jointPain), worseningIsDeclining: true)
        let stimulusTrend = trend(first: firstHalf.map(\.stimulusScore), second: secondHalf.map(\.stimulusScore), worseningIsDeclining: false)
        let sorenessTrend = trend(first: firstHalf.map(\.sorenessCost), second: secondHalf.map(\.sorenessCost), worseningIsDeclining: true)
        var plateauRisk = progression <= 0 ? 0.55 : 0.15
        if averageStimulus < 55 { plateauRisk += 0.1 }
        if averageFatigue >= 7 { plateauRisk += 0.15 }
        if averagePain >= 4 { plateauRisk += 0.2 }
        plateauRisk = plateauRisk.adaptiveClamped01()

        let performanceTrend: PerformanceTrend = progression > 0.75 ? .improving : progression < -0.2 ? .declining : .stable
        var keepRotateOrRemove: KeepRotateOrRemove = .keep
        if plateauRisk >= configuration.response.plateauRiskThreshold && averageFatigue >= 6.5 {
            keepRotateOrRemove = .rotateSoon
        }
        if averagePain >= 6 || (plateauRisk > 0.8 && averageStimulus < 45) {
            keepRotateOrRemove = .remove
        }

        var confidence = min(0.92, 0.35 + Double(observations.count) * 0.08)
        if averageRIRReliability < 0.55 {
            confidence -= configuration.response.inconsistentRIRPenalty
        }

        return ExerciseResponseProfile(
            userId: userId,
            exerciseId: exerciseId,
            muscleId: muscleId,
            performanceTrend: performanceTrend,
            stimulusScoreTrend: stimulusTrend,
            sorenessCostTrend: sorenessTrend,
            jointPainTrend: painTrend,
            pumpScoreAverage: observations.compactMap(\.pumpScore).adaptiveAverage,
            techniqueScoreAverage: observations.compactMap(\.techniqueScore).adaptiveAverage,
            progressionRate: progression,
            plateauRisk: plateauRisk,
            fatigueCostPersonalized: averageFatigue,
            keepRotateOrRemove: keepRotateOrRemove,
            confidence: confidence
        )
    }

    private func defaultMuscleProfile(userId: EntityID, muscleId: MuscleId, dataPoints: Int, date: Date) -> IndividualResponseProfile {
        IndividualResponseProfile(
            userId: userId,
            muscleId: muscleId,
            averageProductiveVolume: 12,
            estimatedMEV: 8,
            estimatedMAV: 14,
            estimatedMRV: 18,
            bestFrequency: 2,
            bestRepRanges: [RepRangePreference(minReps: 8, maxReps: 15, confidence: 0.35)],
            bestExerciseProfiles: [],
            poorExerciseProfiles: [],
            lengthenedStimulusResponsiveness: 0.5,
            failureTolerance: 0.45,
            systemicFatigueSensitivity: 0.5,
            localFatigueSensitivity: 0.5,
            sorenessSensitivity: 0.5,
            recoveryTimeEstimateHours: 72,
            confidence: max(0.1, Double(dataPoints) / Double(configuration.response.minimumMuscleVolumeWeeks) * 0.35),
            dataPoints: dataPoints,
            lastUpdated: date
        )
    }

    private func trend(first: [Double], second: [Double], worseningIsDeclining: Bool) -> AdaptiveTrend {
        guard let a = first.adaptiveAverage, let b = second.adaptiveAverage else { return .insufficientData }
        let delta = b - a
        if abs(delta) < 0.05 { return .stable }
        if worseningIsDeclining {
            return delta > 0 ? .declining : .improving
        }
        return delta > 0 ? .improving : .declining
    }
}
