#if canImport(SwiftUI)
import SwiftUI

public struct InsightOverviewCard: View {
    var cards: [InsightCardUIState]

    public init(cards: [InsightCardUIState]) {
        self.cards = cards
    }

    public var body: some View {
        insightGrid(title: "Weekoverzicht", cards: cards)
    }
}

func insightGrid(title: String, cards: [InsightCardUIState]) -> some View {
    VStack(alignment: .leading, spacing: 12) {
        Text(title)
            .font(PT3Typography.sectionTitle)
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(cards) { card in
                PT3MetricCard(
                    title: card.title,
                    value: card.value,
                    caption: card.message,
                    systemImage: card.symbol,
                    tint: card.tintKind.tint
                )
            }
        }
    }
}
#endif
