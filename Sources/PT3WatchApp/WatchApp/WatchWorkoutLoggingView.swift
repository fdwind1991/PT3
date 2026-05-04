#if canImport(SwiftUI)
import SwiftUI

public struct WatchWorkoutLoggingView: View {
    private let exerciseName: String
    private let setLabel: String
    @Binding private var loadKg: Double
    @Binding private var reps: Int
    @Binding private var rir: Double
    private let completeSet: () -> Void

    public init(
        exerciseName: String,
        setLabel: String,
        loadKg: Binding<Double>,
        reps: Binding<Int>,
        rir: Binding<Double>,
        completeSet: @escaping () -> Void
    ) {
        self.exerciseName = exerciseName
        self.setLabel = setLabel
        _loadKg = loadKg
        _reps = reps
        _rir = rir
        self.completeSet = completeSet
    }

    public var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 2) {
                Text(exerciseName)
                    .font(.headline.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                Text(setLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                compactStepper(title: "kg", value: String(format: "%.0f", loadKg)) {
                    loadKg = max(0, loadKg - 2.5)
                } increment: {
                    loadKg += 2.5
                }

                compactStepper(title: "reps", value: "\(reps)") {
                    reps = max(1, reps - 1)
                } increment: {
                    reps = min(50, reps + 1)
                }
            }

            compactStepper(title: "RIR", value: String(format: "%.1f", rir)) {
                rir = max(0, rir - 0.5)
            } increment: {
                rir = min(6, rir + 0.5)
            }

            Button {
                completeSet()
            } label: {
                Label("Set klaar", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Set klaar")
        }
    }

    private func compactStepper(
        title: String,
        value: String,
        decrement: @escaping () -> Void,
        increment: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            Button("-", action: decrement)
                .buttonStyle(.bordered)
                .accessibilityLabel("\(title) verlagen")
            VStack(spacing: 1) {
                Text(value)
                    .font(.title3.monospacedDigit().weight(.semibold))
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Button("+", action: increment)
                .buttonStyle(.bordered)
                .accessibilityLabel("\(title) verhogen")
        }
    }
}
#endif
