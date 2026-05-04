#if canImport(SwiftUI)
import Foundation
import PT3Core

public struct TrainViewModel {
    private let environment: PT3AppEnvironment

    @MainActor
    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    @MainActor
    public var state: WorkoutUIState {
        let session = environment.currentSession
        let day = environment.todayDay
        let exercises = session?.exercises.map { workoutExercise in
            Self.mapWorkoutExercise(workoutExercise, seed: environment.seed)
        } ?? day.exercises.compactMap { template in
            Self.mapTemplateExercise(template, seed: environment.seed)
        }
        let targetMuscles = day.targetMuscles.compactMap { id in
            environment.seed.muscles.first(where: { $0.id == id })?.name
        }
        let firstExercise = exercises.first
        return WorkoutUIState(
            title: session?.dayType.displayNameNL ?? day.dayType.displayNameNL,
            targetMuscles: targetMuscles,
            exercises: exercises,
            currentExercise: firstExercise,
            restTimer: RestTimerUIState(seconds: firstExercise?.targetSets == 0 ? 90 : 150, reason: "Rust past zich aan op oefening, RPE en readiness."),
            suggestedLoad: "Gebruik je laatste werkgewicht als startpunt.",
            previousPerformance: "Vorige prestatie verschijnt na meer logs.",
            warnings: environment.readiness.score < 55 ? ["Vermijd RIR 0 vandaag.", "Kies stabiele varianten bij techniekverlies."] : [],
            substitutions: ["Machine/kabel als systemische vermoeidheid oploopt", "Lengthened variant als stimulus tekort blijft"]
        )
    }

    private static func mapTemplateExercise(_ template: WorkoutTemplateExercise, seed: ExerciseLibrarySeed) -> WorkoutExerciseUIState? {
        guard let exercise = seed.exercisesByID[template.exerciseId] else { return nil }
        return WorkoutExerciseUIState(
            id: template.id,
            title: exercise.canonicalName,
            subtitle: exercise.displayNameNL,
            target: "\(template.targetSets)x \(template.targetRepRangeMin)-\(template.targetRepRangeMax) · RIR \(Int(template.targetRIR))",
            muscleBadges: muscleNames(ids: exercise.primaryMuscles, seed: seed),
            profileBadges: profileBadges(for: exercise),
            warning: warning(for: exercise),
            completedSets: 0,
            targetSets: template.targetSets
        )
    }

    private static func mapWorkoutExercise(_ workoutExercise: WorkoutExercise, seed: ExerciseLibrarySeed) -> WorkoutExerciseUIState {
        guard let exercise = seed.exercisesByID[workoutExercise.exerciseId] else {
            return WorkoutExerciseUIState(
                id: workoutExercise.id,
                title: "Onbekende oefening",
                subtitle: "",
                target: "\(workoutExercise.targetSets) sets",
                muscleBadges: [],
                profileBadges: [],
                warning: nil,
                completedSets: workoutExercise.actualSets.count,
                targetSets: workoutExercise.targetSets
            )
        }
        return WorkoutExerciseUIState(
            id: workoutExercise.id,
            title: exercise.canonicalName,
            subtitle: exercise.displayNameNL,
            target: "\(workoutExercise.targetSets)x \(workoutExercise.targetRepRangeMin)-\(workoutExercise.targetRepRangeMax) · RIR \(Int(workoutExercise.targetRIR))",
            muscleBadges: muscleNames(ids: exercise.primaryMuscles, seed: seed),
            profileBadges: profileBadges(for: exercise),
            warning: warning(for: exercise),
            completedSets: workoutExercise.actualSets.count,
            targetSets: workoutExercise.targetSets
        )
    }

    private static func muscleNames(ids: [EntityID], seed: ExerciseLibrarySeed) -> [String] {
        Array(ids.prefix(3).compactMap { id in seed.muscles.first(where: { $0.id == id })?.name })
    }

    private static func profileBadges(for exercise: Exercise) -> [String] {
        var badges: [String] = []
        if exercise.muscleLengthBias == .lengthened { badges.append("Lengthened") }
        if exercise.equipment.contains(.machine) || exercise.equipment.contains(.cable) { badges.append("Stabiel") }
        if exercise.fatigueCost >= 8 { badges.append("Hoge fatigue") }
        if exercise.jointStress.maxScore <= 3 { badges.append("Low joint stress") }
        return badges
    }

    private static func warning(for exercise: Exercise) -> String? {
        if exercise.fatigueCost >= 8 { return "Hoge vermoeidheidskost: houd techniek en RIR eerlijk." }
        if exercise.jointStress.maxScore >= 6 { return "Let op gewrichtsstress; pijn is reden om te wisselen." }
        return nil
    }
}

public typealias WorkoutLoggingViewModel = TrainViewModel
#endif
