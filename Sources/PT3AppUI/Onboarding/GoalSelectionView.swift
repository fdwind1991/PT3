#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct GoalSelectionView: View {
    @Binding var goal: TrainingGoal
    @Binding var experience: TrainingExperience

    public init(goal: Binding<TrainingGoal>, experience: Binding<TrainingExperience>) {
        _goal = goal
        _experience = experience
    }

    public var body: some View {
        OnboardingStepView(title: "Doel en ervaring", message: "PT 3.0 gebruikt dit alleen als startcontext. Je logs worden belangrijker dan je label.", systemImage: "target") {
            Picker("Doel", selection: $goal) {
                Text("Hypertrofie").tag(TrainingGoal.hypertrophy)
                Text("Kracht").tag(TrainingGoal.strength)
                Text("Recomp").tag(TrainingGoal.recomp)
                Text("Onderhoud").tag(TrainingGoal.maintenance)
            }
            .pickerStyle(.segmented)
            Picker("Ervaring", selection: $experience) {
                Text("Intermediate").tag(TrainingExperience.intermediate)
                Text("Advanced").tag(TrainingExperience.advanced)
                Text("Elite").tag(TrainingExperience.elite)
            }
            .pickerStyle(.segmented)
        }
    }
}
#endif
