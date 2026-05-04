#if canImport(SwiftUI)
import SwiftUI

public enum PT3Theme {
    public static func apply(to view: some View) -> some View {
        view
            .font(PT3Typography.body)
            .foregroundStyle(PT3Colors.textPrimary)
            .tint(PT3Colors.accentEnergy)
    }
}

public extension View {
    func pt3ScreenBackground() -> some View {
        background {
            ZStack {
                PT3Colors.quietBackgroundGradient.ignoresSafeArea()
                Circle()
                    .fill(PT3Colors.accentEnergy.opacity(0.12))
                    .blur(radius: 70)
                    .frame(width: 260, height: 260)
                    .offset(x: -150, y: -260)
                Circle()
                    .fill(PT3Colors.accentRecovery.opacity(0.10))
                    .blur(radius: 80)
                    .frame(width: 280, height: 280)
                    .offset(x: 170, y: -60)
            }
        }
    }
}
#endif
