#if canImport(SwiftUI)
import SwiftUI

public struct WatchTodaySummaryView: View {
    private let dayType: String
    private let headline: String
    private let reason: String
    private let actionTitle: String
    private let action: () -> Void

    public init(
        dayType: String,
        headline: String,
        reason: String,
        actionTitle: String,
        action: @escaping () -> Void
    ) {
        self.dayType = dayType
        self.headline = headline
        self.reason = reason
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(dayType.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(headline)
                .font(.headline.weight(.semibold))
                .lineLimit(2)
            Text(reason)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
            Button(actionTitle, action: action)
                .font(.headline.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .accessibilityLabel(actionTitle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
#endif
