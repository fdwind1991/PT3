#if canImport(SwiftUI)
import SwiftUI

public struct WatchPostSessionPromptView: View {
    @Binding private var sessionRPE: Double
    @Binding private var soreness: Double
    @Binding private var pain: Double
    private let finish: () -> Void

    public init(
        sessionRPE: Binding<Double>,
        soreness: Binding<Double>,
        pain: Binding<Double>,
        finish: @escaping () -> Void
    ) {
        _sessionRPE = sessionRPE
        _soreness = soreness
        _pain = pain
        self.finish = finish
    }

    public var body: some View {
        VStack(spacing: 8) {
            promptSlider("RPE", value: $sessionRPE, range: 1...10)
            promptSlider("Spierpijn", value: $soreness, range: 0...10)
            promptSlider("Pijn", value: $pain, range: 0...10)
            Button("Klaar", action: finish)
                .buttonStyle(.borderedProminent)
        }
    }

    private func promptSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(title) \(value.wrappedValue, specifier: "%.0f")")
                .font(.caption.weight(.semibold))
            Slider(value: value, in: range, step: 1)
                .accessibilityLabel(title)
        }
    }
}
#endif
