import Foundation

public struct SetCompletionInput: Sendable {
    public var workoutExerciseId: EntityID
    public var setNumber: Int
    public var setType: SetType
    public var loadKg: Double
    public var reps: Int
    public var targetReps: Int?
    public var rir: Double?
    public var rpe: Double?
    public var tempo: SetTempo
    public var painScore: Double?
    public var techniqueScore: Double?
    public var romQualityScore: Double?

    public init(
        workoutExerciseId: EntityID,
        setNumber: Int,
        setType: SetType,
        loadKg: Double,
        reps: Int,
        targetReps: Int? = nil,
        rir: Double? = nil,
        rpe: Double? = nil,
        tempo: SetTempo = SetTempo(),
        painScore: Double? = nil,
        techniqueScore: Double? = nil,
        romQualityScore: Double? = nil
    ) {
        self.workoutExerciseId = workoutExerciseId
        self.setNumber = setNumber
        self.setType = setType
        self.loadKg = loadKg
        self.reps = reps
        self.targetReps = targetReps
        self.rir = rir
        self.rpe = rpe
        self.tempo = tempo
        self.painScore = painScore
        self.techniqueScore = techniqueScore
        self.romQualityScore = romQualityScore
    }
}

public struct WorkoutLoggingService: Sendable {
    public init() {}

    public func completeSet(
        in session: WorkoutSession,
        input: SetCompletionInput,
        restSeconds: Int
    ) -> WorkoutSession {
        var session = session
        guard let exerciseIndex = session.exercises.firstIndex(where: { $0.id == input.workoutExerciseId }) else {
            return session
        }

        let set = WorkoutSet(
            workoutExerciseId: input.workoutExerciseId,
            setNumber: input.setNumber,
            setType: input.setType,
            loadKg: input.loadKg,
            reps: input.reps,
            targetReps: input.targetReps,
            rir: input.rir,
            rpe: input.rpe,
            tempo: input.tempo,
            restSeconds: restSeconds,
            completedAt: Date(),
            painScore: input.painScore,
            techniqueScore: input.techniqueScore,
            romQualityScore: input.romQualityScore
        )

        session.exercises[exerciseIndex].actualSets.append(set)
        session.syncMetadata.updatedAt = Date()
        return session
    }

    public func finish(session: WorkoutSession, endedAt: Date = Date()) -> WorkoutSession {
        var copy = session
        copy.endedAt = endedAt
        copy.syncMetadata.updatedAt = endedAt
        return copy
    }
}
