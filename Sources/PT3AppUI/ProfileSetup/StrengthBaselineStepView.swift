#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct StrengthBaselineStepView: View {
    @Bindable private var viewModel: ProfileSetupViewModel

    public init(viewModel: ProfileSetupViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Strength baseline")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                Text("Vul alleen in wat je weet. PT 3.0 leert vanzelf verder uit je trainingen.")
                    .font(PT3Typography.body)
                    .foregroundStyle(PT3Colors.textSecondary)
                StrengthBaselineEditorView { entry in
                    viewModel.strengthBaselines.append(entry)
                }
                if viewModel.strengthBaselines.isEmpty {
                    PT3StatusBadge("Optioneel", color: PT3Colors.accentRecovery, systemImage: "forward")
                } else {
                    ForEach(viewModel.strengthBaselines) { entry in
                        PT3SignalRow(
                            title: entry.canonicalLiftName,
                            value: String(format: "%.1f kg x %d", entry.loadKg, entry.reps),
                            explanation: "Wordt alleen gebruikt als start-normalisatie.",
                            systemImage: "dumbbell",
                            tint: PT3Colors.accentEnergy
                        )
                    }
                }
            }
        }
    }
}
#endif
