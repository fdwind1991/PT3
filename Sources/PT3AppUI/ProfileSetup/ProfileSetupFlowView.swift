#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ProfileSetupFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ProfileSetupViewModel()
    private let onSave: (UserProfile) -> Void

    public init(onSave: @escaping (UserProfile) -> Void = { _ in }) {
        self.onSave = onSave
    }

    public var body: some View {
        NavigationStack {
            PT3Screen(bottomInset: 28) {
                VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                    PT3ProgressPath(value: viewModel.progress, accent: PT3Colors.accentEnergy)
                    currentStep
                    HStack {
                        if viewModel.step != .intro {
                            PT3SecondaryButton("Terug", systemImage: "chevron.left") {
                                viewModel.goBack()
                            }
                        }
                        PT3PrimaryButton(viewModel.primaryCTATitle, systemImage: viewModel.step == .review ? "checkmark" : "chevron.right") {
                            if viewModel.step == .review {
                                onSave(viewModel.makeProfile())
                                dismiss()
                            } else {
                                viewModel.advance()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Profiel")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Later") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var currentStep: some View {
        switch viewModel.step {
        case .intro:
            ProfileIntroStepView()
        case .basics:
            ProfileBasicsStepView(viewModel: viewModel)
        case .sexAndTrainingNorm:
            SexAndTrainingNormStepView(viewModel: viewModel)
        case .bodyMetrics:
            BodyMetricsStepView(viewModel: viewModel)
        case .healthKitImport:
            HealthKitProfileImportView(viewModel: viewModel)
        case .experience:
            TrainingExperienceStepView(viewModel: viewModel)
        case .strengthBaseline:
            StrengthBaselineStepView(viewModel: viewModel)
        case .review:
            ProfileReviewStepView(viewModel: viewModel)
        }
    }
}

private struct ProfileIntroStepView: View {
    var body: some View {
        PT3CoachMessageCard(
            title: "Sterker startpunt",
            message: "PT 3.0 gebruikt je profiel om krachtlevels eerlijker te beoordelen. Alles is optioneel en later aanpasbaar.",
            tint: PT3Colors.accentEnergy
        )
    }
}
#endif
