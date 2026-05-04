#if canImport(SwiftUI)
import SwiftUI

public struct WorkoutRestTimerView: View {
    var state: RestTimerUIState

    public init(state: RestTimerUIState) {
        self.state = state
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.accentRecovery.opacity(0.14)) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Rusttimer", systemImage: PT3Symbols.timer)
                    .font(PT3Typography.sectionTitle)
                Text(timeString(state.seconds))
                    .font(PT3Typography.timerDisplay)
                    .foregroundStyle(state.isWarning ? PT3Colors.accentWarning : PT3Colors.textPrimary)
                    .minimumScaleFactor(0.6)
                    .accessibilityLabel("Rusttimer \(state.seconds) seconden")
                Text(state.reason)
                    .foregroundStyle(PT3Colors.textSecondary)
            }
        }
    }

    private func timeString(_ seconds: Int) -> String {
        "\(seconds / 60):\(String(format: "%02d", seconds % 60))"
    }
}
#endif
