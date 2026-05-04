#if canImport(SwiftUI)
import SwiftUI

public struct RecoveryInsightView: View {
    var cards: [InsightCardUIState]

    public init(cards: [InsightCardUIState]) {
        self.cards = cards
    }

    public var body: some View {
        insightGrid(title: "Herstel", cards: cards)
    }
}
#endif
