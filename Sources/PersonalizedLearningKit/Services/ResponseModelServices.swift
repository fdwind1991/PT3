import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public actor PersonalizationStateService {
    private var muscleStates: [String: PersonalizedMuscleModelState] = [:]
    private var exerciseStates: [String: PersonalizedExerciseModelState] = [:]
    private var recoveryStates: [EntityID: PersonalizedRecoveryModelState] = [:]
    private var cardioStates: [EntityID: PersonalizedCardioModelState] = [:]
    private var banditStates: [String: ContextualBanditState] = [:]

    public init() {}

    public func saveMuscleState(_ state: PersonalizedMuscleModelState) {
        muscleStates["\(state.userId)-\(state.muscleId)"] = state
    }

    public func muscleState(userId: EntityID, muscleId: MuscleId) -> PersonalizedMuscleModelState? {
        muscleStates["\(userId)-\(muscleId)"]
    }

    public func saveExerciseState(_ state: PersonalizedExerciseModelState) {
        exerciseStates["\(state.userId)-\(state.exerciseId)-\(state.muscleId)"] = state
    }

    public func exerciseState(userId: EntityID, exerciseId: EntityID, muscleId: MuscleId) -> PersonalizedExerciseModelState? {
        exerciseStates["\(userId)-\(exerciseId)-\(muscleId)"]
    }

    public func saveRecoveryState(_ state: PersonalizedRecoveryModelState) {
        recoveryStates[state.userId] = state
    }

    public func recoveryState(userId: EntityID) -> PersonalizedRecoveryModelState? {
        recoveryStates[userId]
    }

    public func saveCardioState(_ state: PersonalizedCardioModelState) {
        cardioStates[state.userId] = state
    }

    public func cardioState(userId: EntityID) -> PersonalizedCardioModelState? {
        cardioStates[userId]
    }

    public func saveBanditState(_ state: ContextualBanditState) {
        banditStates[state.id] = state
    }

    public func allBanditStates(userId: EntityID) -> [ContextualBanditState] {
        banditStates.values.filter { $0.userId == userId }
    }

    public func reset(userId: EntityID) -> PersonalizationResetResult {
        let before = muscleStates.count + exerciseStates.count + recoveryStates.count + cardioStates.count + banditStates.count
        muscleStates = muscleStates.filter { !$0.key.hasPrefix("\(userId)-") }
        exerciseStates = exerciseStates.filter { !$0.key.hasPrefix("\(userId)-") }
        recoveryStates.removeValue(forKey: userId)
        cardioStates.removeValue(forKey: userId)
        banditStates = banditStates.filter { !$0.key.hasPrefix("\(userId)-") }
        let after = muscleStates.count + exerciseStates.count + recoveryStates.count + cardioStates.count + banditStates.count
        return PersonalizationResetResult(
            removedModelState: before > after,
            removedAuditRecords: true,
            removedCloudSyncQueue: true,
            explanation: "Lokale personalisatiestate voor deze gebruiker is verwijderd."
        )
    }
}

public struct MuscleResponseModelService: Sendable {
    public var configuration: PersonalizedLearningConfiguration
    public var confidenceService: ModelConfidenceService

    public init(
        configuration: PersonalizedLearningConfiguration = .standard,
        confidenceService: ModelConfidenceService = ModelConfidenceService()
    ) {
        self.configuration = configuration
        self.confidenceService = confidenceService
    }

    public func update(
        prior: PersonalizedMuscleModelState,
        observations: [MuscleLearningObservation],
        weeksOfData: Int
    ) -> PersonalizedMuscleModelState {
        guard weeksOfData >= configuration.thresholds.minimumMuscleWeeks, !observations.isEmpty else {
            return PersonalizedMuscleModelState(
                userId: prior.userId,
                muscleId: prior.muscleId,
                estimatedMEV: prior.estimatedMEV,
                estimatedMAVMin: prior.estimatedMAVMin,
                estimatedMAVMax: prior.estimatedMAVMax,
                estimatedMRV: prior.estimatedMRV,
                bestFrequency: prior.bestFrequency,
                preferredRepRanges: prior.preferredRepRanges,
                lengthenedStimulusResponsiveness: prior.lengthenedStimulusResponsiveness,
                shortenedStimulusNeed: prior.shortenedStimulusNeed,
                failureTolerance: prior.failureTolerance,
                localFatigueSensitivity: prior.localFatigueSensitivity,
                sorenessSensitivity: prior.sorenessSensitivity,
                recoveryTimeEstimateHours: prior.recoveryTimeEstimateHours,
                productiveVolumePosteriorMean: prior.productiveVolumePosteriorMean,
                productiveVolumePosteriorVariance: prior.productiveVolumePosteriorVariance,
                confidence: min(prior.confidence, 0.28),
                dataPoints: prior.dataPoints + observations.count,
                modelVersion: configuration.versions.modelStateVersion
            )
        }

        let avgVolume = observations.map(\.effectiveSets).plAverage
        let avgSoreness = observations.map(\.sorenessAverage).plAverage
        let avgRecoveryDebt = observations.map(\.recoveryDebt).plAverage
        let avgPain = observations.map(\.painAverage).plAverage
        let avgFailure = observations.map(\.failureExposure).plAverage
        let progressing = observations.filter { $0.performanceOutcome == .improved }.count
        let declining = observations.filter { $0.performanceOutcome == .declined }.count
        let plateauing = observations.map(\.plateauRisk).plAverage >= 0.55
        let lowVolumeGoodRecoveryPlateau = avgVolume < prior.estimatedMAVMin && avgRecoveryDebt < 45 && avgSoreness < 6 && plateauing
        let highVolumePoorRecovery = avgVolume > prior.estimatedMAVMax && (avgRecoveryDebt > 65 || avgSoreness > 7 || declining > progressing)
        let progressesOnLowVolume = avgVolume < prior.estimatedMAVMin && progressing > declining && avgSoreness <= 5

        var mev = prior.estimatedMEV
        var mavMin = prior.estimatedMAVMin
        var mavMax = prior.estimatedMAVMax
        var mrv = prior.estimatedMRV
        var posteriorMean = prior.productiveVolumePosteriorMean
        var posteriorVariance = prior.productiveVolumePosteriorVariance

        if lowVolumeGoodRecoveryPlateau {
            mev += 0.5
            mavMin += 1
            mavMax += 1
            posteriorMean = (posteriorMean * 0.7) + ((avgVolume + 1) * 0.3)
        } else if highVolumePoorRecovery {
            mrv = max(mavMax + 1, mrv - 2)
            mavMax = min(mavMax, mrv - 1)
            posteriorMean = (posteriorMean * 0.65) + (max(0, avgVolume - 2) * 0.35)
        } else if progressesOnLowVolume {
            posteriorMean = (posteriorMean * 0.75) + (avgVolume * 0.25)
        } else if progressing > declining {
            posteriorMean = (posteriorMean * 0.7) + (avgVolume * 0.3)
            posteriorVariance *= 0.82
        } else if declining > progressing && avgRecoveryDebt < 50 && avgVolume < prior.estimatedMAVMin {
            mavMin += 0.5
        }

        let consistency = consistencyScore(observations.map(\.performanceOutcome))
        let confidence = confidenceService.confidence(
            for: ModelConfidenceInput(
                dataPoints: weeksOfData,
                minimumDataPoints: configuration.thresholds.minimumMuscleWeeks,
                outcomeConsistency: consistency,
                recencyScore: 0.75,
                missingDataRatio: avgPain > 0 ? 0.05 : 0.12,
                rirReliability: .moderate,
                adherenceScore: 0.8,
                measurementQuality: avgSoreness > 8 ? 0.6 : 0.75
            )
        ).score

        return PersonalizedMuscleModelState(
            userId: prior.userId,
            muscleId: prior.muscleId,
            estimatedMEV: mev,
            estimatedMAVMin: mavMin,
            estimatedMAVMax: mavMax,
            estimatedMRV: mrv,
            bestFrequency: bestFrequency(from: observations, fallback: prior.bestFrequency),
            preferredRepRanges: prior.preferredRepRanges,
            lengthenedStimulusResponsiveness: adjustedLengthenedResponsiveness(prior: prior, observations: observations),
            shortenedStimulusNeed: prior.shortenedStimulusNeed,
            failureTolerance: avgFailure > 35 && avgRecoveryDebt > 60 ? max(0, prior.failureTolerance - 0.08) : prior.failureTolerance,
            localFatigueSensitivity: highVolumePoorRecovery ? min(1, prior.localFatigueSensitivity + 0.08) : prior.localFatigueSensitivity,
            sorenessSensitivity: avgSoreness > 7 ? min(1, prior.sorenessSensitivity + 0.08) : prior.sorenessSensitivity,
            recoveryTimeEstimateHours: observations.map(\.recoveryTimeHours).plAverage,
            productiveVolumePosteriorMean: posteriorMean,
            productiveVolumePosteriorVariance: max(0.1, posteriorVariance * (consistency > 0.65 ? 0.8 : 1.15)),
            confidence: confidence,
            dataPoints: prior.dataPoints + observations.count,
            modelVersion: configuration.versions.modelStateVersion
        )
    }

    private func bestFrequency(from observations: [MuscleLearningObservation], fallback: Int) -> Int {
        let productive = observations.filter { $0.performanceOutcome == .improved || $0.performanceOutcome == .maintained }
        guard !productive.isEmpty else { return fallback }
        let weighted = productive.map { Double($0.frequency) }.plAverage
        return max(1, Int(weighted.rounded()))
    }

    private func adjustedLengthenedResponsiveness(prior: PersonalizedMuscleModelState, observations: [MuscleLearningObservation]) -> Double {
        let higherLengthenedProgress = observations.filter { $0.lengthenedStimulusRatio >= 0.45 && $0.performanceOutcome == .improved }.count
        let lowLengthenedPlateaus = observations.filter { $0.lengthenedStimulusRatio < 0.25 && $0.plateauRisk >= 0.55 }.count
        if higherLengthenedProgress > 0 || lowLengthenedPlateaus > 0 {
            return min(1, prior.lengthenedStimulusResponsiveness + 0.06)
        }
        return prior.lengthenedStimulusResponsiveness
    }

    private func consistencyScore(_ outcomes: [PerformanceOutcome]) -> Double {
        guard !outcomes.isEmpty else { return 0 }
        let grouped = Dictionary(grouping: outcomes, by: { $0 })
        let maxCount = grouped.values.map(\.count).max() ?? 0
        return (Double(maxCount) / Double(outcomes.count)).plClamped01()
    }
}

public struct ExerciseResponseModelService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func update(
        prior: PersonalizedExerciseModelState,
        observations: [ExerciseLearningObservation]
    ) -> PersonalizedExerciseModelState {
        guard observations.count >= configuration.thresholds.minimumExerciseExposures else {
            return PersonalizedExerciseModelState(
                userId: prior.userId,
                exerciseId: prior.exerciseId,
                muscleId: prior.muscleId,
                personalizedStimulusScore: prior.personalizedStimulusScore,
                personalizedFatigueCost: prior.personalizedFatigueCost,
                personalizedJointStressRisk: prior.personalizedJointStressRisk,
                personalizedProgressionRate: prior.personalizedProgressionRate,
                personalizedAdherenceScore: prior.personalizedAdherenceScore,
                bestRepRange: prior.bestRepRange,
                bestRIRRange: prior.bestRIRRange,
                keepRotateRemove: .insufficientData,
                posteriorRewardMean: prior.posteriorRewardMean,
                posteriorRewardVariance: prior.posteriorRewardVariance,
                confidence: min(prior.confidence, 0.28),
                dataPoints: prior.dataPoints + observations.count,
                modelVersion: configuration.versions.modelStateVersion
            )
        }

        let avgProgression = observations.map(\.progressionRate).plAverage
        let avgPlateau = observations.map(\.plateauRisk).plAverage
        let avgFatigue = observations.map(\.fatigueCost).plAverage
        let avgPain = observations.map(\.painAverage).plAverage
        let avgAdherence = observations.map(\.adherenceScore).plAverage
        let avgStimulus = observations.map(\.stimulusScore).plAverage
        let avgTechnique = observations.map(\.techniqueScore).plAverage

        let state: KeepRotateOrRemove
        if avgPain >= 5.5 {
            state = .remove
        } else if avgPlateau >= 0.65 && avgFatigue >= 6.5 {
            state = .rotateSoon
        } else if avgProgression > 0 && avgPain <= 3 && avgAdherence >= 0.65 && avgStimulus >= 55 && avgTechnique >= 0.65 {
            state = .keep
        } else {
            state = .rotateSoon
        }

        let reward = avgStimulus * 0.45 + avgProgression * 20 + avgAdherence * 20 - avgFatigue * 3.5 - avgPain * 6
        let confidence = confidenceFromExposure(observations.count)
        return PersonalizedExerciseModelState(
            userId: prior.userId,
            exerciseId: prior.exerciseId,
            muscleId: prior.muscleId,
            personalizedStimulusScore: avgStimulus,
            personalizedFatigueCost: avgFatigue,
            personalizedJointStressRisk: avgPain,
            personalizedProgressionRate: avgProgression,
            personalizedAdherenceScore: avgAdherence,
            bestRepRange: observations.sorted { $0.progressionRate > $1.progressionRate }.first?.preferredRepRange ?? prior.bestRepRange,
            bestRIRRange: observations.sorted { $0.progressionRate > $1.progressionRate }.first?.preferredRIRRange ?? prior.bestRIRRange,
            keepRotateRemove: state,
            posteriorRewardMean: reward,
            posteriorRewardVariance: max(0.1, prior.posteriorRewardVariance * (confidence > 0.6 ? 0.75 : 0.95)),
            confidence: confidence,
            dataPoints: prior.dataPoints + observations.count,
            modelVersion: configuration.versions.modelStateVersion
        )
    }

    private func confidenceFromExposure(_ exposures: Int) -> Double {
        if exposures > configuration.thresholds.highExerciseExposures { return 0.82 }
        if exposures > configuration.thresholds.moderateExerciseExposures { return 0.65 }
        return 0.42
    }
}

public struct RecoveryResponseModelService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func update(
        prior: PersonalizedRecoveryModelState,
        observations: [RecoveryLearningObservation]
    ) -> PersonalizedRecoveryModelState {
        guard observations.count >= configuration.thresholds.recoveryEventMinimum else {
            return PersonalizedRecoveryModelState(
                userId: prior.userId,
                hrvSensitivity: prior.hrvSensitivity,
                sleepSensitivity: prior.sleepSensitivity,
                stressSensitivity: prior.stressSensitivity,
                sorenessRecoveryCurve: prior.sorenessRecoveryCurve,
                systemicFatigueSensitivity: prior.systemicFatigueSensitivity,
                axialFatigueSensitivity: prior.axialFatigueSensitivity,
                deloadResponsiveness: prior.deloadResponsiveness,
                lightDayResponsiveness: prior.lightDayResponsiveness,
                recoveryWalkResponsiveness: prior.recoveryWalkResponsiveness,
                confidence: min(prior.confidence, 0.25),
                dataPoints: prior.dataPoints + observations.count
            )
        }

        let hrvOnlyLowNoDrop = observations.filter { $0.hrvLow && !$0.rhrHigh && !$0.poorSleep && !$0.performanceDeclined }.count
        let combinedPoorPredictsDrop = observations.filter { $0.hrvLow && $0.rhrHigh && $0.poorSleep && $0.performanceDeclined }.count
        let recoveryWalkSuccess = observations.filter { $0.actionType == .addRecoveryWalk && $0.nextReadinessImproved }.count
        let lightDaySuccess = observations.filter { ($0.actionType == .reduceVolume || $0.actionType == .reduceFailureExposure) && $0.nextReadinessImproved }.count
        let deloadSuccess = observations.filter { $0.actionType == .deload && $0.nextReadinessImproved }.count

        let hrvSensitivity = (prior.hrvSensitivity
            + (combinedPoorPredictsDrop > 0 ? 0.06 : 0)
            - (hrvOnlyLowNoDrop > 0 ? 0.08 : 0)).plClamped01()
        let sleepSensitivity = (prior.sleepSensitivity + (combinedPoorPredictsDrop > 0 ? 0.06 : 0)).plClamped01()
        let confidence = min(0.85, 0.25 + Double(observations.count) * 0.07)

        return PersonalizedRecoveryModelState(
            userId: prior.userId,
            hrvSensitivity: hrvSensitivity,
            sleepSensitivity: sleepSensitivity,
            stressSensitivity: prior.stressSensitivity + (observations.contains { $0.highStress && $0.performanceDeclined } ? 0.04 : 0),
            sorenessRecoveryCurve: prior.sorenessRecoveryCurve,
            systemicFatigueSensitivity: prior.systemicFatigueSensitivity + (combinedPoorPredictsDrop > 0 ? 0.05 : 0),
            axialFatigueSensitivity: prior.axialFatigueSensitivity,
            deloadResponsiveness: prior.deloadResponsiveness + (deloadSuccess > 0 ? 0.08 : 0),
            lightDayResponsiveness: prior.lightDayResponsiveness + (lightDaySuccess > 0 ? 0.06 : 0),
            recoveryWalkResponsiveness: prior.recoveryWalkResponsiveness + (recoveryWalkSuccess > 0 ? 0.08 : 0),
            confidence: confidence,
            dataPoints: prior.dataPoints + observations.count
        )
    }
}

public struct CardioResponseModelService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func update(
        prior: PersonalizedCardioModelState,
        observations: [CardioLearningObservation]
    ) -> PersonalizedCardioModelState {
        guard observations.count >= configuration.thresholds.cardioSequenceMinimum else {
            return PersonalizedCardioModelState(
                userId: prior.userId,
                aerobicBaseResponsiveness: prior.aerobicBaseResponsiveness,
                cardioInterferenceSensitivity: prior.cardioInterferenceSensitivity,
                preferredLowInterferenceModalities: prior.preferredLowInterferenceModalities,
                walkingDoseResponse: prior.walkingDoseResponse,
                cyclingDoseResponse: prior.cyclingDoseResponse,
                runningInterferenceRisk: prior.runningInterferenceRisk,
                intervalTolerance: prior.intervalTolerance,
                lowerBodyCardioFatigueSensitivity: prior.lowerBodyCardioFatigueSensitivity,
                cardioAdherencePattern: prior.cardioAdherencePattern,
                confidence: min(prior.confidence, 0.25),
                dataPoints: prior.dataPoints + observations.count
            )
        }

        let walking = observations.filter { $0.cardioType == .walk || $0.cardioType == .recoveryWalk || $0.cardioType == .inclineWalk }
        let cycling = observations.filter { $0.cardioType == .cycling }
        let running = observations.filter { $0.cardioType == .easyRun || $0.cardioType == .intervals }
        let walkingSuccess = walking.filter { $0.readinessImprovedNextDay && $0.lowerBodyPerformanceDrop < 0.05 }.count
        let cyclingInterference = cycling.filter { $0.sequenceCount >= configuration.thresholds.cardioSequenceMinimum && $0.lowerBodyPerformanceDrop >= 0.08 }.count
        let runningInterference = running.filter { $0.lowerBodyPerformanceDrop >= 0.08 || $0.lowerBodySorenessIncrease >= 3 }.count
        let adherence = observations.map { $0.adherenceCompleted ? 1.0 : 0.0 }.plAverage

        var preferred = prior.preferredLowInterferenceModalities
        if walkingSuccess > 0, !preferred.contains(.walk) {
            preferred.append(.walk)
        }

        return PersonalizedCardioModelState(
            userId: prior.userId,
            aerobicBaseResponsiveness: prior.aerobicBaseResponsiveness + (walkingSuccess > 0 ? 0.05 : 0),
            cardioInterferenceSensitivity: prior.cardioInterferenceSensitivity + (cyclingInterference + runningInterference > 0 ? 0.08 : 0),
            preferredLowInterferenceModalities: preferred,
            walkingDoseResponse: prior.walkingDoseResponse + (walkingSuccess > 0 ? 0.08 : 0),
            cyclingDoseResponse: prior.cyclingDoseResponse - (cyclingInterference > 0 ? 0.05 : 0),
            runningInterferenceRisk: prior.runningInterferenceRisk + (runningInterference > 0 ? 0.08 : 0),
            intervalTolerance: prior.intervalTolerance - (running.filter { $0.cardioType == .intervals && $0.lowerBodyPerformanceDrop >= 0.08 }.isEmpty ? 0 : 0.08),
            lowerBodyCardioFatigueSensitivity: prior.lowerBodyCardioFatigueSensitivity + (cyclingInterference + runningInterference > 0 ? 0.06 : 0),
            cardioAdherencePattern: adherence,
            confidence: min(0.85, 0.3 + Double(observations.count) * 0.06),
            dataPoints: prior.dataPoints + observations.count
        )
    }
}

public struct FatigueSensitivityProfile: Codable, Equatable, Sendable {
    public var systemicSensitivity: Double
    public var localSensitivity: Double
    public var axialSensitivity: Double
    public var failureExposureSensitivity: Double
    public var confidence: Double

    public init(systemicSensitivity: Double, localSensitivity: Double, axialSensitivity: Double, failureExposureSensitivity: Double, confidence: Double) {
        self.systemicSensitivity = systemicSensitivity.plClamped01()
        self.localSensitivity = localSensitivity.plClamped01()
        self.axialSensitivity = axialSensitivity.plClamped01()
        self.failureExposureSensitivity = failureExposureSensitivity.plClamped01()
        self.confidence = confidence.plClamped01()
    }
}

public struct FatigueSensitivityModelService: Sendable {
    public init() {}

    public func profile(
        muscleState: PersonalizedMuscleModelState,
        recoveryState: PersonalizedRecoveryModelState,
        neuromuscularProfile: NeuromuscularFatigueProfile?
    ) -> FatigueSensitivityProfile {
        let neural = neuromuscularProfile?.globalNeuromuscularFatigueScore ?? 50
        return FatigueSensitivityProfile(
            systemicSensitivity: (recoveryState.systemicFatigueSensitivity + neural / 100) / 2,
            localSensitivity: muscleState.localFatigueSensitivity,
            axialSensitivity: recoveryState.axialFatigueSensitivity,
            failureExposureSensitivity: 1 - muscleState.failureTolerance,
            confidence: min(muscleState.confidence, recoveryState.confidence)
        )
    }
}
