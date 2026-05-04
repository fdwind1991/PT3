#if canImport(SwiftUI)
import SwiftUI

public struct WatchRestTimerView: View {
    private let seconds: Int
    private let nextSetLabel: String
    private let isWarning: Bool

    public init(seconds: Int, nextSetLabel: String, isWarning: Bool = false) {
        self.seconds = seconds
        self.nextSetLabel = nextSetLabel
        self.isWarning = isWarning
    }

    public var body: some View {
        VStack(spacing: 4) {
            Text(format(seconds))
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(isWarning ? .orange : .primary)
            Text(nextSetLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Rusttimer \(seconds) seconden. \(nextSetLabel)")
    }

    private func format(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        return "\(minutes):\(String(format: "%02d", remainder))"
    }
}
#endif
