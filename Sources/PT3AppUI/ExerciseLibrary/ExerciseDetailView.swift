#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ExerciseDetailView: View {
    @Environment(\.dismiss) private var dismiss
    var exercise: Exercise
    var viewModel: ExerciseLibraryViewModel

    public init(exercise: Exercise, viewModel: ExerciseLibraryViewModel) {
        self.exercise = exercise
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            PT3Screen(bottomInset: 24) {
                VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(exercise.canonicalName)
                            .font(PT3Typography.heroTitle)
                        Text("Default estimate · wordt persoonlijker met jouw data")
                            .foregroundStyle(PT3Colors.textSecondary)
                    }

                    ExerciseBiomechanicsCard(exercise: exercise)
                    ExerciseSubstitutionListView(exercise: exercise, viewModel: viewModel)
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
