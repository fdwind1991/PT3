#if canImport(SwiftUI)
import Foundation
import PT3Core

public struct ExerciseLibraryViewModel {
    private let seed: ExerciseLibrarySeed

    public init(seed: ExerciseLibrarySeed = ExerciseSeedData.makeSeed()) {
        self.seed = seed
    }

    public func rows(query: String, filter: ExerciseLibraryFilter, equipment: Equipment? = nil) -> [ExerciseLibraryRowUIState] {
        filteredExercises(query: query, filter: filter, equipment: equipment).map(row)
    }

    public func filteredExercises(query: String, filter: ExerciseLibraryFilter, equipment: Equipment? = nil) -> [Exercise] {
        seed.exercises
            .filter { exercise in
                query.isEmpty
                    || exercise.canonicalName.localizedCaseInsensitiveContains(query)
                    || exercise.displayNameNL.localizedCaseInsensitiveContains(query)
                    || exercise.aliases.contains(where: { $0.localizedCaseInsensitiveContains(query) })
            }
            .filter { exercise in
                guard let equipment else { return true }
                return exercise.equipment.contains(equipment)
            }
            .filter { exercise in
                switch filter {
                case .all:
                    return true
                case .lowFatigue:
                    return exercise.fatigueCost <= 4
                case .lengthened:
                    return exercise.muscleLengthBias == .lengthened || exercise.resistanceProfile == .lengthenedLoaded
                case .machineCable:
                    return exercise.equipment.contains(.machine)
                        || exercise.equipment.contains(.cable)
                        || exercise.equipment.contains(.smithMachine)
                        || exercise.equipment.contains(.plateLoaded)
                case .jointFriendly:
                    return exercise.jointStress.maxScore <= 3
                case .highNeuralDemand:
                    return exercise.fatigueCost >= 8 || exercise.limitingFactor == .lowerBack || exercise.movementPattern == .hinge
                }
            }
            .sorted { $0.canonicalName < $1.canonicalName }
    }

    public func detail(for exercise: Exercise) -> RecommendationDetailUIState {
        RecommendationDetailUIState(
            title: exercise.canonicalName,
            shortExplanation: "Default estimate: \(exercise.displayNameNL). Bias en fatigue worden persoonlijker met jouw logs.",
            detectedSignals: [
                "Primary: \(muscleNames(exercise.primaryMuscles).joined(separator: ", "))",
                "Resistance profile: \(exercise.resistanceProfile.rawValue)",
                "Length bias: \(exercise.muscleLengthBias.rawValue)",
                "Fatigue cost: \(exercise.fatigueCost)/10"
            ],
            expectedEffect: "Bruikbaar voor stimulus-analyse en substituties binnen \(exercise.substitutionGroupId).",
            risk: "Joint stress max \(String(format: "%.0f", exercise.jointStress.maxScore))/10. Coëfficiënten zijn estimates.",
            confidence: exercise.stimulusPotential >= 7 ? "medium/hoog" : "medium",
            evidenceGrade: "biomechanics model",
            alternativeActions: ["Bekijk lagere fatigue variant", "Zoek lengthened alternatief", "Filter machine/kabel"]
        )
    }

    private func row(_ exercise: Exercise) -> ExerciseLibraryRowUIState {
        ExerciseLibraryRowUIState(
            id: exercise.id,
            title: exercise.canonicalName,
            subtitle: "\(exercise.category.rawValue) · \(exercise.movementPattern.rawValue)",
            badges: badges(for: exercise),
            fatigueLabel: "Fatigue \(exercise.fatigueCost)/10",
            confidenceLabel: exercise.stimulusPotential >= 7 ? "estimate medium/hoog" : "estimate medium"
        )
    }

    private func badges(for exercise: Exercise) -> [String] {
        var badges = [exercise.muscleLengthBias.rawValue]
        if exercise.equipment.contains(.machine) || exercise.equipment.contains(.cable) {
            badges.append("stabiel")
        }
        if exercise.jointStress.maxScore <= 3 {
            badges.append("joint friendly")
        }
        return badges
    }

    private func muscleNames(_ ids: [EntityID]) -> [String] {
        ids.compactMap { id in seed.muscles.first(where: { $0.id == id })?.name }
    }
}
#endif
