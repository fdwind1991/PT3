#if canImport(SwiftUI)
import SwiftUI

public struct AppleWatchSetupView: View {
    @Binding var hasAppleWatch: Bool

    public init(hasAppleWatch: Binding<Bool>) {
        _hasAppleWatch = hasAppleWatch
    }

    public var body: some View {
        PT3Card {
            Toggle(isOn: $hasAppleWatch) {
                Label("Apple Watch beschikbaar", systemImage: "applewatch")
                    .font(PT3Typography.cardTitle)
            }
            Text("Watch logging blijft compact: set klaar, RIR, timer en hartslag.")
                .foregroundStyle(PT3Colors.textSecondary)
        }
    }
}
#endif
