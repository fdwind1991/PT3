#if canImport(SwiftUI)
import SwiftUI

public struct WorkoutStartCard: View {
    var state: WorkoutUIState
    var action: () -> Void

    public init(state: WorkoutUIState, action: @escaping () -> Void) {
        self.state = state
        self.action = action
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.accentEnergy.opacity(0.16)) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(state.title)
                            .font(PT3Typography.sectionTitle)
                        Text(state.targetMuscles.prefix(3).joined(separator: " · "))
                            .foregroundStyle(PT3Colors.textSecondary)
                    }
                    Spacer()
                    PT3StatusBadge("Watch-ready", color: PT3Colors.accentRecovery, systemImage: "applewatch")
                }
                Text("Geschatte sessie: 60-80 min. Houd compounds technisch en isolaties scherp.")
                    .foregroundStyle(PT3Colors.textSecondary)
                PT3PrimaryButton("Start training", systemImage: PT3Symbols.start, action: action)
            }
        }
    }
}
#endif
