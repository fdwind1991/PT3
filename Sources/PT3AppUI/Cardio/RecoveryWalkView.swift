#if canImport(SwiftUI)
import SwiftUI

public struct RecoveryWalkView: View {
    var state: CardioPrescriptionUIState

    public init(state: CardioPrescriptionUIState) {
        self.state = state
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 12) {
                PT3SignalRow(title: "Duur", value: state.duration, explanation: "geen prestatiejacht", systemImage: PT3Symbols.timer, tint: PT3Colors.accentRecovery)
                PT3SignalRow(title: "Timing", value: state.timing, explanation: "laag conflict met hypertrofie", systemImage: "clock.fill", tint: PT3Colors.accentCardio)
                PT3SignalRow(title: "Interference", value: state.interferenceRisk, explanation: "bodybuilding blijft prioriteit", systemImage: "arrow.triangle.2.circlepath", tint: PT3Colors.accentSuccess)
            }
        }
    }
}
#endif
