import Foundation
import PT3Core

public struct PlateauDetectionService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func detectExercisePlateau(
        exerciseId: EntityID,
        targetMuscle: MuscleId,
        exposures: [PerformanceExposure],
        volumeReport: WeeklyMuscleVolumeReport,
        recoveryContext: RecoveryContext,
        readiness: ReadinessDecision
    ) -> PlateauEvent? {
        let relevant = exposures
            .filter { $0.exerciseId == exerciseId }
            .sorted { $0.date < $1.date }
        guard relevant.count >= configuration.plateau.minimumExerciseExposures else { return nil }
        guard relevant.allSatisfy({ $0.adherenceScore >= configuration.plateau.minimumAdherence }) else { return nil }
        guard !relevant.contains(where: \.hadDeloadConfounder) else { return nil }

        let rirReliability = rirReliability(relevant)
        guard rirReliability >= configuration.plateau.rirReliabilityMinimum else { return nil }

        let e1RMTrend = relativeTrend(relevant.map(\.estimatedOneRepMax))
        let repsTrend = repsAtComparableLoadTrend(relevant)
        let hasProgress = e1RMTrend > configuration.plateau.maxE1RMImprovementForPlateau
            || repsTrend > configuration.plateau.maxRepsAtLoadImprovementForPlateau
        guard !hasProgress else { return nil }

        let summary = volumeReport.summary(for: targetMuscle)
        let volumeStatus = summary?.status ?? .underdosed
        let cause = likelyCause(
            volumeStatus: volumeStatus,
            readiness: readiness,
            recoveryContext: recoveryContext,
            exposures: relevant,
            isSingleExercisePlateau: true
        )

        let actions = recommendedActions(cause: cause, exerciseId: exerciseId, muscleId: targetMuscle)
        let confidence = plateauConfidence(
            exposureCount: relevant.count,
            rirReliability: rirReliability,
            volumeReportConfidence: volumeReport.confidence,
            readinessConfidence: readiness.confidence
        )

        return PlateauEvent(
            scope: .exercise,
            confidence: confidence,
            exposuresWithoutProgress: relevant.count,
            performanceTrend: .stable,
            e1RMTrend: e1RMTrend,
            repsAtLoadTrend: repsTrend,
            rirReliability: rirReliability,
            volumeContext: volumeStatus,
            recoveryContext: readiness.classification,
            likelyCause: cause,
            recommendedActions: actions,
            targetExercise: exerciseId,
            targetMuscle: targetMuscle,
            explanation: explanation(
                exerciseId: exerciseId,
                muscleId: targetMuscle,
                exposures: relevant.count,
                e1RMTrend: e1RMTrend,
                repsTrend: repsTrend,
                cause: cause,
                volumeStatus: volumeStatus,
                readiness: readiness
            )
        )
    }

    public func detectMusclePlateau(
        muscleId: MuscleId,
        exposures: [PerformanceExposure],
        volumeReport: WeeklyMuscleVolumeReport,
        recoveryContext: RecoveryContext,
        readiness: ReadinessDecision
    ) -> PlateauEvent? {
        let relevant = exposures
            .filter { $0.muscleIds.contains(muscleId) }
            .sorted { $0.date < $1.date }
        guard relevant.count >= configuration.plateau.minimumMuscleExposures else { return nil }

        let grouped = Dictionary(grouping: relevant, by: \.exerciseId)
        let stalledExerciseCount = grouped.values.filter { exposureGroup in
            relativeTrend(exposureGroup.map(\.estimatedOneRepMax)) <= configuration.plateau.maxE1RMImprovementForPlateau
        }.count
        guard stalledExerciseCount >= 2 else { return nil }

        let summary = volumeReport.summary(for: muscleId)
        guard let summary, summary.status == .productive || summary.status == .high || summary.status == .excessive || summary.status == .recoveryLimited else {
            return nil
        }

        let cause = likelyCause(
            volumeStatus: summary.status,
            readiness: readiness,
            recoveryContext: recoveryContext,
            exposures: relevant,
            isSingleExercisePlateau: false
        )

        return PlateauEvent(
            scope: .muscle,
            confidence: plateauConfidence(
                exposureCount: relevant.count,
                rirReliability: rirReliability(relevant),
                volumeReportConfidence: volumeReport.confidence,
                readinessConfidence: readiness.confidence
            ),
            exposuresWithoutProgress: relevant.count,
            performanceTrend: .stable,
            e1RMTrend: relativeTrend(relevant.map(\.estimatedOneRepMax)),
            repsAtLoadTrend: repsAtComparableLoadTrend(relevant),
            rirReliability: rirReliability(relevant),
            volumeContext: summary.status,
            recoveryContext: readiness.classification,
            likelyCause: cause,
            recommendedActions: recommendedActions(cause: cause, exerciseId: nil, muscleId: muscleId),
            targetMuscle: muscleId,
            explanation: "\(muscleId) toont stagnatie over meerdere oefeningen; oorzaak: \(cause.rawValue)."
        )
    }

    private func likelyCause(
        volumeStatus: MuscleTargetStatus,
        readiness: ReadinessDecision,
        recoveryContext: RecoveryContext,
        exposures: [PerformanceExposure],
        isSingleExercisePlateau: Bool
    ) -> PlateauLikelyCause {
        let averagePain = exposures.compactMap(\.painScore).hsAverage ?? recoveryContext.painScore ?? 0
        let averageTechnique = exposures.compactMap(\.techniqueScore).hsAverage ?? 0.85

        if averagePain > configuration.readiness.highPain {
            return .jointStressLimited
        }
        if averageTechnique < 0.70 {
            return .techniqueLimited
        }
        if recoveryContext.energyPhase == .deficit || (recoveryContext.weightLossRatePercentPerWeek ?? 0) > configuration.readiness.aggressiveWeightLossPercent {
            if readiness.classification == .normal || readiness.classification == .caution {
                return .nutritionLimited
            }
        }
        if (volumeStatus == .high || volumeStatus == .excessive || volumeStatus == .recoveryLimited)
            && (readiness.classification == .low || readiness.classification == .deloadRecommended || readiness.classification == .caution) {
            return .recoveryLimited
        }
        if volumeStatus == .excessive {
            return .overdosed
        }
        if volumeStatus == .underdosed && (readiness.classification == .high || readiness.classification == .normal) {
            return .underdosed
        }
        if isSingleExercisePlateau && (readiness.classification == .high || readiness.classification == .normal) && (volumeStatus == .productive || volumeStatus == .high) {
            return .exerciseMismatch
        }
        if exposures.count <= configuration.plateau.oneBadSessionIsNormalVariationLimit {
            return .normalVariation
        }
        return .insufficientData
    }

    private func recommendedActions(
        cause: PlateauLikelyCause,
        exerciseId: EntityID?,
        muscleId: MuscleId
    ) -> [HypertrophyCoachAction] {
        switch cause {
        case .underdosed:
            return [HypertrophyCoachAction(label: "Voeg 1-2 effectieve sets toe", payload: ["muscleId": muscleId, "setDelta": "2"])]
        case .overdosed, .recoveryLimited:
            return [HypertrophyCoachAction(label: "Verlaag volume 10-30% en houd RIR 2-3", payload: ["muscleId": muscleId, "volumeMultiplier": "0.75"])]
        case .exerciseMismatch:
            return [HypertrophyCoachAction(label: "Roteer naar stabieler of beter passend resistance profile", payload: ["exerciseId": exerciseId ?? "", "muscleId": muscleId])]
        case .techniqueLimited:
            return [HypertrophyCoachAction(label: "Verlaag load en standaardiseer ROM/tempo", payload: ["exerciseId": exerciseId ?? "", "minimumTechniqueScore": "0.85"])]
        case .jointStressLimited:
            return [HypertrophyCoachAction(label: "Vervang door lagere gewrichtsstress", payload: ["exerciseId": exerciseId ?? "", "muscleId": muscleId])]
        case .nutritionLimited:
            return [HypertrophyCoachAction(label: "Behoud load, verlaag failure exposure en verwacht tragere progressie", payload: ["muscleId": muscleId, "failureExposure": "lower"])]
        case .normalVariation:
            return [HypertrophyCoachAction(label: "Nog niet aanpassen", payload: ["reason": "normalVariation"])]
        case .insufficientData:
            return [HypertrophyCoachAction(label: "Meer consistente exposures verzamelen", payload: ["muscleId": muscleId])]
        }
    }

    private func rirReliability(_ exposures: [PerformanceExposure]) -> Double {
        let values = exposures.compactMap(\.averageRIR)
        guard values.count >= max(2, exposures.count - 1), let average = values.hsAverage else { return 0.45 }
        let variance = values.reduce(0) { $0 + pow($1 - average, 2) } / Double(values.count)
        let standardDeviation = sqrt(variance)
        return (1 - standardDeviation / 3).hsClamped01()
    }

    private func relativeTrend(_ values: [Double]) -> Double {
        guard let first = values.first, let last = values.last, first > 0 else { return 0 }
        let best = values.max() ?? last
        return (max(best, last) - first) / first
    }

    private func repsAtComparableLoadTrend(_ exposures: [PerformanceExposure]) -> Double {
        guard let firstLoad = exposures.first?.loadKg else { return 0 }
        let comparable = exposures.filter { abs($0.loadKg - firstLoad) <= max(2.5, firstLoad * 0.03) }
        guard let first = comparable.first?.reps, let last = comparable.last?.reps, first > 0 else { return 0 }
        return Double(last - first) / Double(first)
    }

    private func plateauConfidence(
        exposureCount: Int,
        rirReliability: Double,
        volumeReportConfidence: Double,
        readinessConfidence: Double
    ) -> Double {
        let exposureConfidence = min(1, Double(exposureCount) / 6)
        return (0.25 + exposureConfidence * 0.25 + rirReliability * 0.2 + volumeReportConfidence * 0.15 + readinessConfidence * 0.15).hsClamped01()
    }

    private func explanation(
        exerciseId: EntityID,
        muscleId: MuscleId,
        exposures: Int,
        e1RMTrend: Double,
        repsTrend: Double,
        cause: PlateauLikelyCause,
        volumeStatus: MuscleTargetStatus,
        readiness: ReadinessDecision
    ) -> String {
        "\(exerciseId) voor \(muscleId) is \(exposures) exposures vlak: e1RM \(String(format: "%.1f", e1RMTrend * 100))%, reps-at-load \(String(format: "%.1f", repsTrend * 100))%. Volume \(volumeStatus.rawValue), readiness \(readiness.classification.rawValue). Waarschijnlijke oorzaak: \(cause.rawValue)."
    }
}
