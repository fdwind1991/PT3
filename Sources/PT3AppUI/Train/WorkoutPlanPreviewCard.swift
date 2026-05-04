#if canImport(SwiftUI)
import SwiftUI

public struct WorkoutPlanPreviewCard: View {
    var state: WorkoutUIState

    public init(state: WorkoutUIState) {
        self.state = state
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Plan preview")
                .font(PT3Typography.sectionTitle)
            ForEach(state.exercises.prefix(6)) { exercise in
                PT3WorkoutExerciseCard(exercise: exercise)
            }
        }
    }
}
#endif
