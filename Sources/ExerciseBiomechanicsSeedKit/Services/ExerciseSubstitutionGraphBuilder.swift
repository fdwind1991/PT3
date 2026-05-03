import Foundation

public struct ExerciseSubstitutionGraph: Equatable, Sendable {
    public var groupsById: [String: ExerciseSubstitutionGroupSeedRecord]
    public var exerciseIdsByGroupId: [String: [String]]
    public var groupIdByExerciseId: [String: String]

    public init(groups: [ExerciseSubstitutionGroupSeedRecord]) {
        self.groupsById = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0) })
        self.exerciseIdsByGroupId = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.exercises) })
        var reverse: [String: String] = [:]
        for group in groups {
            for exerciseId in group.exercises {
                reverse[exerciseId] = group.id
            }
        }
        self.groupIdByExerciseId = reverse
    }

    public func closeAlternatives(for exerciseId: String) -> [String] {
        guard let groupId = groupIdByExerciseId[exerciseId] else { return [] }
        return exerciseIdsByGroupId[groupId]?.filter { $0 != exerciseId } ?? []
    }
}

public struct ExerciseSubstitutionGraphBuilder: Sendable {
    public let config: ExerciseSeedNormalizationConfig

    public init(config: ExerciseSeedNormalizationConfig = .defaultAdvancedNaturalBodybuilding) {
        self.config = config
    }

    public func buildGraph(from bundle: ExerciseBiomechanicsSeedBundle) -> ExerciseSubstitutionGraph {
        ExerciseSubstitutionGraph(groups: bundle.substitutionGroups)
    }

    public func lowerFatigueAlternatives(for exerciseId: String, in bundle: ExerciseBiomechanicsSeedBundle) -> [String] {
        rankedAlternatives(for: exerciseId, in: bundle) { candidate, current in
            candidate.fatigueCostSystemic <= current.fatigueCostSystemic - config.lowerFatigueDelta
        } sort: { left, right in
            if left.fatigueCostSystemic == right.fatigueCostSystemic { return left.stimulusToFatigueEstimate > right.stimulusToFatigueEstimate }
            return left.fatigueCostSystemic < right.fatigueCostSystemic
        }
    }

    public func lowerJointStressAlternatives(for exerciseId: String, in bundle: ExerciseBiomechanicsSeedBundle) -> [String] {
        rankedAlternatives(for: exerciseId, in: bundle) { candidate, current in
            candidate.maximumJointStress <= current.maximumJointStress - config.lowerJointStressDelta
        } sort: { left, right in
            left.maximumJointStress < right.maximumJointStress
        }
    }

    public func lengthenedBiasedAlternatives(for exerciseId: String, in bundle: ExerciseBiomechanicsSeedBundle) -> [String] {
        profileFilteredAlternatives(for: exerciseId, in: bundle) { profile in
            profile.role == .primary && profile.lengthenedStimulusCoefficient >= config.highLengthenedThreshold
        }
    }

    public func machineCableAlternatives(for exerciseId: String, in bundle: ExerciseBiomechanicsSeedBundle) -> [String] {
        guard let exercise = bundle.exercisesByID[exerciseId],
              let group = bundle.substitutionGroupsByID[exercise.substitutionGroupId] else { return [] }
        return group.exercises.filter { candidateId in
            candidateId != exerciseId
                && bundle.exercisesByID[candidateId]?.equipment.contains(where: config.stableEquipment.contains) == true
        }
    }
}

private extension ExerciseSubstitutionGraphBuilder {
    func rankedAlternatives(
        for exerciseId: String,
        in bundle: ExerciseBiomechanicsSeedBundle,
        matching predicate: (ExerciseBiomechanicsSeedRecord, ExerciseBiomechanicsSeedRecord) -> Bool,
        sort: (ExerciseBiomechanicsSeedRecord, ExerciseBiomechanicsSeedRecord) -> Bool
    ) -> [String] {
        guard let exercise = bundle.exercisesByID[exerciseId],
              let group = bundle.substitutionGroupsByID[exercise.substitutionGroupId],
              let current = bundle.biomechanicsByExerciseID[exerciseId] else { return [] }

        return group.exercises
            .filter { $0 != exerciseId }
            .compactMap { bundle.biomechanicsByExerciseID[$0] }
            .filter { predicate($0, current) }
            .sorted(by: sort)
            .map(\.exerciseId)
    }

    func profileFilteredAlternatives(
        for exerciseId: String,
        in bundle: ExerciseBiomechanicsSeedBundle,
        matching predicate: (ExerciseStimulusProfileSeedRecord) -> Bool
    ) -> [String] {
        guard let exercise = bundle.exercisesByID[exerciseId],
              let group = bundle.substitutionGroupsByID[exercise.substitutionGroupId] else { return [] }

        return group.exercises.filter { candidateId in
            candidateId != exerciseId && (bundle.stimulusProfilesByExerciseID[candidateId] ?? []).contains(where: predicate)
        }
    }
}
