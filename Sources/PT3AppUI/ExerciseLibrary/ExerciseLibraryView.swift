#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ExerciseLibraryView: View {
    private let seed: ExerciseLibrarySeed
    @State private var query = ""

    public init(seed: ExerciseLibrarySeed = ExerciseSeedData.makeSeed()) {
        self.seed = seed
    }

    private var filtered: [Exercise] {
        guard !query.isEmpty else { return seed.exercises }
        return seed.exercises.filter {
            $0.canonicalName.localizedCaseInsensitiveContains(query)
                || $0.displayNameNL.localizedCaseInsensitiveContains(query)
                || $0.aliases.contains(where: { $0.localizedCaseInsensitiveContains(query) })
        }
    }

    public var body: some View {
        List(filtered) { exercise in
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.canonicalName)
                    .font(.headline)
                Text("\(exercise.category.rawValue) · \(exercise.movementPattern.rawValue) · fatigue \(exercise.fatigueCost)/10")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .searchable(text: $query, prompt: "Zoek oefening")
        .navigationTitle("Oefeningen")
    }
}
#endif
