import Foundation

public enum WorkoutPersistenceEvent: Equatable, Sendable {
    case createWorkoutSession(WorkoutSession)
    case updateWorkoutSession(WorkoutSession)
    case finishWorkoutSession(WorkoutSession)
    case createWorkoutExercise(WorkoutExercise, userId: EntityID, sessionClientId: EntityID)
    case updateWorkoutExercise(WorkoutExercise, userId: EntityID, sessionClientId: EntityID)
    case createWorkoutSet(WorkoutSet, userId: EntityID)
    case updateWorkoutSet(WorkoutSet, userId: EntityID)
}

public protocol WorkoutPersistenceObserver: Sendable {
    func didPersist(event: WorkoutPersistenceEvent) async
}

public struct WorkoutPersistenceResult<Value: Sendable>: Sendable {
    public var value: Value
    public var syncWasQueued: Bool
    public var syncWarning: String?

    public init(value: Value, syncWasQueued: Bool, syncWarning: String? = nil) {
        self.value = value
        self.syncWasQueued = syncWasQueued
        self.syncWarning = syncWarning
    }
}
