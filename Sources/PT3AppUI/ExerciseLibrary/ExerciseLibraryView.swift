#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ExerciseLibraryView: View {
    private let seed: ExerciseLibrarySeed
    @State private var query = ""
    @State private var selectedFilter: ExerciseLibraryFilter = .all
    @State private var selectedExercise: Exercise?

    public init(seed: ExerciseLibrarySeed = ExerciseSeedData.makeSeed()) {
        self.seed = seed
    }

    public var body: some View {
        let viewModel = ExerciseLibraryViewModel(seed: seed)
        let exercises = viewModel.filteredExercises(query: query, filter: selectedFilter)

        PT3Screen(bottomInset: 32) {
            VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Oefeningen")
                        .font(PT3Typography.heroTitle)
                    Text("Zoek op doelspier, fatigue, profiel en equipment. Coëfficiënten zijn default estimates.")
                        .foregroundStyle(PT3Colors.textSecondary)
                }
                ExerciseSearchView(query: $query)
                ExerciseFilterBar(selectedFilter: $selectedFilter)

                LazyVStack(spacing: 12) {
                    ForEach(exercises) { exercise in
                        Button {
                            selectedExercise = exercise
                        } label: {
                            ExerciseRowView(row: viewModel.rows(query: exercise.canonicalName, filter: .all).first ?? fallbackRow(exercise))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle("Oefeningen")
        .sheet(item: $selectedExercise) { exercise in
            ExerciseDetailView(exercise: exercise, viewModel: viewModel)
                .presentationDetents([.large])
        }
    }

    private func fallbackRow(_ exercise: Exercise) -> ExerciseLibraryRowUIState {
        ExerciseLibraryRowUIState(
            id: exercise.id,
            title: exercise.canonicalName,
            subtitle: exercise.category.rawValue,
            badges: [],
            fatigueLabel: "Fatigue \(exercise.fatigueCost)/10",
            confidenceLabel: "estimate"
        )
    }
}

struct ExerciseRowView: View {
    var row: ExerciseLibraryRowUIState

    var body: some View {
        PT3Card(fill: PT3Colors.surfaceSecondary) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.title)
                            .font(PT3Typography.cardTitle)
                        Text(row.subtitle)
                            .foregroundStyle(PT3Colors.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(PT3Colors.textTertiary)
                }
                HStack {
                    PT3StatusBadge(row.fatigueLabel, color: PT3Colors.accentWarning)
                    PT3ConfidenceBadge(row.confidenceLabel)
                }
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(row.badges, id: \.self) { badge in
                            PT3Chip(badge, tint: PT3Colors.accentRecovery)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
#endif
