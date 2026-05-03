import Foundation
import PT3Core

public struct HypertrophyCoachEngineInput: Sendable {
    public var userId: EntityID
    public var recoveryContext: RecoveryContext
    public var scoredSets: [ScoredSetStimulus]
    public var performanceExposures: [PerformanceExposure]
    public var weekStart: Date
    public var weekEnd: Date
    public var currentPlan: WorkoutPlan?
    public var exercisesById: [EntityID: PT3Core.Exercise]
    public var muscleMapsByExerciseId: [EntityID: [ExerciseMuscleMap]]
    public var availableEquipment: [Equipment]
    public var injuryConstraints: [String]

    public init(
        userId: EntityID,
        recoveryContext: RecoveryContext,
        scoredSets: [ScoredSetStimulus],
        performanceExposures: [PerformanceExposure],
        weekStart: Date,
        weekEnd: Date,
        currentPlan: WorkoutPlan? = nil,
        exercisesById: [EntityID: PT3Core.Exercise],
        muscleMapsByExerciseId: [EntityID: [ExerciseMuscleMap]],
        availableEquipment: [Equipment] = Equipment.allCases,
        injuryConstraints: [String] = []
    ) {
        self.userId = userId
        self.recoveryContext = recoveryContext
        self.scoredSets = scoredSets
        self.performanceExposures = performanceExposures
        self.weekStart = weekStart
        self.weekEnd = weekEnd
        self.currentPlan = currentPlan
        self.exercisesById = exercisesById
        self.muscleMapsByExerciseId = muscleMapsByExerciseId
        self.availableEquipment = availableEquipment
        self.injuryConstraints = injuryConstraints
    }
}

public struct HypertrophyCoachEngineOutput: Sendable {
    public var readiness: ReadinessDecision
    public var volumeReport: WeeklyMuscleVolumeReport
    public var plateauEvents: [PlateauEvent]
    public var mesocycleAdjustmentPlan: MesocycleAdjustmentPlan
    public var adjustedPlan: WorkoutPlan?
    public var recommendations: [CoachRecommendation]
    public var evidenceRules: [EvidenceRule]

    public init(
        readiness: ReadinessDecision,
        volumeReport: WeeklyMuscleVolumeReport,
        plateauEvents: [PlateauEvent],
        mesocycleAdjustmentPlan: MesocycleAdjustmentPlan,
        adjustedPlan: WorkoutPlan?,
        recommendations: [CoachRecommendation],
        evidenceRules: [EvidenceRule]
    ) {
        self.readiness = readiness
        self.volumeReport = volumeReport
        self.plateauEvents = plateauEvents
        self.mesocycleAdjustmentPlan = mesocycleAdjustmentPlan
        self.adjustedPlan = adjustedPlan
        self.recommendations = recommendations
        self.evidenceRules = evidenceRules
    }
}

public struct HypertrophyCoachEngine: Sendable {
    private let configuration: HypertrophyScienceConfiguration
    private let evidenceRegistry: EvidenceRuleRegistry
    private let stimulusScoring: StimulusScoringService
    private let volumeService: MuscleVolumeService
    private let resistanceProfileService: ResistanceProfileService
    private let readinessService: RecoveryReadinessService
    private let plateauService: PlateauDetectionService
    private let substitutionService: ExerciseSubstitutionService
    private let mesocycleService: MesocycleAdjustmentService
    private let explanationService: RecommendationExplanationService

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
        evidenceRegistry = EvidenceRuleRegistry()
        stimulusScoring = StimulusScoringService(configuration: configuration)
        volumeService = MuscleVolumeService(configuration: configuration)
        resistanceProfileService = ResistanceProfileService(configuration: configuration)
        readinessService = RecoveryReadinessService(configuration: configuration)
        plateauService = PlateauDetectionService(configuration: configuration)
        substitutionService = ExerciseSubstitutionService(configuration: configuration)
        mesocycleService = MesocycleAdjustmentService(configuration: configuration)
        explanationService = RecommendationExplanationService()
    }

    public func scoreWorkoutSet(
        exercise: PT3Core.Exercise,
        muscleMaps: [ExerciseMuscleMap],
        set: WorkoutSet,
        readiness: ReadinessDecision? = nil
    ) -> [ScoredSetStimulus] {
        let biomechanics = resistanceProfileService.biomechanics(for: exercise)
        let profiles = resistanceProfileService.stimulusProfiles(for: exercise, muscleMaps: muscleMaps)
        return profiles.map { profile in
            let input = SetStimulusInput(
                exerciseId: exercise.id,
                muscleId: profile.muscleId,
                setType: HypertrophySetType(coreSetType: set.setType),
                loadKg: set.loadKg,
                reps: set.reps,
                rir: set.rir,
                rpe: set.rpe,
                tempoEccentric: Double(set.tempo.eccentric),
                tempoConcentric: Double(set.tempo.concentric),
                romQualityScore: (set.romQualityScore ?? 10) / 10,
                techniqueScore: (set.techniqueScore ?? 10) / 10,
                painScore: set.painScore ?? 0,
                isWarmup: set.setType == .warmup,
                isLengthenedPartial: set.setType == .lengthenedPartial,
                isDropSet: set.setType == .dropSet,
                isRestPause: set.setType == .restPause,
                isMyoRep: set.setType == .myoRep,
                restSeconds: set.restSeconds,
                completedAt: set.completedAt ?? Date()
            )
            let output = stimulusScoring.score(
                input: input,
                stimulusProfile: profile,
                biomechanics: biomechanics,
                readiness: readiness
            )
            return ScoredSetStimulus(
                exerciseId: exercise.id,
                muscleId: profile.muscleId,
                input: input,
                profile: profile,
                biomechanics: biomechanics,
                output: output
            )
        }
    }

    public func analyze(input: HypertrophyCoachEngineInput) async -> HypertrophyCoachEngineOutput {
        let readiness = readinessService.calculateDecision(context: input.recoveryContext)
        let volumeReport = volumeService.calculateWeeklyVolume(
            scoredSets: input.scoredSets,
            weekStart: input.weekStart,
            weekEnd: input.weekEnd,
            recoveryDecision: readiness
        )

        let exerciseIds = Set(input.performanceExposures.map(\.exerciseId))
        var plateaus: [PlateauEvent] = []
        for exerciseId in exerciseIds {
            let targetMuscle = input.performanceExposures.first(where: { $0.exerciseId == exerciseId })?.muscleIds.first
            if let targetMuscle = targetMuscle {
                if let plateau = plateauService.detectExercisePlateau(
                    exerciseId: exerciseId,
                    targetMuscle: targetMuscle,
                    exposures: input.performanceExposures,
                    volumeReport: volumeReport,
                    recoveryContext: input.recoveryContext,
                    readiness: readiness
                ) {
                    plateaus.append(plateau)
                }
            }
        }

        let mesocyclePlan = mesocycleService.adjustmentPlan(
            weekNumber: 1,
            volumeReport: volumeReport,
            readiness: readiness,
            plateauEvents: plateaus
        )

        let biomechanicsById = Dictionary(uniqueKeysWithValues: input.exercisesById.values.map {
            ($0.id, resistanceProfileService.biomechanics(for: $0))
        })
        let stimulusProfilesById = Dictionary(uniqueKeysWithValues: input.exercisesById.values.map { exercise in
            (exercise.id, resistanceProfileService.stimulusProfiles(for: exercise, muscleMaps: input.muscleMapsByExerciseId[exercise.id] ?? []))
        })

        let adjustedPlan = input.currentPlan.map {
            mesocycleService.apply(mesocyclePlan, to: $0, stimulusProfilesByExerciseId: stimulusProfilesById)
        }

        let recommendations = buildRecommendations(
            readiness: readiness,
            volumeReport: volumeReport,
            plateaus: plateaus,
            input: input,
            biomechanicsById: biomechanicsById,
            stimulusProfilesById: stimulusProfilesById,
            mesocycleRecommendations: mesocyclePlan.recommendations
        )

        return HypertrophyCoachEngineOutput(
            readiness: readiness,
            volumeReport: volumeReport,
            plateauEvents: plateaus,
            mesocycleAdjustmentPlan: mesocyclePlan,
            adjustedPlan: adjustedPlan,
            recommendations: recommendations,
            evidenceRules: evidenceRegistry.userFacingRules()
        )
    }

    private func buildRecommendations(
        readiness: ReadinessDecision,
        volumeReport: WeeklyMuscleVolumeReport,
        plateaus: [PlateauEvent],
        input: HypertrophyCoachEngineInput,
        biomechanicsById: [EntityID: ExerciseBiomechanics],
        stimulusProfilesById: [EntityID: [ExerciseStimulusProfile]],
        mesocycleRecommendations: [CoachRecommendation]
    ) -> [CoachRecommendation] {
        var recommendations = mesocycleRecommendations

        if readiness.classification == .deloadRecommended {
            recommendations.append(explanationService.deload(readiness: readiness))
        }

        for plateau in plateaus {
            guard let muscleId = plateau.targetMuscle,
                  let summary = volumeReport.summary(for: muscleId)
            else { continue }

            if plateau.likelyCause == .recoveryLimited || plateau.likelyCause == .overdosed {
                recommendations.append(explanationService.volumeReduction(
                    muscleId: muscleId,
                    summary: summary,
                    readiness: readiness,
                    plateau: plateau
                ))
            }

            if let exerciseId = plateau.targetExercise,
               plateau.likelyCause == .exerciseMismatch || plateau.likelyCause == .jointStressLimited || plateau.likelyCause == .techniqueLimited {
                let request = ExerciseSubstitutionRequest(
                    currentExerciseId: exerciseId,
                    targetMuscleId: muscleId,
                    candidateExerciseIds: Array(input.exercisesById.keys),
                    availableEquipment: input.availableEquipment,
                    injuryConstraints: input.injuryConstraints,
                    reason: plateau.likelyCause,
                    currentMuscleVolume: summary,
                    currentBiomechanics: biomechanicsById[exerciseId],
                    preferLengthenedStimulus: summary.lengthenedStimulusRatio < summary.target.lengthenedStimulusTargetRatio,
                    preferLowerJointStress: plateau.likelyCause == .jointStressLimited,
                    preferLowerStabilityDemand: plateau.likelyCause == .exerciseMismatch
                )
                if let candidate = substitutionService.bestCandidate(
                    request: request,
                    exercisesById: input.exercisesById,
                    biomechanicsByExerciseId: biomechanicsById,
                    stimulusProfilesByExerciseId: stimulusProfilesById
                ) {
                    recommendations.append(explanationService.substitution(
                        currentExerciseId: exerciseId,
                        candidate: candidate,
                        muscleId: muscleId,
                        reason: plateau.likelyCause
                    ))
                }
            }
        }

        for summary in volumeReport.summaries where summary.effectiveSets > 0 {
            if summary.lengthenedStimulusRatio < summary.target.lengthenedStimulusTargetRatio {
                let candidateIds = input.exercisesById.values
                    .filter { exercise in
                        let bio = biomechanicsById[exercise.id]
                        let profiles = stimulusProfilesById[exercise.id] ?? []
                        return profiles.contains(where: { $0.muscleId == summary.muscleId && $0.role == .primary })
                            && (bio.map { resistanceProfileService.isLengthenedBiased($0) } == true)
                    }
                    .map(\.id)
                recommendations.append(explanationService.lengthenedStimulus(
                    muscleId: summary.muscleId,
                    summary: summary,
                    candidateExerciseIds: candidateIds
                ))
            }

            if summary.advancedMethodExposure > 0 && !mesocycleService.advancedMethodsAllowed(readiness: readiness, summary: summary, painScore: nil, techniqueScore: 0.9) {
                recommendations.append(explanationService.advancedMethodsBlocked(
                    muscleId: summary.muscleId,
                    reason: "Volume/status/readiness maakt drop sets, rest-pause of myo-reps nu duurder dan nuttig."
                ))
            }
        }

        return recommendations
            .sorted { $0.priority > $1.priority }
            .reduce(into: [CoachRecommendation]()) { result, recommendation in
                let key = "\(recommendation.type.rawValue)-\(recommendation.targetMuscle ?? "all")-\(recommendation.targetExercise ?? "none")-\(recommendation.title)"
                if !result.contains(where: { "\($0.type.rawValue)-\($0.targetMuscle ?? "all")-\($0.targetExercise ?? "none")-\($0.title)" == key }) {
                    result.append(recommendation)
                }
            }
    }
}
