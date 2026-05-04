#if canImport(SwiftUI)
import SwiftUI

public struct DailyReadinessPathView: View {
    var state: DailyCoachUIState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(state: DailyCoachUIState) {
        self.state = state
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.surfaceSecondary) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Readiness pad")
                        .font(PT3Typography.cardTitle)
                    Spacer()
                    PT3ConfidenceBadge(state.confidenceLabel)
                }
                PT3ProgressPath(value: state.readinessScore / 100, accent: state.readinessState.tint)
                    .animation(PT3Motion.animation(PT3Motion.readinessTransition, reduceMotion: reduceMotion), value: state.readinessScore)
                HStack {
                    Text("Rust")
                    Spacer()
                    Text("Technisch")
                    Spacer()
                    Text("Train")
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(PT3Colors.textTertiary)
            }
        }
    }
}
#endif
