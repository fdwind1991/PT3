#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct OnboardingFlowView: View {
    @Environment(\.dismiss) private var dismiss
    private var environment: PT3AppEnvironment
    @State private var viewModel = OnboardingViewModel()

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        NavigationStack {
            PT3Screen(bottomInset: 24) {
                VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                    PT3ProgressPath(value: viewModel.progress, accent: PT3Colors.accentEnergy)
                    currentStep
                    HStack {
                        if viewModel.step > 0 {
                            PT3SecondaryButton("Terug", systemImage: "chevron.left") {
                                viewModel.step -= 1
                            }
                        }
                        PT3PrimaryButton(viewModel.step == 4 ? "Start PT 3.0" : "Volgende", systemImage: "chevron.right") {
                            if viewModel.step == 4 {
                                environment.completeOnboarding(profile: viewModel.makeProfile())
                                environment.privacySettings.useHealthDataLocallyOnly = true
                                environment.privacySettings.allowHealthDataSync = false
                                dismiss()
                            } else {
                                viewModel.step += 1
                            }
                        }
                    }
                }
            }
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
        case 0:
            OnboardingStepView(title: "Welkom bij PT 3.0", message: "We starten met PPL x2 om data te verzamelen. Daarna wordt je planning dynamischer.", systemImage: "figure.strengthtraining.traditional") {
                TextField("Naam", text: $viewModel.name)
                    .textFieldStyle(.roundedBorder)
                Stepper(value: $viewModel.bodyweight, in: 40...160, step: 0.5) {
                    Text("Lichaamsgewicht \(viewModel.bodyweight, specifier: "%.1f") kg")
                }
            }
        case 1:
            GoalSelectionView(goal: $viewModel.goal, experience: $viewModel.trainingExperience)
        case 2:
            EquipmentSelectionView()
        case 3:
            InjuryConstraintsView(injuryNotes: $viewModel.injuryNotes)
        default:
            VStack(spacing: PT3Spacing.sectionSpacing) {
                HealthKitPermissionView(useHealthKit: $viewModel.useHealthKit)
                AppleWatchSetupView(hasAppleWatch: $viewModel.hasAppleWatch)
                BootstrapPlanIntroView()
            }
        }
    }
}
#endif
