#if canImport(SwiftUI)
import SwiftUI

public struct RecommendationActionButtons: View {
    public init() {}

    public var body: some View {
        VStack(spacing: 10) {
            PT3PrimaryButton("Accepteren", systemImage: "checkmark.circle.fill") {
                PT3Haptics.recommendationAccepted()
            }
            HStack {
                PT3SecondaryButton("Aanpassen", systemImage: "slider.horizontal.3") {}
                PT3SecondaryButton("Niet nu", systemImage: "clock") {}
            }
        }
    }
}
#endif
