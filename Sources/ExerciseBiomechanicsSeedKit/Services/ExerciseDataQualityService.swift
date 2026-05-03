import Foundation
import PT3Core

public struct ExerciseDataQualityService: Sendable {
    public let config: ExerciseSeedNormalizationConfig

    public init(config: ExerciseSeedNormalizationConfig = .defaultAdvancedNaturalBodybuilding) {
        self.config = config
    }

    public func makeReport(for bundle: ExerciseBiomechanicsSeedBundle) -> ExerciseDataQualityReport {
        let musclesById = Dictionary(uniqueKeysWithValues: bundle.muscles.map { ($0.id, $0) })
        let biomechanicsById = bundle.biomechanicsByExerciseID
        let groupsById = bundle.substitutionGroupsByID

        let countPerMuscleGroup = Dictionary(
            grouping: bundle.stimulusProfiles.compactMap { profile -> SeedMuscleGroup? in
                guard profile.role == .primary, profile.directnessCoefficient >= 0.60 else { return nil }
                return musclesById[profile.muscleId]?.group
            },
            by: { $0 }
        ).mapValues(\.count)

        let countPerEquipment = Dictionary(grouping: bundle.exercises.flatMap(\.equipment), by: { $0 }).mapValues(\.count)
        let countPerMovementPattern = Dictionary(grouping: bundle.exercises.map(\.movementPattern), by: { $0 }).mapValues(\.count)
        let countPerSubstitutionGroup = Dictionary(grouping: bundle.exercises.map(\.substitutionGroupId), by: { $0 }).mapValues(\.count)

        let unknownResistanceCount = bundle.biomechanics.filter { $0.resistanceProfile == .unknown }.count
        let lowConfidenceCount = bundle.exercises.filter { $0.confidence < config.lowConfidenceWarningThreshold }.count
        let denominator = max(bundle.exercises.count, 1)

        let musclesWithoutEnoughDirectExercises = config.minimumDirectExerciseCoverage.compactMap { group, minimum -> String? in
            let actual = countPerMuscleGroup[group] ?? 0
            return actual < minimum ? "\(group.rawValue): \(actual)/\(minimum)" : nil
        }.sorted()

        let exercisesWithoutLowFatigueAlternative = bundle.exercises.filter { exercise in
            guard let group = groupsById[exercise.substitutionGroupId] else { return true }
            return group.preferredForLowReadiness.filter { $0 != exercise.id }.isEmpty
        }.map(\.id)

        let exercisesWithoutMachineCableAlternative = bundle.exercises.filter { exercise in
            guard let bio = biomechanicsById[exercise.id], bio.fatigueCostSystemic >= 5, exercise.exerciseClass == .compound else { return false }
            guard let group = groupsById[exercise.substitutionGroupId] else { return true }
            return !group.exercises.contains { peerId in
                peerId != exercise.id && bundle.exercisesByID[peerId]?.equipment.contains(where: config.stableEquipment.contains) == true
            }
        }.map(\.id)

        let substitutionGroupsTooSmall = bundle.substitutionGroups
            .filter { $0.exercises.count < config.minimumSubstitutionGroupSize }
            .map(\.id)

        let recordsNeedingHumanReview = (
            bundle.muscles.filter(\.needsHumanReview).map(\.id)
            + bundle.exercises.filter(\.needsHumanReview).map(\.id)
            + bundle.biomechanics.filter(\.needsHumanReview).map(\.exerciseId)
            + bundle.substitutionGroups.filter(\.needsHumanReview).map(\.id)
        ).seedUniquedPreservingOrder()

        return ExerciseDataQualityReport(
            totalExerciseCount: bundle.exercises.count,
            muscleCount: bundle.muscles.count,
            substitutionGroupCount: bundle.substitutionGroups.count,
            countPerMuscleGroup: countPerMuscleGroup,
            countPerEquipment: countPerEquipment,
            countPerMovementPattern: countPerMovementPattern,
            countPerSubstitutionGroup: countPerSubstitutionGroup,
            unknownResistanceProfilePercentage: (Double(unknownResistanceCount) / Double(denominator)) * 100,
            lowConfidenceRecordPercentage: (Double(lowConfidenceCount) / Double(denominator)) * 100,
            musclesWithoutEnoughDirectExercises: musclesWithoutEnoughDirectExercises,
            exercisesWithoutLowFatigueAlternative: exercisesWithoutLowFatigueAlternative,
            exercisesWithoutMachineCableAlternative: exercisesWithoutMachineCableAlternative,
            substitutionGroupsTooSmall: substitutionGroupsTooSmall,
            recordsNeedingHumanReview: recordsNeedingHumanReview
        )
    }
}
