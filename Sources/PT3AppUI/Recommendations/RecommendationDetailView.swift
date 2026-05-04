#if canImport(SwiftUI)
import SwiftUI

public struct RecommendationDetailView: View {
    @Environment(\.dismiss) private var dismiss
    var state: RecommendationDetailUIState

    public init(state: RecommendationDetailUIState) {
        self.state = state
    }

    public var body: some View {
        NavigationStack {
            PT3Screen(bottomInset: 24) {
                VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(state.title)
                            .font(PT3Typography.heroTitle)
                        Text(state.shortExplanation)
                            .foregroundStyle(PT3Colors.textSecondary)
                    }
                    HStack {
                        PT3ConfidenceBadge(state.confidence)
                        PT3EvidenceBadge(state.evidenceGrade)
                    }
                    RecommendationSignalListView(signals: state.detectedSignals)
                    PT3CoachMessageCard(title: "Verwacht effect", message: state.expectedEffect, tint: PT3Colors.accentEnergy)
                    PT3CoachMessageCard(title: "Risico", message: state.risk, tint: PT3Colors.accentWarning)
                    RecommendationAlternativeActionsView(actions: state.alternativeActions)
                    RecommendationActionButtons()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluit") { dismiss() }
                }
            }
        }
    }
}
#endif
