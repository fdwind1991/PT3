#if canImport(SwiftUI)
import SwiftUI

public struct TodayHeroCard: View {
    var state: DailyCoachUIState

    public init(state: DailyCoachUIState) {
        self.state = state
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.surfacePrimary) {
            VStack(alignment: .leading, spacing: 18) {
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(PT3Colors.warmGradient.opacity(0.55))
                        .frame(height: 150)
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: state.trainingType.symbol)
                                .font(.system(size: 72, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.25))
                                .padding(22)
                        }
                    VStack(alignment: .leading, spacing: 8) {
                        PT3StatusBadge(state.trainingType.labelNL, color: state.trainingType.tint, systemImage: state.trainingType.symbol)
                        Text(state.visualState)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.82))
                    }
                    .padding(18)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(state.headline)
                        .font(PT3Typography.heroTitle)
                        .foregroundStyle(PT3Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(state.message)
                        .font(PT3Typography.heroSubtitle)
                        .foregroundStyle(PT3Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(state.headline). \(state.message)")
    }
}
#endif
