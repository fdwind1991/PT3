#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct TrainingExperienceStepView: View {
    @Bindable private var viewModel: ProfileSetupViewModel

    public init(viewModel: ProfileSetupViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 16) {
                Text("Trainingservaring")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                Picker("Niveau", selection: $viewModel.trainingExperience) {
                    Text("Beginner").tag(TrainingExperience.beginner)
                    Text("Intermediate").tag(TrainingExperience.intermediate)
                    Text("Advanced").tag(TrainingExperience.advanced)
                    Text("Elite").tag(TrainingExperience.elite)
                    Text("Onbekend").tag(TrainingExperience.unknown)
                }
                Picker("Doel", selection: $viewModel.primaryGoal) {
                    Text("Hypertrofie").tag(TrainingGoal.hypertrophy)
                    Text("Kracht").tag(TrainingGoal.strength)
                    Text("Recomp").tag(TrainingGoal.recomp)
                    Text("Onderhoud").tag(TrainingGoal.maintenance)
                }
                Toggle("Cardio basis verbeteren", isOn: $viewModel.cardioBaselineInterest)
            }
        }
    }
}
#endif
