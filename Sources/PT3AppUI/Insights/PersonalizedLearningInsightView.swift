#if canImport(SwiftUI)
import SwiftUI

public struct PersonalizedLearningInsightView: View {
    var cards: [InsightCardUIState]

    public init(cards: [InsightCardUIState]) {
        self.cards = cards
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Personalisatie")
                .font(PT3Typography.sectionTitle)
            PT3CoachMessageCard(
                title: "Geen zwarte doos",
                message: "PT 3.0 leert patronen zoals volume-response en oefeningsrespons, maar guardrails blijven leidend.",
                tint: PT3Colors.accentRecovery
            )
            insightGrid(title: "", cards: cards)
        }
    }
}
#endif
