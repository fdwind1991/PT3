#if canImport(SwiftUI)
import SwiftUI

public struct TodayCardioCard: View {
    var action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.accentCardio.opacity(0.12)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Cardio basis", systemImage: PT3Symbols.cardio)
                        .font(PT3Typography.sectionTitle)
                    Spacer()
                    PT3StatusBadge("laag risico", color: PT3Colors.accentCardio)
                }
                Text("Wandelen blijft de standaard als bodybuilding-vriendelijke cardio. Geen prestatiejacht, wel work capacity.")
                    .foregroundStyle(PT3Colors.textSecondary)
                PT3SecondaryButton("Bekijk wandeling", systemImage: PT3Symbols.walk, action: action)
            }
        }
    }
}
#endif
