#if canImport(SwiftUI)
import SwiftUI

public struct MuscleBalanceView: View {
    var cards: [InsightCardUIState]

    public init(cards: [InsightCardUIState]) {
        self.cards = cards
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Spieranalytics")
                    .font(PT3Typography.sectionTitle)
                Spacer()
                PT3EvidenceBadge("effective sets")
            }
            if cards.isEmpty {
                PT3EmptyState(
                    title: "Nog geen spierdata",
                    message: "Log sets om directe, indirecte en lengthened stimulus te zien.",
                    systemImage: PT3Symbols.muscle
                )
            } else {
                insightGrid(title: "", cards: cards)
            }
        }
    }
}
#endif
