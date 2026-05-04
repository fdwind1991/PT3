#if canImport(SwiftUI)
import SwiftUI

public enum PT3Motion {
    public static let subtleScale: CGFloat = 0.98
    public static let cardAppear = Animation.spring(response: 0.42, dampingFraction: 0.88)
    public static let timerPulse = Animation.easeInOut(duration: 0.7)
    public static let tabTransition = Animation.spring(response: 0.32, dampingFraction: 0.82)
    public static let readinessTransition = Animation.spring(response: 0.55, dampingFraction: 0.90)

    public static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }
}
#endif
