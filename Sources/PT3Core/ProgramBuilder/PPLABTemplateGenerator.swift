import Foundation

public struct ProgramTemplateRequest: Sendable {
    public var userId: EntityID
    public var name: String
    public var mesocycleWeeks: Int
    public var macrocycleWeeks: Int

    public init(
        userId: EntityID,
        name: String = "PT 3.0 PPL A/B",
        mesocycleWeeks: Int = 5,
        macrocycleWeeks: Int = 16
    ) {
        self.userId = userId
        self.name = name
        self.mesocycleWeeks = mesocycleWeeks
        self.macrocycleWeeks = macrocycleWeeks
    }
}

public struct PPLABTemplateGenerator: Sendable {
    private let exerciseID: @Sendable (String) -> EntityID

    public init(
        exerciseID: @escaping @Sendable (String) -> EntityID = { name in
            ExerciseSeedData.exerciseID(for: name)
        }
    ) {
        self.exerciseID = exerciseID
    }

    public func makeDefaultPlan(request: ProgramTemplateRequest) -> WorkoutPlan {
        let planID = UUID().uuidString
        let days: [WorkoutTemplateDay] = [
            makeDay(
                planId: planID,
                dayType: .pushA,
                order: 1,
                targetMuscles: [MuscleID.upperChest, MuscleID.midPec, MuscleID.anteriorDelt, MuscleID.lateralDelt, MuscleID.tricepsLongHead],
                prescriptions: [
                    prescription("Incline Dumbbell Bench Press", sets: 3, reps: 6...10, rir: 3, rest: 180, notes: "Upper chest, lengthened emphasis"),
                    prescription("Machine Chest Press", sets: 3, reps: 8...12, rir: 2.5, rest: 150, notes: "Stable mid-chest overload"),
                    prescription("Seated Dumbbell Shoulder Press", sets: 2, reps: 6...10, rir: 3, rest: 150, notes: "Anterior delt and pressing strength"),
                    prescription("Cable Lateral Raise", sets: 3, reps: 10...20, rir: 2, rest: 75, notes: "Lateral delt, cable tension"),
                    prescription("Low-to-High Cable Fly", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Upper chest isolation"),
                    prescription("Overhead Cable Triceps Extension", sets: 3, reps: 10...15, rir: 2, rest: 90, notes: "Triceps long head, lengthened bias"),
                    prescription("Rope Pushdown", sets: 2, reps: 10...15, rir: 1.5, rest: 75, notes: "Lateral and medial head")
                ]
            ),
            makeDay(
                planId: planID,
                dayType: .pullA,
                order: 2,
                targetMuscles: [MuscleID.latsLower, MuscleID.latsUpper, MuscleID.rhomboids, MuscleID.midTraps, MuscleID.posteriorDelt, MuscleID.bicepsLongHead],
                prescriptions: [
                    prescription("Weighted Pull-Up", sets: 3, reps: 5...8, rir: 3, rest: 210, notes: "Vertical pull for lats"),
                    prescription("Chest-Supported Dumbbell Row", sets: 3, reps: 8...12, rir: 2.5, rest: 150, notes: "Mid-back without lumbar cost"),
                    prescription("Single-Arm Cable Row", sets: 2, reps: 8...12, rir: 2, rest: 120, notes: "Lat-biased row"),
                    prescription("Straight-Arm Pulldown", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Lats and teres"),
                    prescription("Reverse Pec Deck", sets: 3, reps: 12...20, rir: 2, rest: 75, notes: "Rear delts"),
                    prescription("Bayesian Cable Curl", sets: 3, reps: 8...15, rir: 2, rest: 90, notes: "Lengthened biceps"),
                    prescription("Hammer Curl", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Brachialis and brachioradialis")
                ]
            ),
            makeDay(
                planId: planID,
                dayType: .legsA,
                order: 3,
                targetMuscles: [MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.rectusFemoris, MuscleID.bicepsFemoris, MuscleID.gluteMax, MuscleID.gastrocMedial],
                prescriptions: [
                    prescription("Hack Squat", sets: 3, reps: 6...10, rir: 3, rest: 210, notes: "Quad-biased squat pattern"),
                    prescription("Romanian Deadlift", sets: 3, reps: 6...10, rir: 3, rest: 210, notes: "Hamstrings and glutes lengthened"),
                    prescription("Leg Press", sets: 2, reps: 10...15, rir: 2.5, rest: 180, notes: "Quads and glutes"),
                    prescription("Seated Leg Curl", sets: 3, reps: 8...15, rir: 2, rest: 90, notes: "Hamstrings lengthened bias"),
                    prescription("Leg Extension", sets: 2, reps: 10...20, rir: 1.5, rest: 75, notes: "Quad isolation"),
                    prescription("Standing Calf Raise", sets: 4, reps: 8...15, rir: 2, rest: 75, notes: "Gastrocnemius"),
                    prescription("Cable Crunch", sets: 3, reps: 10...20, rir: 2, rest: 60, notes: "Abs")
                ]
            ),
            makeDay(
                planId: planID,
                dayType: .pushB,
                order: 4,
                targetMuscles: [MuscleID.midPec, MuscleID.upperChest, MuscleID.anteriorDelt, MuscleID.lateralDelt, MuscleID.tricepsLateralHead],
                prescriptions: [
                    prescription("Barbell Bench Press", sets: 3, reps: 5...8, rir: 3, rest: 210, notes: "Chest strength"),
                    prescription("Smith Machine Incline Press", sets: 3, reps: 8...12, rir: 2.5, rest: 150, notes: "Stable upper-chest loading"),
                    prescription("Machine Shoulder Press", sets: 2, reps: 8...12, rir: 2.5, rest: 150, notes: "Delts"),
                    prescription("Machine Lateral Raise", sets: 3, reps: 12...20, rir: 2, rest: 75, notes: "Lateral delts"),
                    prescription("Pec Deck", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Chest shortened/mid"),
                    prescription("EZ-Bar Skull Crusher", sets: 2, reps: 8...12, rir: 2, rest: 90, notes: "Triceps lengthened"),
                    prescription("Reverse-Grip Pushdown", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Triceps variation")
                ]
            ),
            makeDay(
                planId: planID,
                dayType: .pullB,
                order: 5,
                targetMuscles: [MuscleID.latsLower, MuscleID.rhomboids, MuscleID.midTraps, MuscleID.posteriorDelt, MuscleID.bicepsShortHead],
                prescriptions: [
                    prescription("Lat Pulldown", sets: 3, reps: 8...12, rir: 3, rest: 150, notes: "Vertical pull"),
                    prescription("T-Bar Row", sets: 3, reps: 6...10, rir: 2.5, rest: 180, notes: "Mid-back"),
                    prescription("Meadows Row", sets: 2, reps: 8...12, rir: 2, rest: 120, notes: "Lat and upper back"),
                    prescription("Cable Pullover", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Lat isolation"),
                    prescription("Face Pull", sets: 3, reps: 12...20, rir: 2, rest: 75, notes: "Rear delt and lower trap"),
                    prescription("Preacher Curl", sets: 3, reps: 8...12, rir: 2, rest: 90, notes: "Biceps"),
                    prescription("Incline Dumbbell Curl", sets: 2, reps: 10...15, rir: 2, rest: 75, notes: "Lengthened biceps")
                ]
            ),
            makeDay(
                planId: planID,
                dayType: .legsB,
                order: 6,
                targetMuscles: [MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.gluteMax, MuscleID.bicepsFemoris, MuscleID.adductors, MuscleID.soleus],
                prescriptions: [
                    prescription("Front Squat", sets: 3, reps: 5...8, rir: 3, rest: 210, notes: "Quad-biased squat"),
                    prescription("Bulgarian Split Squat", sets: 3, reps: 8...12, rir: 2.5, rest: 150, notes: "Quads and glutes lengthened"),
                    prescription("Hip Thrust", sets: 3, reps: 8...12, rir: 2, rest: 150, notes: "Glutes shortened"),
                    prescription("Lying Leg Curl", sets: 3, reps: 8...15, rir: 2, rest: 90, notes: "Hamstrings"),
                    prescription("Hip Adduction Machine", sets: 2, reps: 10...20, rir: 2, rest: 75, notes: "Adductors"),
                    prescription("Seated Calf Raise", sets: 4, reps: 10...20, rir: 2, rest: 75, notes: "Soleus"),
                    prescription("Hanging Leg Raise", sets: 3, reps: 8...15, rir: 2, rest: 60, notes: "Abs")
                ]
            )
        ]

        return WorkoutPlan(
            id: planID,
            userId: request.userId,
            name: request.name,
            splitType: .pplAB,
            microcycleLengthDays: 7,
            mesocycleWeeks: request.mesocycleWeeks,
            macrocycleWeeks: request.macrocycleWeeks,
            active: true,
            templateDays: days
        )
    }

    public func makeSession(from day: WorkoutTemplateDay, userId: EntityID, startedAt: Date = Date()) -> WorkoutSession {
        let sessionID = UUID().uuidString
        let exercises = day.exercises.map {
            WorkoutExercise(
                sessionId: sessionID,
                exerciseId: $0.exerciseId,
                order: $0.order,
                targetSets: $0.targetSets,
                targetRepRangeMin: $0.targetRepRangeMin,
                targetRepRangeMax: $0.targetRepRangeMax,
                targetRIR: $0.targetRIR
            )
        }
        return WorkoutSession(
            id: sessionID,
            userId: userId,
            planId: day.planId,
            dayType: day.dayType,
            startedAt: startedAt,
            source: .iPhone,
            exercises: exercises
        )
    }

    private func makeDay(
        planId: EntityID,
        dayType: WorkoutDayType,
        order: Int,
        targetMuscles: [EntityID],
        prescriptions: [WorkoutTemplateExercise]
    ) -> WorkoutTemplateDay {
        let orderedPrescriptions = prescriptions.enumerated().map { index, exercise in
            var copy = exercise
            copy.order = index + 1
            return copy
        }
        return WorkoutTemplateDay(
            planId: planId,
            dayType: dayType,
            order: order,
            targetMuscles: targetMuscles,
            exercises: orderedPrescriptions
        )
    }

    private func prescription(
        _ canonicalName: String,
        sets: Int,
        reps: ClosedRange<Int>,
        rir: Double,
        rest: Int,
        notes: String
    ) -> WorkoutTemplateExercise {
        WorkoutTemplateExercise(
            exerciseId: exerciseID(canonicalName),
            order: 0,
            targetSets: sets,
            targetRepRangeMin: reps.lowerBound,
            targetRepRangeMax: reps.upperBound,
            targetRIR: rir,
            defaultRestSeconds: rest,
            notes: notes
        )
    }
}
