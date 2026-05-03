import Foundation
import PT3Core

public struct MesocycleAdjustmentService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func adjustmentPlan(
        weekNumber: Int,
        volumeReport: WeeklyMuscleVolumeReport,
        readiness: ReadinessDecision,
        plateauEvents: [PlateauEvent] = []
    ) -> MesocycleAdjustmentPlan {
        var adjustments: [PlannedExerciseAdjustment] = []
        var recommendations: [CoachRecommendation] = []

        for summary in volumeReport.summaries {
            if summary.status == .underdosed {
                if readiness.classification == .high || readiness.classification == .normal {
                    let adjustment = PlannedExerciseAdjustment(
                        type: .addSets,
                        muscleId: summary.muscleId,
                        setDelta: configuration.mesocycle.addSetIncrement,
                        explanation: "\(summary.muscleId) zit onder target en recovery is \(readiness.classification.rawValue); voeg 1-2 sets/week toe."
                    )
                    adjustments.append(adjustment)
                    recommendations.append(recommendation(
                        type: .volumeAdjustment,
                        priority: 62,
                        muscleId: summary.muscleId,
                        title: "Voeg volume toe voor \(summary.muscleId)",
                        explanation: "De spier zit onder adaptive target, terwijl readiness niet recovery-limited is.",
                        action: "Voeg \(configuration.mesocycle.addSetIncrement) sets toe deze week.",
                        evidence: .moderateMetaAnalysis,
                        confidence: min(volumeReport.confidence, readiness.confidence)
                    ))
                } else {
                    adjustments.append(PlannedExerciseAdjustment(
                        type: .maintain,
                        muscleId: summary.muscleId,
                        explanation: "\(summary.muscleId) is underdosed, maar recovery is \(readiness.classification.rawValue); geen volume toevoegen, eerst systemic fatigue of oefeningskwaliteit verbeteren."
                    ))
                }
            }

            if summary.status == .high || summary.status == .excessive || summary.status == .recoveryLimited {
                if summary.performanceTrend == .improving && readiness.classification != .low && readiness.classification != .deloadRecommended {
                    adjustments.append(PlannedExerciseAdjustment(
                        type: .maintain,
                        muscleId: summary.muscleId,
                        explanation: "\(summary.muscleId) zit hoog, maar progressie loopt; behoud volume en voeg niets toe."
                    ))
                } else {
                    let multiplier = summary.status == .excessive ? 0.70 : 0.85
                    adjustments.append(PlannedExerciseAdjustment(
                        type: .removeSets,
                        muscleId: summary.muscleId,
                        setDelta: -2,
                        volumeMultiplier: multiplier,
                        rirFloor: 2,
                        explanation: "\(summary.muscleId) zit \(summary.status.rawValue) en progressie/recovery is niet sterk; verlaag volume 10-30%."
                    ))
                    recommendations.append(recommendation(
                        type: .volumeAdjustment,
                        priority: summary.status == .excessive ? 86 : 74,
                        muscleId: summary.muscleId,
                        title: "Verlaag \(summary.muscleId)-volume",
                        explanation: "Volume is \(summary.status.rawValue), trend is \(summary.performanceTrend.rawValue), readiness is \(readiness.classification.rawValue).",
                        action: "Verlaag volume naar \(Int(multiplier * 100))% en houd sets op minimaal RIR 2.",
                        evidence: .moderateMetaAnalysis,
                        confidence: min(volumeReport.confidence, readiness.confidence)
                    ))
                }
            }

            if summary.effectiveSets > 0 && summary.lengthenedStimulusRatio < summary.target.lengthenedStimulusTargetRatio {
                adjustments.append(PlannedExerciseAdjustment(
                    type: .substituteExercise,
                    muscleId: summary.muscleId,
                    explanation: "\(summary.muscleId) heeft te weinig lengthened stimulus (\(String(format: "%.0f", summary.lengthenedStimulusRatio * 100))%). Swap of voeg een lengthened-biased variant toe."
                ))
                recommendations.append(recommendation(
                    type: .lengthenedStimulusAdjustment,
                    priority: 66,
                    muscleId: summary.muscleId,
                    title: "Meer lengthened stimulus voor \(summary.muscleId)",
                    explanation: "Total stimulus is niet het probleem; de long-muscle-length ratio ligt onder target.",
                    action: "Vervang een mid/shortened-biased oefening door een lengthened-biased variant.",
                    evidence: .emergingHumanEvidence,
                    confidence: volumeReport.confidence * 0.9
                ))
            }

            if summary.sessions.contains(where: { $0.fractionalSets > summary.target.perSessionHardCap }) {
                adjustments.append(PlannedExerciseAdjustment(
                    type: .redistributeVolume,
                    muscleId: summary.muscleId,
                    explanation: "\(summary.muscleId) overschrijdt de per-session hard cap; verdeel volume over frequentie voordat je sets verhoogt."
                ))
            }

            if summary.advancedMethodExposure > 0 && !advancedMethodsAllowed(readiness: readiness, summary: summary, painScore: nil, techniqueScore: summary.averageRIR == nil ? 0.8 : 0.9) {
                adjustments.append(PlannedExerciseAdjustment(
                    type: .blockAdvancedMethods,
                    muscleId: summary.muscleId,
                    explanation: "Advanced methods geblokkeerd door readiness/volume/fatigue context."
                ))
            }
        }

        for plateau in plateauEvents {
            switch plateau.likelyCause {
            case .recoveryLimited, .overdosed:
                adjustments.append(PlannedExerciseAdjustment(
                    type: .removeSets,
                    muscleId: plateau.targetMuscle,
                    exerciseId: plateau.targetExercise,
                    setDelta: -2,
                    volumeMultiplier: 0.75,
                    rirFloor: 2,
                    explanation: "Plateau lijkt \(plateau.likelyCause.rawValue); reduceer volume voordat je oefening wisselt."
                ))
            case .exerciseMismatch, .jointStressLimited:
                adjustments.append(PlannedExerciseAdjustment(
                    type: .substituteExercise,
                    muscleId: plateau.targetMuscle,
                    exerciseId: plateau.targetExercise,
                    explanation: "Plateau wijst naar \(plateau.likelyCause.rawValue); kies biomechanisch passender alternatief."
                ))
            case .underdosed:
                adjustments.append(PlannedExerciseAdjustment(
                    type: .addSets,
                    muscleId: plateau.targetMuscle,
                    setDelta: 2,
                    explanation: "Plateau met laag volume en goede recovery; verhoog volume licht."
                ))
            case .techniqueLimited:
                adjustments.append(PlannedExerciseAdjustment(
                    type: .adjustFailureExposure,
                    muscleId: plateau.targetMuscle,
                    exerciseId: plateau.targetExercise,
                    rirFloor: 2,
                    explanation: "Plateau lijkt technisch gelimiteerd; houd RIR hoger en standaardiseer ROM."
                ))
            case .nutritionLimited, .normalVariation, .insufficientData:
                break
            }
        }

        if readiness.classification == .deloadRecommended {
            adjustments.append(PlannedExerciseAdjustment(
                type: .deload,
                volumeMultiplier: configuration.mesocycle.deloadVolumeModifier,
                rirFloor: 4,
                explanation: "Deload door multi-signal readiness: volume 40-60% omlaag, load 5-15% omlaag, geen failure."
            ))
        }

        return MesocycleAdjustmentPlan(
            weekNumber: weekNumber,
            adjustments: coalesce(adjustments),
            recommendations: recommendations.sorted { $0.priority > $1.priority },
            confidence: min(volumeReport.confidence, readiness.confidence)
        )
    }

    public func apply(
        _ adjustmentPlan: MesocycleAdjustmentPlan,
        to plan: WorkoutPlan,
        stimulusProfilesByExerciseId: [EntityID: [ExerciseStimulusProfile]]
    ) -> WorkoutPlan {
        var adjusted = plan
        adjusted.templateDays = plan.templateDays.map { day in
            var day = day
            day.exercises = day.exercises.map { templateExercise in
                var exercise = templateExercise
                let matchingAdjustments = adjustmentPlan.adjustments.filter { adjustment in
                    if adjustment.exerciseId == exercise.exerciseId { return true }
                    guard let muscleId = adjustment.muscleId else { return false }
                    return stimulusProfilesByExerciseId[exercise.exerciseId]?.contains(where: { $0.muscleId == muscleId && $0.role == .primary }) == true
                }
                for adjustment in matchingAdjustments {
                    switch adjustment.type {
                    case .addSets:
                        exercise.targetSets = min(exercise.targetSets + max(0, adjustment.setDelta), 6)
                    case .removeSets:
                        exercise.targetSets = max(1, exercise.targetSets + min(0, adjustment.setDelta))
                    case .deload:
                        exercise.targetSets = max(1, Int(Double(exercise.targetSets) * adjustment.volumeMultiplier))
                        exercise.targetRIR = max(exercise.targetRIR, adjustment.rirFloor ?? 4)
                    case .adjustFailureExposure, .blockAdvancedMethods:
                        if let rirFloor = adjustment.rirFloor {
                            exercise.targetRIR = max(exercise.targetRIR, rirFloor)
                        }
                    case .maintain, .redistributeVolume, .substituteExercise, .adjustFrequency:
                        break
                    }
                }
                return exercise
            }
            return day
        }
        return adjusted
    }

    public func advancedMethodsAllowed(
        readiness: ReadinessDecision,
        summary: MuscleVolumeSummary,
        painScore: Double?,
        techniqueScore: Double?
    ) -> Bool {
        if readiness.classification == .low || readiness.classification == .deloadRecommended { return false }
        if summary.status == .high || summary.status == .excessive || summary.status == .recoveryLimited { return false }
        if (painScore ?? 0) > configuration.advancedMethods.maxPainScore { return false }
        if let techniqueScore = techniqueScore, techniqueScore < configuration.advancedMethods.minTechniqueScore { return false }
        return true
    }

    private func recommendation(
        type: HypertrophyRecommendationType,
        priority: Int,
        muscleId: MuscleId?,
        title: String,
        explanation: String,
        action: String,
        evidence: EvidenceGrade,
        confidence: Double
    ) -> CoachRecommendation {
        CoachRecommendation(
            type: type,
            priority: priority,
            targetMuscle: muscleId,
            title: title,
            shortExplanation: explanation,
            detectedSignals: [explanation],
            recommendedAction: HypertrophyCoachAction(label: action),
            expectedEffect: "Betere stimulus-to-fatigue verhouding binnen natural recovery constraints.",
            risk: .low,
            confidence: confidence,
            evidenceGrade: evidence
        )
    }

    private func coalesce(_ adjustments: [PlannedExerciseAdjustment]) -> [PlannedExerciseAdjustment] {
        var seen = Set<String>()
        return adjustments.filter { adjustment in
            let key = "\(adjustment.type.rawValue)-\(adjustment.muscleId ?? "all")-\(adjustment.exerciseId ?? "none")"
            return seen.insert(key).inserted
        }
    }
}
