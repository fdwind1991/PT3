#if canImport(SwiftUI)
import Foundation
import Observation
import PT3Core

@MainActor
@Observable
public final class OnboardingViewModel {
    public var name: String = ""
    public var bodyweight: Double = 82
    public var trainingExperience: TrainingExperience = .advanced
    public var goal: TrainingGoal = .hypertrophy
    public var useHealthKit: Bool = true
    public var hasAppleWatch: Bool = true
    public var injuryNotes: String = ""
    public var step: Int = 0

    public init() {}

    public var progress: Double {
        Double(step + 1) / 5
    }

    public func makeProfile() -> UserProfile {
        let constraints = injuryNotes
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return UserProfile(
            name: name.isEmpty ? "Atleet" : name,
            bodyweightKg: bodyweight,
            trainingExperience: trainingExperience,
            goal: goal,
            preferredSplit: .pplAB,
            injuryConstraints: constraints
        )
    }
}
#endif
