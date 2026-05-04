import Foundation
import PT3Core

public struct WorkoutSyncMapper: Sendable {
    public init() {}

    public func sessionDTO(
        from session: WorkoutSession,
        trainingType: String? = nil,
        neuromuscularFatigueScore: Double? = nil,
        sessionRPE: Double? = nil,
        deviceId: String? = nil
    ) -> SupabaseWorkoutSessionDTO {
        SupabaseWorkoutSessionDTO(
            userId: session.userId,
            clientGeneratedId: session.syncMetadata.clientGeneratedId,
            planId: session.planId,
            dayType: session.dayType.rawValue,
            trainingType: trainingType,
            startedAt: session.startedAt,
            endedAt: session.endedAt,
            readinessScore: session.readinessScore,
            recoveryScore: session.recoveryScore,
            neuromuscularFatigueScore: neuromuscularFatigueScore,
            source: session.source.rawValue,
            sessionRPE: sessionRPE,
            notes: session.notes,
            syncStatus: "pending",
            deviceId: deviceId,
            deletedAt: session.syncMetadata.deletedAt
        )
    }

    public func exerciseDTO(from exercise: WorkoutExercise, userId: EntityID, sessionClientId: EntityID, exerciseName: String? = nil) -> SupabaseWorkoutExerciseDTO {
        SupabaseWorkoutExerciseDTO(
            userId: userId,
            clientGeneratedId: exercise.id,
            sessionClientId: sessionClientId,
            exerciseId: exercise.exerciseId,
            exerciseName: exerciseName,
            exerciseOrder: exercise.order,
            targetSets: exercise.targetSets,
            targetRepMin: exercise.targetRepRangeMin,
            targetRepMax: exercise.targetRepRangeMax,
            targetRIR: exercise.targetRIR,
            notes: exercise.notes
        )
    }

    public func setDTO(from set: WorkoutSet, userId: EntityID) -> SupabaseWorkoutSetDTO {
        SupabaseWorkoutSetDTO(
            userId: userId,
            clientGeneratedId: set.syncMetadata.clientGeneratedId,
            workoutExerciseClientId: set.workoutExerciseId,
            setNumber: set.setNumber,
            setType: set.setType.rawValue,
            loadKg: set.loadKg,
            reps: set.reps,
            targetReps: set.targetReps,
            rir: set.rir,
            rpe: set.rpe,
            tempoEccentric: set.tempo.eccentric,
            tempoPauseLengthened: set.tempo.pauseLengthened,
            tempoConcentric: set.tempo.concentric,
            tempoPauseShortened: set.tempo.pauseShortened,
            restSeconds: set.restSeconds,
            completedAt: set.completedAt,
            isPR: set.isPR,
            estimatedOneRepMax: set.estimatedOneRepMax,
            volumeLoad: set.volumeLoad,
            effectiveRepsEstimate: set.effectiveRepsEstimate,
            painScore: set.painScore,
            techniqueScore: set.techniqueScore,
            romQualityScore: set.romQualityScore,
            perceivedJointStress: set.perceivedJointStress,
            formBreakdown: set.formBreakdown,
            deletedAt: set.syncMetadata.deletedAt
        )
    }

    public func batch(from session: WorkoutSession) -> WorkoutSyncBatch {
        let sessionClientId = session.syncMetadata.clientGeneratedId
        let sessionDTO = sessionDTO(from: session)
        let exercises = session.exercises.map { exerciseDTO(from: $0, userId: session.userId, sessionClientId: sessionClientId) }
        let sets = session.exercises.flatMap { exercise in
            exercise.actualSets.map { setDTO(from: $0, userId: session.userId) }
        }
        let keys = [idempotencyKey(userId: session.userId, entityType: .workoutSession, entityClientId: sessionClientId)]
            + exercises.map { idempotencyKey(userId: session.userId, entityType: .workoutExercise, entityClientId: $0.clientGeneratedId) }
            + sets.map { idempotencyKey(userId: session.userId, entityType: .workoutSet, entityClientId: $0.clientGeneratedId) }
        return WorkoutSyncBatch(session: sessionDTO, exercises: exercises, sets: sets, idempotencyKeys: keys)
    }

    public func idempotencyKey(userId: EntityID, entityType: SupabaseSyncEntityType, entityClientId: EntityID, operation: SupabaseSyncOperation = .upsert) -> String {
        "\(userId):\(entityType.rawValue):\(entityClientId):\(operation.rawValue)"
    }
}
