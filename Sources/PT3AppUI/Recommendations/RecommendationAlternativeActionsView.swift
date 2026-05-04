#if canImport(SwiftUI)
import SwiftUI

public struct RecommendationAlternativeActionsView: View {
    var actions: [String]

    public init(actions: [String]) {
        self.actions = actions
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Alternatieven")
                    .font(PT3Typography.sectionTitle)
                ForEach(actions, id: \.self) { action in
                    PT3Chip(action, systemImage: "arrow.turn.down.right", tint: PT3Colors.surfaceElevated)
                }
            }
        }
    }
}
#endif
