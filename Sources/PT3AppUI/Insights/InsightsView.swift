#if canImport(SwiftUI)
import SwiftUI

public struct InsightsView: View {
    private var environment: PT3AppEnvironment

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        let state = InsightsViewModel(environment: environment).state
        PT3Screen {
            VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Insights")
                        .font(PT3Typography.heroTitle)
                    Text("Rustige analyse van stimulus, herstel en patronen.")
                        .foregroundStyle(PT3Colors.textSecondary)
                }

                InsightOverviewCard(cards: state.weeklySummary)
                MuscleBalanceView(cards: state.muscleCards)
                RecoveryInsightView(cards: state.recoveryCards)
                CardioInsightView(cards: state.cardioCards)
                PersonalizedLearningInsightView(cards: state.learningCards)
            }
        }
    }
}
#endif
