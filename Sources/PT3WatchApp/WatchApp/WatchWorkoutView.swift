#if canImport(SwiftUI)
import SwiftUI
import PT3Core

@MainActor
@Observable
public final class WatchWorkoutViewModel {
    public var session: WorkoutSession
    public var exercise: Exercise?
    public var loadKg: Double = 80
    public var reps: Int = 8
    public var rir: Double = 2
    public var heartRate: Double?
    public var offlineQueueCount = 0

    private let loggingService = WorkoutLoggingService()
    private let restTimer = RestTimerService()

    public init(session: WorkoutSession, exercise: Exercise?) {
        self.session = session
        self.exercise = exercise
    }

    public var currentWorkoutExercise: WorkoutExercise? {
        session.exercises.first
    }

    public var restSeconds: Int {
        guard let exercise, let currentWorkoutExercise else { return 90 }
        return restTimer.recommendation(for: RestTimerInput(
            exercise: exercise,
            setType: .working,
            targetRepRange: currentWorkoutExercise.targetRepRangeMin...currentWorkoutExercise.targetRepRangeMax,
            lastRPE: max(0, 10 - rir)
        )).seconds
    }

    public func completeSet() {
        guard let currentWorkoutExercise else { return }
        session = loggingService.completeSet(
            in: session,
            input: SetCompletionInput(
                workoutExerciseId: currentWorkoutExercise.id,
                setNumber: currentWorkoutExercise.actualSets.count + 1,
                setType: .working,
                loadKg: loadKg,
                reps: reps,
                targetReps: currentWorkoutExercise.targetRepRangeMax,
                rir: rir,
                rpe: max(0, 10 - rir)
            ),
            restSeconds: restSeconds
        )
        offlineQueueCount += 1
        playCompletionHaptic()
    }

    private func playCompletionHaptic() {
        #if os(watchOS) && canImport(WatchKit)
        WKInterfaceDevice.current().play(.success)
        #endif
    }
}

public struct PT3WatchWorkoutView: View {
    @State private var viewModel: WatchWorkoutViewModel

    public init(viewModel: WatchWorkoutViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        VStack(spacing: 10) {
            VStack(spacing: 2) {
                if let heartRate = viewModel.heartRate {
                    Label("\(Int(heartRate))", systemImage: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            WatchWorkoutLoggingView(
                exerciseName: viewModel.exercise?.canonicalName ?? "Workout",
                setLabel: "Set \((viewModel.currentWorkoutExercise?.actualSets.count ?? 0) + 1)",
                loadKg: $viewModel.loadKg,
                reps: $viewModel.reps,
                rir: $viewModel.rir
            ) {
                viewModel.completeSet()
            }

            WatchRestTimerView(
                seconds: viewModel.restSeconds,
                nextSetLabel: "Volgende set · geen haast"
            )

            Text("Offline \(viewModel.offlineQueueCount)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
    }
}
#endif
