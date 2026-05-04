#if canImport(SwiftUI)
import SwiftUI

public struct RPEPicker: View {
    @Binding var value: Double

    public init(value: Binding<Double>) {
        _value = value
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("RPE")
                Spacer()
                Text(value, format: .number.precision(.fractionLength(1)))
                    .monospacedDigit()
            }
            .font(PT3Typography.cardTitle)
            Slider(value: $value, in: 5...10, step: 0.5)
                .tint(PT3Colors.accentWarning)
                .accessibilityLabel("RPE")
        }
    }
}
#endif
