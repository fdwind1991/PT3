#if canImport(SwiftUI)
import SwiftUI

public struct RecommendationSignalListView: View {
    var signals: [String]

    public init(signals: [String]) {
        self.signals = Array(signals.prefix(4))
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Gedetecteerde signalen")
                    .font(PT3Typography.sectionTitle)
                ForEach(signals, id: \.self) { signal in
                    PT3SignalRow(title: signal, value: "", explanation: "", systemImage: "checkmark.circle.fill", tint: PT3Colors.accentRecovery)
                }
            }
        }
    }
}
#endif
