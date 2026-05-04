#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ExerciseSubstitutionListView: View {
    var exercise: Exercise
    var viewModel: ExerciseLibraryViewModel

    public init(exercise: Exercise, viewModel: ExerciseLibraryViewModel) {
        self.exercise = exercise
        self.viewModel = viewModel
    }

    public var body: some View {
        let alternatives = viewModel
            .filteredExercises(query: "", filter: .machineCable)
            .filter { $0.substitutionGroupId == exercise.substitutionGroupId && $0.id != exercise.id }
            .prefix(5)

        PT3Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Logische alternatieven")
                    .font(PT3Typography.sectionTitle)
                if alternatives.isEmpty {
                    Text("Geen stabiele machine/kabelvariant in deze seed-groep gevonden.")
                        .foregroundStyle(PT3Colors.textSecondary)
                } else {
                    ForEach(Array(alternatives)) { alternative in
                        PT3SignalRow(
                            title: alternative.canonicalName,
                            value: "fatigue \(alternative.fatigueCost)",
                            explanation: "Zelfde substitutiegroep: \(alternative.substitutionGroupId)",
                            systemImage: "arrow.triangle.2.circlepath",
                            tint: PT3Colors.accentRecovery
                        )
                    }
                }
            }
        }
    }
}
#endif
