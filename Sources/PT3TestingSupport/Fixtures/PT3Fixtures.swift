import Foundation
import PT3Core

public enum PT3Fixtures {
    public static let seed = ExerciseSeedData.makeSeed()

    public static var advancedLifter: UserProfile {
        UserProfile(
            id: "fixture-user-advanced",
            name: "Milan",
            bodyweightKg: 84,
            trainingExperience: .advanced,
            goal: .hypertrophy,
            preferredSplit: .pplAB,
            availableEquipment: [.barbell, .dumbbell, .machine, .cable, .smithMachine, .bodyweight]
        )
    }

    public static var lowReadinessMetric: RecoveryMetric {
        RecoveryMetric(
            userId: advancedLifter.id,
            hrvSDNN: 42,
            restingHeartRate: 59,
            sleepDurationHours: 5.7,
            sleepQuality: 5,
            sorenessScore: 7,
            stressScore: 7,
            subjectiveReadiness: 4,
            acuteChronicWorkloadRatio: 1.42,
            previousSessionPerformance: 0.72
        )
    }

    public static var highReadinessMetric: RecoveryMetric {
        RecoveryMetric(
            userId: advancedLifter.id,
            hrvSDNN: 62,
            restingHeartRate: 49,
            sleepDurationHours: 8.1,
            sleepQuality: 9,
            sorenessScore: 2,
            stressScore: 2,
            subjectiveReadiness: 9,
            acuteChronicWorkloadRatio: 1.02,
            previousSessionPerformance: 0.98
        )
    }

    public static func defaultPlan() -> WorkoutPlan {
        PPLABTemplateGenerator().makeDefaultPlan(request: ProgramTemplateRequest(userId: advancedLifter.id))
    }

    public static func highVolumeMesocycleSessions() -> [WorkoutSession] {
        let plan = defaultPlan()
        return plan.templateDays.flatMap { day in
            (0..<2).map { weekOffset in
                var session = PPLABTemplateGenerator().makeSession(
                    from: day,
                    userId: advancedLifter.id,
                    startedAt: Calendar.current.date(byAdding: .day, value: -weekOffset * 7 - day.order, to: Date()) ?? Date()
                )
                session.exercises = session.exercises.map { workoutExercise in
                    var exercise = workoutExercise
                    exercise.actualSets = (1...exercise.targetSets).map { setNumber in
                        WorkoutSet(
                            workoutExerciseId: exercise.id,
                            setNumber: setNumber,
                            setType: .working,
                            loadKg: 100,
                            reps: 10,
                            rir: 1,
                            rpe: 9,
                            painScore: 1,
                            techniqueScore: 9,
                            romQualityScore: 9
                        )
                    }
                    return exercise
                }
                return session
            }
        }
    }

    public static func plateauCaseSessions(exerciseName: String = "Incline Dumbbell Bench Press") -> [WorkoutSession] {
        let exerciseID = ExerciseSeedData.exerciseID(for: exerciseName)
        let now = Date()
        return (0..<5).map { index in
            let sessionID = "plateau-session-\(index)"
            let workoutExerciseID = "plateau-workout-exercise-\(index)"
            let set = WorkoutSet(
                workoutExerciseId: workoutExerciseID,
                setNumber: 1,
                setType: .working,
                loadKg: 40,
                reps: 8,
                rir: 2,
                rpe: 8,
                estimatedOneRepMax: 50.6,
                painScore: 1,
                techniqueScore: 9,
                romQualityScore: 9
            )
            let backOff = WorkoutSet(
                workoutExerciseId: workoutExerciseID,
                setNumber: 2,
                setType: .backOff,
                loadKg: 36,
                reps: 10,
                rir: 2,
                rpe: 8,
                estimatedOneRepMax: 48,
                painScore: 1,
                techniqueScore: 9,
                romQualityScore: 9
            )
            return WorkoutSession(
                id: sessionID,
                userId: advancedLifter.id,
                dayType: .pushA,
                startedAt: Calendar.current.date(byAdding: .day, value: -index * 4, to: now) ?? now,
                readinessScore: 72,
                exercises: [
                    WorkoutExercise(
                        id: workoutExerciseID,
                        sessionId: sessionID,
                        exerciseId: exerciseID,
                        order: 1,
                        targetSets: 2,
                        targetRepRangeMin: 6,
                        targetRepRangeMax: 10,
                        targetRIR: 2,
                        actualSets: [set, backOff]
                    )
                ]
            )
        }
    }

    public static func watchOfflineSession() -> WorkoutSession {
        var session = PPLABTemplateGenerator().makeSession(from: defaultPlan().templateDays[0], userId: advancedLifter.id)
        session.source = .watch
        return session
    }
}
