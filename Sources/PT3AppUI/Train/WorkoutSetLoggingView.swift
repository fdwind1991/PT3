#if canImport(SwiftUI)
import SwiftUI

public struct WorkoutSetLoggingView: View {
    var exercise: WorkoutExerciseUIState
    @Binding var loadKg: Double
    @Binding var reps: Int
    @Binding var rir: Double
    @Binding var rpe: Double
    var onComplete: () -> Void

    public init(
        exercise: WorkoutExerciseUIState,
        loadKg: Binding<Double>,
        reps: Binding<Int>,
        rir: Binding<Double>,
        rpe: Binding<Double>,
        onComplete: @escaping () -> Void
    ) {
        self.exercise = exercise
        _loadKg = loadKg
        _reps = reps
        _rir = rir
        _rpe = rpe
        self.onComplete = onComplete
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.surfaceElevated) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Huidige set")
                    .font(PT3Typography.sectionTitle)
                Text(exercise.title)
                    .font(PT3Typography.cardTitle)
                    .foregroundStyle(PT3Colors.textSecondary)

                LoadRepsStepper(loadKg: $loadKg, reps: $reps)
                RIRPicker(value: $rir)
                RPEPicker(value: $rpe)

                PT3PrimaryButton("Set voltooid", systemImage: "checkmark.circle.fill", action: onComplete)
            }
        }
    }
}
#endif
