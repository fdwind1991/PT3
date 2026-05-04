#if canImport(SwiftUI)
import SwiftUI

public enum PT3Typography {
    public static let heroTitle = Font.system(.largeTitle, design: .rounded, weight: .bold)
    public static let heroSubtitle = Font.system(.title3, design: .rounded, weight: .regular)
    public static let sectionTitle = Font.system(.title3, design: .rounded, weight: .semibold)
    public static let cardTitle = Font.system(.headline, design: .rounded, weight: .semibold)
    public static let body = Font.system(.body, design: .rounded, weight: .regular)
    public static let caption = Font.system(.caption, design: .rounded, weight: .medium)
    public static let metricLarge = Font.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit()
    public static let metricSmall = Font.system(.callout, design: .rounded, weight: .semibold).monospacedDigit()
    public static let timerDisplay = Font.system(size: 72, weight: .bold, design: .rounded).monospacedDigit()
}
#endif
