import XCTest
@testable import PT3Core

final class WorkoutPersistenceEventTests: XCTestCase {
    func testWorkoutPersistenceEventsCarrySessionExerciseAndSetContext() {
        let session = WorkoutSession(userId: "user-1", dayType: .pushA)
        let exercise = WorkoutExercise(
            id: "exercise-1",
            sessionId: session.id,
            exerciseId: "bench_press",
            order: 1,
            targetSets: 3,
            targetRepRangeMin: 6,
            targetRepRangeMax: 10,
            targetRIR: 2
        )
        let set = WorkoutSet(
            workoutExerciseId: exercise.id,
            setNumber: 1,
            setType: .working,
            loadKg: 100,
            reps: 8
        )

        XCTAssertEqual(WorkoutPersistenceEvent.createWorkoutSession(session), .createWorkoutSession(session))
        XCTAssertEqual(
            WorkoutPersistenceEvent.createWorkoutExercise(exercise, userId: session.userId, sessionClientId: session.syncMetadata.clientGeneratedId),
            .createWorkoutExercise(exercise, userId: session.userId, sessionClientId: session.syncMetadata.clientGeneratedId)
        )
        XCTAssertEqual(WorkoutPersistenceEvent.createWorkoutSet(set, userId: session.userId), .createWorkoutSet(set, userId: session.userId))
    }

    func testWorkoutPersistenceResultCanReportNonBlockingSyncWarning() {
        let session = WorkoutSession(userId: "user-1", dayType: .pushA)

        let result = WorkoutPersistenceResult(value: session, syncWasQueued: false, syncWarning: "Sync disabled.")

        XCTAssertEqual(result.value.id, session.id)
        XCTAssertFalse(result.syncWasQueued)
        XCTAssertEqual(result.syncWarning, "Sync disabled.")
    }

    func testWorkoutLoggingServiceEmitsSessionExerciseSetAndFinishEvents() async throws {
        let observer = RecordingWorkoutPersistenceObserver()
        let service = WorkoutLoggingService(observers: [observer])
        let session = WorkoutSession(userId: "user-1", dayType: .pushA)
        let exercise = WorkoutExercise(
            id: "exercise-1",
            sessionId: session.id,
            exerciseId: "bench_press",
            order: 1,
            targetSets: 3,
            targetRepRangeMin: 6,
            targetRepRangeMax: 10,
            targetRIR: 2
        )

        let created = await service.create(session: session)
        let withExercise = await service.addExercise(exercise, to: created.value)
        let completed = await service.completeSetAndPersist(
            in: withExercise.value,
            input: SetCompletionInput(
                workoutExerciseId: exercise.id,
                setNumber: 1,
                setType: .working,
                loadKg: 100,
                reps: 8,
                rir: 1,
                rpe: 9
            ),
            restSeconds: 180
        )
        let finished = await service.finishAndPersist(session: completed.value, endedAt: Date(timeIntervalSince1970: 200))

        let events = await observer.events
        XCTAssertTrue(created.syncWasQueued)
        XCTAssertTrue(withExercise.syncWasQueued)
        XCTAssertTrue(completed.syncWasQueued)
        XCTAssertTrue(finished.syncWasQueued)
        XCTAssertEqual(events.count, 4)
        XCTAssertEqual(events.first, .createWorkoutSession(session))
        XCTAssertTrue(events.contains { event in
            if case .createWorkoutExercise(let eventExercise, _, _) = event {
                return eventExercise.id == exercise.id
            }
            return false
        })
        XCTAssertTrue(events.contains { event in
            if case .createWorkoutSet(let set, let userId) = event {
                return set.workoutExerciseId == exercise.id && userId == "user-1"
            }
            return false
        })
        XCTAssertTrue(events.contains { event in
            if case .finishWorkoutSession(let session) = event {
                return session.endedAt == Date(timeIntervalSince1970: 200)
            }
            return false
        })
    }

    func testWorkoutLoggingServiceLocalWriteSurvivesWithoutObservers() async throws {
        let service = WorkoutLoggingService()
        let exercise = WorkoutExercise(
            id: "exercise-1",
            sessionId: "session-1",
            exerciseId: "bench_press",
            order: 1,
            targetSets: 3,
            targetRepRangeMin: 6,
            targetRepRangeMax: 10,
            targetRIR: 2
        )
        let session = WorkoutSession(userId: "user-1", dayType: .pushA, exercises: [exercise])

        let completed = await service.completeSetAndPersist(
            in: session,
            input: SetCompletionInput(
                workoutExerciseId: exercise.id,
                setNumber: 1,
                setType: .working,
                loadKg: 100,
                reps: 8
            ),
            restSeconds: 180
        )

        XCTAssertFalse(completed.syncWasQueued)
        XCTAssertEqual(completed.value.exercises.first?.actualSets.count, 1)
    }
}

private actor RecordingWorkoutPersistenceObserver: WorkoutPersistenceObserver {
    private(set) var events: [WorkoutPersistenceEvent] = []

    func didPersist(event: WorkoutPersistenceEvent) async {
        events.append(event)
    }
}
