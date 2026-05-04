#if canImport(SwiftUI)
import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public struct PT3ColorPair: Equatable, Sendable {
    let light: RGB
    let dark: RGB

    public init(light: RGB, dark: RGB) {
        self.light = light
        self.dark = dark
    }
}

public struct RGB: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double
    let opacity: Double

    public init(_ red: Double, _ green: Double, _ blue: Double, opacity: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.opacity = opacity
    }
}

public extension Color {
    init(pt3 pair: PT3ColorPair) {
        #if canImport(UIKit)
        self.init(UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? pair.dark : pair.light
            return UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: rgb.opacity)
        })
        #elseif canImport(AppKit)
        self.init(NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let rgb = isDark ? pair.dark : pair.light
            return NSColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: rgb.opacity)
        })
        #else
        self.init(red: pair.dark.red, green: pair.dark.green, blue: pair.dark.blue, opacity: pair.dark.opacity)
        #endif
    }
}

public enum PT3Colors {
    public static let backgroundPrimary = Color(pt3: PT3ColorPair(
        light: RGB(0.96, 0.94, 0.90),
        dark: RGB(0.04, 0.05, 0.06)
    ))
    public static let backgroundSecondary = Color(pt3: PT3ColorPair(
        light: RGB(0.91, 0.89, 0.85),
        dark: RGB(0.08, 0.09, 0.11)
    ))
    public static let surfacePrimary = Color(pt3: PT3ColorPair(
        light: RGB(1.00, 0.98, 0.94),
        dark: RGB(0.12, 0.13, 0.15)
    ))
    public static let surfaceSecondary = Color(pt3: PT3ColorPair(
        light: RGB(0.96, 0.93, 0.88),
        dark: RGB(0.16, 0.17, 0.20)
    ))
    public static let surfaceElevated = Color(pt3: PT3ColorPair(
        light: RGB(1.00, 0.97, 0.91),
        dark: RGB(0.19, 0.20, 0.24)
    ))
    public static let textPrimary = Color(pt3: PT3ColorPair(
        light: RGB(0.10, 0.10, 0.11),
        dark: RGB(0.98, 0.96, 0.92)
    ))
    public static let textSecondary = Color(pt3: PT3ColorPair(
        light: RGB(0.34, 0.33, 0.31),
        dark: RGB(0.74, 0.72, 0.69)
    ))
    public static let textTertiary = Color(pt3: PT3ColorPair(
        light: RGB(0.50, 0.48, 0.45),
        dark: RGB(0.54, 0.55, 0.58)
    ))
    public static let accentEnergy = Color(pt3: PT3ColorPair(
        light: RGB(0.93, 0.36, 0.19),
        dark: RGB(1.00, 0.48, 0.27)
    ))
    public static let accentRecovery = Color(pt3: PT3ColorPair(
        light: RGB(0.18, 0.52, 0.78),
        dark: RGB(0.39, 0.72, 0.92)
    ))
    public static let accentCardio = Color(pt3: PT3ColorPair(
        light: RGB(0.18, 0.58, 0.50),
        dark: RGB(0.32, 0.78, 0.66)
    ))
    public static let accentWarning = Color(pt3: PT3ColorPair(
        light: RGB(0.84, 0.56, 0.14),
        dark: RGB(0.98, 0.71, 0.28)
    ))
    public static let accentRisk = Color(pt3: PT3ColorPair(
        light: RGB(0.77, 0.20, 0.20),
        dark: RGB(0.98, 0.38, 0.34)
    ))
    public static let accentSuccess = Color(pt3: PT3ColorPair(
        light: RGB(0.23, 0.61, 0.33),
        dark: RGB(0.45, 0.82, 0.48)
    ))
    public static let borderSubtle = Color(pt3: PT3ColorPair(
        light: RGB(0.18, 0.16, 0.12, opacity: 0.10),
        dark: RGB(1.00, 0.95, 0.86, opacity: 0.10)
    ))
    public static let separatorSubtle = Color(pt3: PT3ColorPair(
        light: RGB(0.18, 0.16, 0.12, opacity: 0.08),
        dark: RGB(1.00, 0.95, 0.86, opacity: 0.08)
    ))

    public static var warmGradient: LinearGradient {
        LinearGradient(
            colors: [accentEnergy.opacity(0.90), accentWarning.opacity(0.70), accentRecovery.opacity(0.45)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static var quietBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [backgroundSecondary, backgroundPrimary],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
#endif
