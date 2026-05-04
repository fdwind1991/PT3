#if canImport(SwiftUI)
import SwiftUI

public struct WatchCardioPrescriptionView: View {
    private let currentHeartRate: Int?
    private let targetRange: ClosedRange<Int>?
    private let elapsedMinutes: Int
    private let durationMinutes: Int

    public init(
        currentHeartRate: Int?,
        targetRange: ClosedRange<Int>?,
        elapsedMinutes: Int,
        durationMinutes: Int
    ) {
        self.currentHeartRate = currentHeartRate
        self.targetRange = targetRange
        self.elapsedMinutes = elapsedMinutes
        self.durationMinutes = durationMinutes
    }

    public var body: some View {
        VStack(spacing: 8) {
            Label("Herstelwandeling", systemImage: "figure.walk")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(currentHeartRate.map { "\($0)" } ?? "--")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(targetText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ProgressView(value: Double(elapsedMinutes), total: Double(max(durationMinutes, 1)))
            Text("\(elapsedMinutes)/\(durationMinutes) min")
                .font(.caption2.monospacedDigit())
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Cardio. Hartslag \(currentHeartRate ?? 0). \(targetText). \(elapsedMinutes) van \(durationMinutes) minuten.")
    }

    private var targetText: String {
        guard let targetRange else { return "RPE 2-4 · makkelijk praten" }
        return "Doel \(targetRange.lowerBound)-\(targetRange.upperBound) bpm"
    }
}
#endif
