import Foundation
import PT3Core

public struct ExerciseSubstitutionService: Sendable {
    private let configuration: HypertrophyScienceConfiguration
    private let resistanceProfileService: ResistanceProfileService

    public init(
        configuration: HypertrophyScienceConfiguration = .advancedNatural,
        resistanceProfileService: ResistanceProfileService = ResistanceProfileService()
    ) {
        self.configuration = configuration
        self.resistanceProfileService = resistanceProfileService
    }

    public func candidates(
        request: ExerciseSubstitutionRequest,
        exercisesById: [EntityID: PT3Core.Exercise],
        biomechanicsByExerciseId: [EntityID: ExerciseBiomechanics],
        stimulusProfilesByExerciseId: [EntityID: [ExerciseStimulusProfile]],
        limit: Int = 5
    ) -> [ExerciseSubstitutionCandidate] {
        guard let currentExercise = exercisesById[request.currentExerciseId] else { return [] }
        let currentBio = request.currentBiomechanics ?? biomechanicsByExerciseId[request.currentExerciseId]

        return request.candidateExerciseIds
            .filter { $0 != request.currentExerciseId }
            .compactMap { candidateId -> ExerciseSubstitutionCandidate? in
                guard let candidate = exercisesById[candidateId],
                      let candidateBio = biomechanicsByExerciseId[candidateId],
                      hardFiltersPass(
                        candidate: candidate,
                        candidateBio: candidateBio,
                        currentBio: currentBio,
                        request: request,
                        profiles: stimulusProfilesByExerciseId[candidateId] ?? []
                      )
                else { return nil }

                let candidateProfiles = stimulusProfilesByExerciseId[candidateId] ?? []
                let score = scoreCandidate(
                    currentExercise: currentExercise,
                    currentBio: currentBio,
                    candidate: candidate,
                    candidateBio: candidateBio,
                    candidateProfiles: candidateProfiles,
                    request: request
                )
                guard score.score >= configuration.substitution.minimumCandidateScore else { return nil }
                return score
            }
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0 }
    }

    public func bestCandidate(
        request: ExerciseSubstitutionRequest,
        exercisesById: [EntityID: PT3Core.Exercise],
        biomechanicsByExerciseId: [EntityID: ExerciseBiomechanics],
        stimulusProfilesByExerciseId: [EntityID: [ExerciseStimulusProfile]]
    ) -> ExerciseSubstitutionCandidate? {
        candidates(
            request: request,
            exercisesById: exercisesById,
            biomechanicsByExerciseId: biomechanicsByExerciseId,
            stimulusProfilesByExerciseId: stimulusProfilesByExerciseId,
            limit: 1
        ).first
    }

    private func hardFiltersPass(
        candidate: PT3Core.Exercise,
        candidateBio: ExerciseBiomechanics,
        currentBio: ExerciseBiomechanics?,
        request: ExerciseSubstitutionRequest,
        profiles: [ExerciseStimulusProfile]
    ) -> Bool {
        guard profiles.contains(where: { $0.muscleId == request.targetMuscleId && $0.role == .primary }) else {
            return false
        }
        guard candidate.equipment.contains(where: { request.availableEquipment.contains($0) || $0 == .bodyweight || $0 == .other }) else {
            return false
        }
        if !request.userCanPerform.isEmpty && !request.userCanPerform.contains(candidate.id) {
            return false
        }
        if request.preferLowerJointStress, let currentBio {
            guard candidateBio.maxJointStress <= currentBio.maxJointStress + configuration.substitution.acceptableJointStressBuffer else {
                return false
            }
        }
        if violatesInjuryConstraints(candidateBio: candidateBio, constraints: request.injuryConstraints) {
            return false
        }
        return true
    }

    private func scoreCandidate(
        currentExercise: PT3Core.Exercise,
        currentBio: ExerciseBiomechanics?,
        candidate: PT3Core.Exercise,
        candidateBio: ExerciseBiomechanics,
        candidateProfiles: [ExerciseStimulusProfile],
        request: ExerciseSubstitutionRequest
    ) -> ExerciseSubstitutionCandidate {
        var score = 0.0
        var signals: [String] = []

        let targetProfile = candidateProfiles.first { $0.muscleId == request.targetMuscleId }
        if targetProfile?.role == .primary {
            score += 0.26
            signals.append("zelfde primaire targetspier")
        }
        if let targetProfile = targetProfile, targetProfile.contributionCoefficient >= 0.70 {
            score += 0.12
            signals.append("hoge target-bijdrage")
        }
        if regionalBiasMatches(currentExercise: currentExercise, candidate: candidate, targetProfile: targetProfile) {
            score += 0.08
            signals.append("regionale bias past")
        }
        if let currentBio {
            let complementScore = resistanceProfileService.profileComplements(
                current: currentBio,
                candidate: candidateBio,
                needsLengthened: request.preferLengthenedStimulus
            )
            score += complementScore * 0.22
            if complementScore > 0.18 {
                signals.append("resistance profile complementeert huidige prikkel")
            }
        } else if request.preferLengthenedStimulus && resistanceProfileService.isLengthenedBiased(candidateBio) {
            score += 0.14
            signals.append("meer lengthened stimulus")
        }

        if request.preferLengthenedStimulus && resistanceProfileService.isLengthenedBiased(candidateBio) {
            score += 0.14
            signals.append("lengthened-biased alternatief")
        }
        if let currentBio = currentBio, candidateBio.maxJointStress < currentBio.maxJointStress {
            score += min(0.12, (currentBio.maxJointStress - candidateBio.maxJointStress) * 0.03)
            signals.append("lagere gewrichtsstress")
        }
        if let currentBio = currentBio, candidateBio.stabilityDemand < currentBio.stabilityDemand {
            score += min(0.12, (currentBio.stabilityDemand - candidateBio.stabilityDemand) * 0.03)
            signals.append("stabieler")
        }
        if let currentBio = currentBio, candidateBio.lowerBackFatigue < currentBio.lowerBackFatigue {
            score += min(0.08, (currentBio.lowerBackFatigue - candidateBio.lowerBackFatigue) * 0.025)
            signals.append("minder lower-back fatigue")
        }
        if candidateBio.targetMuscleIsolation > (currentBio?.targetMuscleIsolation ?? 5) {
            score += 0.08
            signals.append("targetspier centraler")
        }

        let history = request.responseHistory[candidate.id]
        if let history {
            switch history.performanceTrend {
            case .improving:
                score += 0.08
                signals.append("eerdere respons positief")
            case .declining:
                score -= 0.08
                signals.append("eerdere respons zwak")
            case .stable, .noisy, .insufficientData:
                break
            }
            score += (history.userPreferenceScore - 0.5) * 0.08
            score += (history.adherenceScore - 0.5) * 0.06
            if history.averagePainScore > configuration.substitution.highPainScore { score -= 0.12 }
        } else {
            score += 0.03
            signals.append("nieuw genoeg zonder random rotatie")
        }

        if request.preferLowerStabilityDemand && (candidate.equipment.contains(.machine) || candidate.equipment.contains(.cable) || candidate.equipment.contains(.smithMachine)) {
            score += 0.08
            signals.append("machine/kabel past bij stabiliteitslimiter")
        }

        let risk: RecommendationRisk = candidateBio.maxJointStress >= 6 ? .moderate : .low
        let expected = expectedEffect(signals: signals, reason: request.reason)
        return ExerciseSubstitutionCandidate(
            exerciseId: candidate.id,
            score: score.hsClamped01(),
            detectedSignals: signals.hsUniquedPreservingOrder(),
            expectedEffect: expected,
            risk: risk,
            evidenceGrade: .coachingHeuristic
        )
    }

    private func violatesInjuryConstraints(candidateBio: ExerciseBiomechanics, constraints: [String]) -> Bool {
        let lowered = constraints.map { $0.lowercased() }
        if lowered.contains(where: { $0.contains("shoulder") }) && candidateBio.jointStressShoulder >= 6 { return true }
        if lowered.contains(where: { $0.contains("elbow") }) && candidateBio.jointStressElbow >= 6 { return true }
        if lowered.contains(where: { $0.contains("knee") }) && candidateBio.jointStressKnee >= 6 { return true }
        if lowered.contains(where: { $0.contains("lumbar") || $0.contains("back") }) && candidateBio.jointStressLumbar >= 6 { return true }
        return false
    }

    private func regionalBiasMatches(
        currentExercise: PT3Core.Exercise,
        candidate: PT3Core.Exercise,
        targetProfile: ExerciseStimulusProfile?
    ) -> Bool {
        guard let targetProfile else { return false }
        if currentExercise.substitutionGroupId == candidate.substitutionGroupId { return true }
        return targetProfile.regionalBias != .unknown && targetProfile.regionalBias != .none
    }

    private func expectedEffect(signals: [String], reason: PlateauLikelyCause?) -> String {
        if reason == .jointStressLimited {
            return "Vergelijkbare targetspierprikkel met minder pijn- en gewrichtsruis."
        }
        if reason == .exerciseMismatch {
            return "Meer bruikbare reps doordat stabiliteit of resistance profile beter bij de targetspier past."
        }
        if signals.contains("lengthened-biased alternatief") {
            return "Meer long-muscle-length stimulus zonder total volume blind te verhogen."
        }
        return "Zelfde hypertrofiedoel met een betere stimulus-to-fatigue verhouding."
    }
}
