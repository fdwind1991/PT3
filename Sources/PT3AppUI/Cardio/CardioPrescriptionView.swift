#if canImport(SwiftUI)
import SwiftUI

public struct CardioPrescriptionView: View {
    @Environment(\.dismiss) private var dismiss
    var state: CardioPrescriptionUIState

    public init(state: CardioPrescriptionUIState) {
        self.state = state
    }

    public var body: some View {
        NavigationStack {
            PT3Screen(bottomInset: 24) {
                VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(state.title)
                            .font(PT3Typography.heroTitle)
                        Text(state.goal)
                            .foregroundStyle(PT3Colors.textSecondary)
                    }
                    HeartRateZoneCard(state: state)
                    RecoveryWalkView(state: state)
                    CardioSessionSummaryView(state: state)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluit") { dismiss() }
                }
            }
        }
    }
}
#endif
