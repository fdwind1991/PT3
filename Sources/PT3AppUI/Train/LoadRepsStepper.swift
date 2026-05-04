#if canImport(SwiftUI)
import SwiftUI

public struct LoadRepsStepper: View {
    @Binding var loadKg: Double
    @Binding var reps: Int

    public init(loadKg: Binding<Double>, reps: Binding<Int>) {
        _loadKg = loadKg
        _reps = reps
    }

    public var body: some View {
        HStack(spacing: 12) {
            Stepper(value: $loadKg, in: 0...400, step: 2.5) {
                metric("Kg", String(format: "%.1f", loadKg))
            }
            Stepper(value: $reps, in: 1...50) {
                metric("Reps", "\(reps)")
            }
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(PT3Typography.metricSmall)
            Text(title)
                .font(.caption)
                .foregroundStyle(PT3Colors.textSecondary)
        }
    }
}
#endif
