#if canImport(SwiftUI)
import SwiftUI

public struct CardioInsightView: View {
    var cards: [InsightCardUIState]

    public init(cards: [InsightCardUIState]) {
        self.cards = cards
    }

    public var body: some View {
        insightGrid(title: "Cardio ondersteuning", cards: cards)
    }
}
#endif
