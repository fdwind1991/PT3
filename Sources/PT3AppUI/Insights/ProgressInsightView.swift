#if canImport(SwiftUI)
import SwiftUI

public struct ProgressInsightView: View {
    var cards: [InsightCardUIState]

    public init(cards: [InsightCardUIState]) {
        self.cards = cards
    }

    public var body: some View {
        insightGrid(title: "Progressie", cards: cards)
    }
}
#endif
