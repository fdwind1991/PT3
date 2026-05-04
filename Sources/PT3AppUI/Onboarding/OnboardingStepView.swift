#if canImport(SwiftUI)
import SwiftUI

public struct OnboardingStepView<Content: View>: View {
    var title: String
    var message: String
    var systemImage: String
    var content: Content

    public init(title: String, message: String, systemImage: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.content = content()
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(PT3Colors.accentEnergy)
                Text(title)
                    .font(PT3Typography.heroTitle)
                Text(message)
                    .foregroundStyle(PT3Colors.textSecondary)
                content
            }
        }
    }
}
#endif
