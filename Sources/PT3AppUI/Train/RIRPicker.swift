#if canImport(SwiftUI)
import SwiftUI

public struct RIRPicker: View {
    @Binding var value: Double

    public init(value: Binding<Double>) {
        _value = value
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("RIR")
                Spacer()
                Text(value, format: .number.precision(.fractionLength(1)))
                    .monospacedDigit()
            }
            .font(PT3Typography.cardTitle)
            Slider(value: $value, in: 0...5, step: 0.5)
                .tint(PT3Colors.accentEnergy)
                .accessibilityLabel("RIR")
        }
    }
}
#endif
