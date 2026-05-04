#if canImport(SwiftUI)
import SwiftUI

public struct CardioSessionSummaryView: View {
    var state: CardioPrescriptionUIState

    public init(state: CardioPrescriptionUIState) {
        self.state = state
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.surfaceSecondary) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Watch-ready", systemImage: "applewatch")
                    .font(PT3Typography.sectionTitle)
                Text(state.watchInstructions)
                    .foregroundStyle(PT3Colors.textSecondary)
                PT3PrimaryButton("Start wandeling", systemImage: PT3Symbols.walk) {}
            }
        }
    }
}
#endif
