#if canImport(SwiftUI)
import SwiftUI

public struct BodyMetricEditorView: View {
    private let title: String
    private let unit: String
    @Binding private var text: String

    public init(title: String, unit: String, text: Binding<String>) {
        self.title = title
        self.unit = unit
        self._text = text
    }

    public var body: some View {
        HStack {
            Text(title)
                .font(PT3Typography.body)
                .foregroundStyle(PT3Colors.textPrimary)
            Spacer()
            TextField("0", text: $text)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 96)
            Text(unit)
                .foregroundStyle(PT3Colors.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(text) \(unit)")
    }
}
#endif
