import Foundation
import PT3Core

public struct RecommendationExplanationService: Sendable {
    public init() {}

    public func volumeReduction(
        muscleId: MuscleId,
        summary: MuscleVolumeSummary,
        readiness: ReadinessDecision,
        plateau: PlateauEvent?
    ) -> CoachRecommendation {
        let exposureText = plateau.map { "\($0.exposuresWithoutProgress) vlakke exposures" } ?? "geen progressiecontext"
        return CoachRecommendation(
            type: .volumeAdjustment,
            priority: 88,
            targetMuscle: muscleId,
            title: "Verlaag \(muscleId)-volume deze week",
            shortExplanation: "\(muscleId) zit \(summary.status.rawValue), \(exposureText), readiness is \(readiness.classification.rawValue) en recovery debt is \(String(format: "%.1f", summary.recoveryDebt)). Dit lijkt recovery-limited, niet underdosed.",
            detectedSignals: [
                "effective sets \(String(format: "%.1f", summary.effectiveSets))",
                "status \(summary.status.rawValue)",
                "readiness \(readiness.classification.rawValue)",
                "recovery debt \(String(format: "%.1f", summary.recoveryDebt))"
            ],
            recommendedAction: HypertrophyCoachAction(
                label: "Verwijder 2 sets en houd presses op RIR 2",
                payload: ["muscleId": muscleId, "setDelta": "-2", "minimumRIR": "2"]
            ),
            expectedEffect: "Minder lokale en systemische vermoeidheid zodat performance weer kan stijgen.",
            risk: .low,
            confidence: min(summary.target.currentStatus == .recoveryLimited ? 0.85 : 0.76, readiness.confidence),
            evidenceGrade: .moderateMetaAnalysis,
            alternativeActions: [
                HypertrophyCoachAction(label: "Behoud sets maar verlaag failure exposure", payload: ["minimumRIR": "3"])
            ]
        )
    }

    public func substitution(
        currentExerciseId: EntityID,
        candidate: ExerciseSubstitutionCandidate,
        muscleId: MuscleId,
        reason: PlateauLikelyCause?
    ) -> CoachRecommendation {
        CoachRecommendation(
            type: .exerciseSubstitution,
            priority: 82,
            targetMuscle: muscleId,
            targetExercise: currentExerciseId,
            title: "Vervang \(currentExerciseId) tijdelijk",
            shortExplanation: "De oefening stagneert, maar het doel is niet blind meer volume. \(candidate.expectedEffect) Signalen: \(candidate.detectedSignals.joined(separator: ", ")).",
            detectedSignals: candidate.detectedSignals + [reason?.rawValue ?? "substitution"],
            recommendedAction: HypertrophyCoachAction(
                label: "Vervang 4 weken door \(candidate.exerciseId)",
                payload: ["fromExerciseId": currentExerciseId, "toExerciseId": candidate.exerciseId]
            ),
            expectedEffect: candidate.expectedEffect,
            risk: candidate.risk,
            confidence: candidate.score,
            evidenceGrade: candidate.evidenceGrade,
            alternativeActions: [
                HypertrophyCoachAction(label: "Behoud oefening maar verhoog RIR en standaardiseer ROM", payload: ["minimumRIR": "2"])
            ]
        )
    }

    public func lengthenedStimulus(
        muscleId: MuscleId,
        summary: MuscleVolumeSummary,
        candidateExerciseIds: [EntityID]
    ) -> CoachRecommendation {
        CoachRecommendation(
            type: .lengthenedStimulusAdjustment,
            priority: 70,
            targetMuscle: muscleId,
            title: "Meer lengthened \(muscleId)-stimulus",
            shortExplanation: "\(muscleId)-volume is \(summary.status.rawValue), maar de lengthened ratio is \(String(format: "%.0f", summary.lengthenedStimulusRatio * 100))% versus target \(String(format: "%.0f", summary.target.lengthenedStimulusTargetRatio * 100))%. Voeg geen willekeurig volume toe; verander de prikkelkwaliteit.",
            detectedSignals: [
                "lengthened ratio \(String(format: "%.2f", summary.lengthenedStimulusRatio))",
                "target \(String(format: "%.2f", summary.target.lengthenedStimulusTargetRatio))"
            ],
            recommendedAction: HypertrophyCoachAction(
                label: candidateExerciseIds.isEmpty ? "Swap naar lengthened-biased variant" : "Overweeg \(candidateExerciseIds.prefix(2).joined(separator: " of "))",
                payload: ["muscleId": muscleId]
            ),
            expectedEffect: "Meer long-muscle-length stimulus zonder total effective sets blind te verhogen.",
            risk: .low,
            confidence: 0.70,
            evidenceGrade: .emergingHumanEvidence
        )
    }

    public func deload(readiness: ReadinessDecision) -> CoachRecommendation {
        CoachRecommendation(
            type: .deload,
            priority: 96,
            title: "Plan een deload/light week",
            shortExplanation: readiness.explanation,
            detectedSignals: readiness.blockingSignals,
            recommendedAction: HypertrophyCoachAction(
                label: "Volume 40-60% omlaag, load 5-15% omlaag, geen failure",
                payload: ["volumeModifier": "\(readiness.volumeModifier)", "intensityModifier": "\(readiness.intensityModifier)", "failureExposureModifier": "\(readiness.failureExposureModifier)"]
            ),
            expectedEffect: "Herstel debt laten dalen zonder bewegingen te verliezen.",
            risk: .low,
            confidence: readiness.confidence,
            evidenceGrade: .moderateMetaAnalysis
        )
    }

    public func advancedMethodsBlocked(muscleId: MuscleId, reason: String) -> CoachRecommendation {
        CoachRecommendation(
            type: .advancedMethodPolicy,
            priority: 68,
            targetMuscle: muscleId,
            title: "Geen advanced methods voor \(muscleId)",
            shortExplanation: reason,
            detectedSignals: [reason],
            recommendedAction: HypertrophyCoachAction(label: "Gebruik normale straight sets met techniekfocus"),
            expectedEffect: "Lagere fatigue cost met vergelijkbare bruikbare hypertrofieprikkel.",
            risk: .low,
            confidence: 0.78,
            evidenceGrade: .coachingHeuristic
        )
    }
}
