#if canImport(SwiftUI)
import SwiftUI

public struct PT3WorkoutExerciseCard: View {
    var exercise: WorkoutExerciseUIState

    public init(exercise: WorkoutExerciseUIState) {
        self.exercise = exercise
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.surfaceSecondary) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(exercise.title)
                            .font(PT3Typography.cardTitle)
                        Text(exercise.target)
                            .font(.subheadline)
                            .foregroundStyle(PT3Colors.textSecondary)
                    }
                    Spacer()
                    Text("\(exercise.completedSets)/\(exercise.targetSets)")
                        .font(PT3Typography.metricSmall)
                        .foregroundStyle(PT3Colors.accentEnergy)
                }

                HStack {
                    ForEach(exercise.muscleBadges.prefix(2), id: \.self) { muscle in
                        PT3MuscleBadge(muscle)
                    }
                }

                if !exercise.profileBadges.isEmpty {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(exercise.profileBadges, id: \.self) { badge in
                                PT3Chip(badge, tint: PT3Colors.accentRecovery)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }

                if let warning = exercise.warning {
                    PT3StatusBadge(warning, color: PT3Colors.accentWarning, systemImage: PT3Symbols.warning)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
#endif
