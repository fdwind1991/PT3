import Foundation
import PT3Core

public enum HypertrophyScienceMockData {
    public static let seed = ExerciseSeedData.makeSeed()

    public static var advancedNaturalBodybuilder: UserProfile {
        UserProfile(
            id: "hs-advanced-natural",
            name: "Advanced Natural",
            bodyweightKg: 84,
            trainingExperience: .advanced,
            goal: .hypertrophy,
            preferredSplit: .pplAB,
            availableEquipment: [.barbell, .dumbbell, .machine, .cable, .smithMachine, .bodyweight]
        )
    }

    public static var exercisesById: [EntityID: PT3Core.Exercise] {
        seed.exercisesByID
    }

    public static var muscleMapsByExerciseId: [EntityID: [ExerciseMuscleMap]] {
        seed.muscleMapsByExerciseID
    }

    public static var highReadinessWeek: RecoveryContext {
        RecoveryContext(
            hrvSDNN: 61,
            hrvBaseline28d: 56,
            restingHeartRate: 49,
            restingHeartRateBaseline28d: 52,
            sleepDuration: 8.1,
            sleepEfficiency: 0.91,
            subjectiveReadiness: 9,
            sorenessGlobal: 2,
            stress: 2,
            previousSessionRPE: 7,
            energyPhase: .surplus,
            proteinAdherence: .high,
            painScore: 1,
            performanceTrend: .improving,
            trainingStrain: 1.0,
            trainingMonotony: 1.2
        )
    }

    public static var lowReadinessWeek: RecoveryContext {
        RecoveryContext(
            hrvSDNN: 41,
            hrvBaseline28d: 56,
            restingHeartRate: 60,
            restingHeartRateBaseline28d: 52,
            sleepDuration: 5.3,
            sleepEfficiency: 0.72,
            subjectiveReadiness: 4,
            sorenessGlobal: 8,
            stress: 7,
            previousSessionRPE: 9,
            energyPhase: .deficit,
            weightLossRatePercentPerWeek: 0.8,
            proteinAdherence: .moderate,
            painScore: 3,
            performanceTrend: .declining,
            trainingStrain: 1.6,
            trainingMonotony: 2.4
        )
    }

    public static var hrvLowOnlyContext: RecoveryContext {
        RecoveryContext(
            hrvSDNN: 43,
            hrvBaseline28d: 56,
            restingHeartRate: 52,
            restingHeartRateBaseline28d: 52,
            sleepDuration: 8,
            sleepEfficiency: 0.91,
            subjectiveReadiness: 8,
            sorenessGlobal: 2,
            stress: 2,
            previousSessionRPE: 7,
            energyPhase: .maintenance,
            proteinAdherence: .high,
            painScore: 0,
            performanceTrend: .stable
        )
    }

    public static func biomechanicsByExerciseId() -> [EntityID: ExerciseBiomechanics] {
        let service = ResistanceProfileService()
        return Dictionary(uniqueKeysWithValues: seed.exercises.map { ($0.id, service.biomechanics(for: $0)) })
    }

    public static func stimulusProfilesByExerciseId() -> [EntityID: [ExerciseStimulusProfile]] {
        let service = ResistanceProfileService()
        return Dictionary(uniqueKeysWithValues: seed.exercises.map { exercise in
            (exercise.id, service.stimulusProfiles(for: exercise, muscleMaps: seed.muscleMapsByExerciseID[exercise.id] ?? []))
        })
    }

    public static func scoredSet(
        exerciseName: String,
        setType: HypertrophySetType = .working,
        loadKg: Double = 80,
        reps: Int = 10,
        rir: Double = 2,
        rom: Double = 0.95,
        technique: Double = 0.95,
        pain: Double = 0,
        date: Date = Date()
    ) -> [ScoredSetStimulus] {
        guard let exercise = seed.exercisesByID[ExerciseSeedData.exerciseID(for: exerciseName)] else { return [] }
        let resistance = ResistanceProfileService()
        let scoring = StimulusScoringService()
        let bio = resistance.biomechanics(for: exercise)
        let profiles = resistance.stimulusProfiles(for: exercise, muscleMaps: seed.muscleMapsByExerciseID[exercise.id] ?? [])
        return profiles.map { profile in
            let input = SetStimulusInput(
                exerciseId: exercise.id,
                muscleId: profile.muscleId,
                setType: setType,
                loadKg: loadKg,
                reps: reps,
                rir: rir,
                rpe: 10 - rir,
                romQualityScore: rom,
                techniqueScore: technique,
                painScore: pain,
                isWarmup: setType == .warmup,
                isLengthenedPartial: setType == .lengthenedPartial,
                isDropSet: setType == .dropSet,
                isRestPause: setType == .restPause,
                isMyoRep: setType == .myoRepMini || setType == .myoRepActivation,
                restSeconds: 120,
                completedAt: date
            )
            let output = scoring.score(input: input, stimulusProfile: profile, biomechanics: bio)
            return ScoredSetStimulus(
                exerciseId: exercise.id,
                muscleId: profile.muscleId,
                input: input,
                profile: profile,
                biomechanics: bio,
                output: output
            )
        }
    }

    public static func upperChestPlateauExposures() -> [PerformanceExposure] {
        exposureSeries(
            exerciseName: "Incline Dumbbell Bench Press",
            muscleIds: [MuscleID.upperChest],
            loadKg: 40,
            reps: [8, 8, 8, 8],
            e1RM: [50.6, 50.7, 50.5, 50.6],
            rir: [2, 2, 2, 2]
        )
    }

    public static func upperChestRecoveryLimitedSets() -> [ScoredSetStimulus] {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Date()) ?? Date()
        let names = ["Incline Dumbbell Bench Press", "Smith Machine Incline Press", "Low-to-High Cable Fly"]
        return (0..<5).flatMap { day in
            names.flatMap { name in
                (0..<5).flatMap { setIndex in
                    scoredSet(
                        exerciseName: name,
                        loadKg: name.contains("Fly") ? 25 : 42,
                        reps: 9,
                        rir: 1,
                        pain: 1,
                        date: Calendar.current.date(byAdding: .day, value: day * 3 + setIndex / 4, to: start) ?? start
                    )
                }
            }
        }
    }

    public static func latLengthenedStimulusShortageSets() -> [ScoredSetStimulus] {
        let date = Date()
        let latId = MuscleID.latsLower
        let exerciseId = ExerciseSeedData.exerciseID(for: "Cable Pullover")
        let profile = ExerciseStimulusProfile(
            exerciseId: exerciseId,
            muscleId: latId,
            role: .primary,
            contributionCoefficient: 0.80,
            directnessCoefficient: 0.90,
            lengthenedStimulusCoefficient: 0.12,
            shortenedStimulusCoefficient: 0.85,
            regionalBias: .lats,
            fatigueCostLocal: 2,
            fatigueCostSystemic: 1.5,
            limitingFactorRisk: .targetMuscle
        )
        let input = SetStimulusInput(
            exerciseId: exerciseId,
            muscleId: latId,
            setType: .working,
            loadKg: 40,
            reps: 12,
            rir: 2,
            rpe: 8,
            romQualityScore: 0.95,
            techniqueScore: 0.95,
            painScore: 0,
            restSeconds: 90,
            completedAt: date
        )
        let scoring = StimulusScoringService()
        let output = scoring.score(input: input, stimulusProfile: profile, biomechanics: biomechanicsByExerciseId()[exerciseId])
        return (0..<10).map { index in
            var copy = ScoredSetStimulus(
                exerciseId: exerciseId,
                muscleId: latId,
                input: input,
                profile: profile,
                biomechanics: biomechanicsByExerciseId()[exerciseId],
                output: output
            )
            copy.input.completedAt = Calendar.current.date(byAdding: .hour, value: index, to: date) ?? date
            return copy
        }
    }

    public static func quadRecoveryLimitedSets() -> [ScoredSetStimulus] {
        let names = ["Back Squat", "Hack Squat", "Leg Press", "Leg Extension"]
        return names.flatMap { name in
            (0..<11).flatMap { index in
                scoredSet(
                    exerciseName: name,
                    loadKg: name == "Leg Extension" ? 55 : 140,
                    reps: 8,
                    rir: 0.5,
                    pain: name == "Back Squat" ? 2 : 1,
                    date: Calendar.current.date(byAdding: .hour, value: index, to: Date()) ?? Date()
                )
            }
        }
    }

    public static func sideDeltUnderdosedSets() -> [ScoredSetStimulus] {
        (0..<2).flatMap { index in
            scoredSet(
                exerciseName: "Cable Lateral Raise",
                loadKg: 12.5,
                reps: 15,
                rir: 2,
                date: Calendar.current.date(byAdding: .day, value: -index * 3, to: Date()) ?? Date()
            )
        }
    }

    public static func exposureSeries(
        exerciseName: String,
        muscleIds: [MuscleId],
        loadKg: Double,
        reps: [Int],
        e1RM: [Double],
        rir: [Double],
        adherence: Double = 1,
        pain: Double = 0,
        technique: Double = 0.9
    ) -> [PerformanceExposure] {
        let exerciseId = ExerciseSeedData.exerciseID(for: exerciseName)
        return reps.indices.map { index in
            PerformanceExposure(
                date: Calendar.current.date(byAdding: .day, value: -((reps.count - index) * 4), to: Date()) ?? Date(),
                exerciseId: exerciseId,
                muscleIds: muscleIds,
                loadKg: loadKg,
                reps: reps[index],
                estimatedOneRepMax: e1RM[index],
                averageRIR: rir[index],
                sessionRPE: 8,
                adherenceScore: adherence,
                techniqueScore: technique,
                painScore: pain
            )
        }
    }
}
