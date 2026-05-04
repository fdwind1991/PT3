#if canImport(SwiftUI)
import SwiftUI

public struct PT3Shadow {
    public var color: Color
    public var radius: CGFloat
    public var x: CGFloat
    public var y: CGFloat

    public init(color: Color, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) {
        self.color = color
        self.radius = radius
        self.x = x
        self.y = y
    }
}

public enum PT3Shadows {
    public static let card = PT3Shadow(color: .black.opacity(0.20), radius: 18, y: 10)
    public static let floatingBar = PT3Shadow(color: .black.opacity(0.35), radius: 24, y: 12)
    public static let subtle = PT3Shadow(color: .black.opacity(0.14), radius: 10, y: 6)
}

public extension View {
    func pt3Shadow(_ shadow: PT3Shadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
    }
}
#endif
