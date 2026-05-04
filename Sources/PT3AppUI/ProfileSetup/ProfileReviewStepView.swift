#if canImport(SwiftUI)
import SwiftUI

public struct ProfileReviewStepView: View {
    private let viewModel: ProfileSetupViewModel

    public init(viewModel: ProfileSetupViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Controleer je profiel")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                Text("Profiel-priors zijn zwak en worden later overschreven door je echte trainingsdata.")
                    .font(PT3Typography.body)
                    .foregroundStyle(PT3Colors.textSecondary)
                ForEach(viewModel.reviewSummary, id: \.self) { item in
                    PT3SignalRow(
                        title: item,
                        value: "",
                        explanation: "Aanpasbaar in profielinstellingen.",
                        systemImage: "checkmark.circle",
                        tint: PT3Colors.accentSuccess
                    )
                }
            }
        }
    }
}
#endif
