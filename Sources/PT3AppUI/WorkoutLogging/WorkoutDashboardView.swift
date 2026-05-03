#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct WorkoutDashboardView: View {
    private var environment: PT3AppEnvironment
    @State private var loadKg = 80.0
    @State private var reps = 8
    @State private var rir = 2.0

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        Group {
            if let session = environment.currentSession {
                activeWorkout(session)
            } else {
                ContentUnavailableView {
                    Label("Geen actieve workout", systemImage: "figure.strengthtraining.traditional")
                } description: {
                    Text("Start de sessie vanuit Vandaag of kies een PPL-dag.")
                } actions: {
                    Menu {
                        ForEach(environment.plan.templateDays) { day in
                            Button(day.dayType.displayNameNL) {
                                environment.startWorkout(day: day)
                            }
                        }
                    } label: {
                        Label("Kies workout", systemImage: "calendar")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Workout")
    }

    @ViewBuilder
    private func activeWorkout(_ session: WorkoutSession) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(session.dayType.displayNameNL)
                            .font(.title.bold())
                        Text("Watch sync: klaar voor offline logging")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        environment.finishWorkout()
                    } label: {
                        Label("Afronden", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(.bordered)
                }

                ForEach(session.exercises) { workoutExercise in
                    if let exercise = environment.seed.exercisesByID[workoutExercise.exerciseId] {
                        WorkoutExerciseCard(
                            exercise: exercise,
                            workoutExercise: workoutExercise,
                            loadKg: $loadKg,
                            reps: $reps,
                            rir: $rir,
                            onComplete: {
                                environment.completeSet(
                                    workoutExerciseId: workoutExercise.id,
                                    loadKg: loadKg,
                                    reps: reps,
                                    rir: rir
                                )
                            }
                        )
                    }
                }
            }
            .padding()
        }
    }
}

struct WorkoutExerciseCard: View {
    var exercise: Exercise
    var workoutExercise: WorkoutExercise
    @Binding var loadKg: Double
    @Binding var reps: Int
    @Binding var rir: Double
    var onComplete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exercise.canonicalName)
                        .font(.headline)
                    Text("\(workoutExercise.targetSets)x \(workoutExercise.targetRepRangeMin)-\(workoutExercise.targetRepRangeMax) · target RIR \(String(format: "%.0f", workoutExercise.targetRIR))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if workoutExercise.actualSets.contains(where: \.isPR) {
                    Image(systemName: "trophy.fill")
                        .foregroundStyle(.yellow)
                }
            }

            HStack {
                Stepper(value: $loadKg, in: 0...400, step: 2.5) {
                    LabeledContent("Kg", value: String(format: "%.1f", loadKg))
                }
                Stepper(value: $reps, in: 1...50) {
                    LabeledContent("Reps", value: "\(reps)")
                }
            }

            Slider(value: $rir, in: 0...5, step: 0.5) {
                Text("RIR")
            } minimumValueLabel: {
                Text("0")
            } maximumValueLabel: {
                Text("5")
            }

            HStack {
                Text("RIR \(String(format: "%.1f", rir))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(workoutExercise.actualSets.count)/\(workoutExercise.targetSets) sets")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button(action: onComplete) {
                Label("Set voltooid", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
#endif
