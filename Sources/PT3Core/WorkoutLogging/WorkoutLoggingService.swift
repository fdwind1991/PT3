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
    public var observers: [any WorkoutPersistenceObserver]

    public init(observers: [any WorkoutPersistenceObserver] = []) {
        self.observers = observers
    }

    public func create(session: WorkoutSession) async -> WorkoutPersistenceResult<WorkoutSession> {
        await notify(.createWorkoutSession(session), value: session)
    }

    public func update(session: WorkoutSession) async -> WorkoutPersistenceResult<WorkoutSession> {
        await notify(.updateWorkoutSession(session), value: session)
    }

    public func addExercise(
        _ exercise: WorkoutExercise,
        to session: WorkoutSession
    ) async -> WorkoutPersistenceResult<WorkoutSession> {
        var session = session
        session.exercises.append(exercise)
        session.syncMetadata.updatedAt = Date()
        return await notify(
            .createWorkoutExercise(
                exercise,
                userId: session.userId,
                sessionClientId: session.syncMetadata.clientGeneratedId
            ),
            value: session
        )
    }

    public func updateExercise(
        _ exercise: WorkoutExercise,
        in session: WorkoutSession
    ) async -> WorkoutPersistenceResult<WorkoutSession> {
        var session = session
        if let index = session.exercises.firstIndex(where: { $0.id == exercise.id }) {
            session.exercises[index] = exercise
            session.syncMetadata.updatedAt = Date()
        }
        return await notify(
            .updateWorkoutExercise(
                exercise,
                userId: session.userId,
                sessionClientId: session.syncMetadata.clientGeneratedId
            ),
            value: session
        )
    }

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

    public func completeSetAndPersist(
        in session: WorkoutSession,
        input: SetCompletionInput,
        restSeconds: Int
    ) async -> WorkoutPersistenceResult<WorkoutSession> {
        let updated = completeSet(in: session, input: input, restSeconds: restSeconds)
        guard let set = updated.exercises
            .first(where: { $0.id == input.workoutExerciseId })?
            .actualSets
            .last(where: { $0.setNumber == input.setNumber })
        else {
            return WorkoutPersistenceResult(value: updated, syncWasQueued: false, syncWarning: "Workout exercise not found.")
        }
        return await notify(.createWorkoutSet(set, userId: updated.userId), value: updated)
    }

    public func persistCreatedSet(_ set: WorkoutSet, userId: EntityID) async -> WorkoutPersistenceResult<WorkoutSet> {
        await notify(.createWorkoutSet(set, userId: userId), value: set)
    }

    public func updateSet(
        _ set: WorkoutSet,
        in session: WorkoutSession
    ) async -> WorkoutPersistenceResult<WorkoutSession> {
        var session = session
        if let exerciseIndex = session.exercises.firstIndex(where: { $0.id == set.workoutExerciseId }),
           let setIndex = session.exercises[exerciseIndex].actualSets.firstIndex(where: { $0.id == set.id }) {
            session.exercises[exerciseIndex].actualSets[setIndex] = set
            session.syncMetadata.updatedAt = Date()
        }
        return await notify(.updateWorkoutSet(set, userId: session.userId), value: session)
    }

    public func finish(session: WorkoutSession, endedAt: Date = Date()) -> WorkoutSession {
        var copy = session
        copy.endedAt = endedAt
        copy.syncMetadata.updatedAt = endedAt
        return copy
    }

    public func finishAndPersist(
        session: WorkoutSession,
        endedAt: Date = Date()
    ) async -> WorkoutPersistenceResult<WorkoutSession> {
        let finished = finish(session: session, endedAt: endedAt)
        return await notify(.finishWorkoutSession(finished), value: finished)
    }

    public func persistFinishedSession(_ session: WorkoutSession) async -> WorkoutPersistenceResult<WorkoutSession> {
        await notify(.finishWorkoutSession(session), value: session)
    }

    private func notify<Value: Sendable>(
        _ event: WorkoutPersistenceEvent,
        value: Value
    ) async -> WorkoutPersistenceResult<Value> {
        guard !observers.isEmpty else {
            return WorkoutPersistenceResult(value: value, syncWasQueued: false)
        }
        for observer in observers {
            await observer.didPersist(event: event)
        }
        return WorkoutPersistenceResult(value: value, syncWasQueued: true)
    }
}
