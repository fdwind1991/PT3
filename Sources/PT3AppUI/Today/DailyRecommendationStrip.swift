#if canImport(SwiftUI)
import SwiftUI

public struct DailyRecommendationStrip: View {
    var chips: [RecommendationChipUIState]

    public init(chips: [RecommendationChipUIState]) {
        self.chips = chips
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Aanbevelingen")
                .font(PT3Typography.sectionTitle)
            ScrollView(.horizontal) {
                HStack(spacing: PT3Spacing.chipSpacing) {
                    ForEach(chips) { chip in
                        PT3Chip(chip.title, systemImage: chip.symbol, tint: chip.tintKind.tint)
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
        }
    }
}
#endif
