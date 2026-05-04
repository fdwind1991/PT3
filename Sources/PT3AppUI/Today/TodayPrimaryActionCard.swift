#if canImport(SwiftUI)
import SwiftUI

public struct TodayPrimaryActionCard: View {
    var state: DailyCoachUIState
    var action: () -> Void

    public init(state: DailyCoachUIState, action: @escaping () -> Void) {
        self.state = state
        self.action = action
    }

    public var body: some View {
        PT3Card(fill: state.trainingType.tint.opacity(0.18)) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(state.primaryAction.title)
                            .font(PT3Typography.sectionTitle)
                        Text(state.primaryAction.subtitle)
                            .foregroundStyle(PT3Colors.textSecondary)
                    }
                    Spacer()
                    Image(systemName: state.primaryAction.symbol)
                        .font(.title2)
                        .foregroundStyle(state.trainingType.tint)
                }
                if state.primaryAction.actionKind == .fullRest {
                    PT3SecondaryButton("Bekijk uitleg", systemImage: "questionmark.circle", action: action)
                } else {
                    PT3PrimaryButton(state.primaryAction.title, systemImage: state.primaryAction.symbol, action: action)
                }
            }
        }
    }
}
#endif
