#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct TrainView: View {
    private var environment: PT3AppEnvironment
    @State private var loadKg = 80.0
    @State private var reps = 8
    @State private var rir = 2.0
    @State private var rpe = 8.0

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        let state = TrainViewModel(environment: environment).state
        PT3Screen {
            VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Train")
                        .font(PT3Typography.heroTitle)
                    Text("Praktisch loggen, zonder spreadsheetgevoel.")
                        .foregroundStyle(PT3Colors.textSecondary)
                }

                WorkoutStartCard(state: state) {
                    if environment.currentSession == nil {
                        environment.startWorkout(day: environment.todayDay)
                    }
                }

                if let session = environment.currentSession {
                    activeWorkout(session: session, state: state)
                } else {
                    WorkoutPlanPreviewCard(state: state)
                }
            }
        }
    }

    @ViewBuilder
    private func activeWorkout(session: WorkoutSession, state: WorkoutUIState) -> some View {
        if let current = state.currentExercise {
            WorkoutSetLoggingView(
                exercise: current,
                loadKg: $loadKg,
                reps: $reps,
                rir: $rir,
                rpe: $rpe
            ) {
                environment.completeSet(
                    workoutExerciseId: current.id,
                    loadKg: loadKg,
                    reps: reps,
                    rir: rir
                )
                PT3Haptics.setCompleted()
            }
        }

        WorkoutRestTimerView(state: state.restTimer)

        VStack(alignment: .leading, spacing: 12) {
            Text("Oefeningen")
                .font(PT3Typography.sectionTitle)
            ForEach(state.exercises) { exercise in
                PT3WorkoutExerciseCard(exercise: exercise)
            }
        }

        WorkoutCompletionSummaryView(session: session) {
            environment.finishWorkout()
        }
    }
}
#endif
