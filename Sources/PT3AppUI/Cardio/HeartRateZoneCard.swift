#if canImport(SwiftUI)
import SwiftUI

public struct HeartRateZoneCard: View {
    var state: CardioPrescriptionUIState

    public init(state: CardioPrescriptionUIState) {
        self.state = state
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.accentCardio.opacity(0.12)) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Intensiteit", systemImage: PT3Symbols.cardio)
                    .font(PT3Typography.sectionTitle)
                Text(state.intensity)
                    .font(PT3Typography.cardTitle)
                if state.usesTalkTestFallback {
                    Text("Hartslagzone-confidence is laag. Gebruik RPE en talk-test tot er genoeg persoonlijke data is.")
                        .foregroundStyle(PT3Colors.textSecondary)
                }
            }
        }
    }
}
#endif
