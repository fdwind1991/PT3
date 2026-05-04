#if canImport(SwiftUI)
import SwiftUI

public struct TodaySignalSummaryCard: View {
    var signals: [SignalSummaryUIState]

    public init(signals: [SignalSummaryUIState]) {
        self.signals = signals
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Signalen")
                .font(PT3Typography.sectionTitle)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(signals.prefix(4)) { signal in
                    PT3MetricCard(
                        title: signal.title,
                        value: signal.value,
                        caption: signal.explanation,
                        systemImage: signal.symbol,
                        tint: signal.tintKind.tint
                    )
                }
            }
        }
    }
}
#endif
