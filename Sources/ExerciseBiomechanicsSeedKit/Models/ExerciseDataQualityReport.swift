import Foundation

public struct ExerciseDataQualityReport: Equatable, Sendable {
    public var totalExerciseCount: Int
    public var muscleCount: Int
    public var substitutionGroupCount: Int
    public var countPerMuscleGroup: [SeedMuscleGroup: Int]
    public var countPerEquipment: [SeedEquipment: Int]
    public var countPerMovementPattern: [SeedMovementPattern: Int]
    public var countPerSubstitutionGroup: [String: Int]
    public var unknownResistanceProfilePercentage: Double
    public var lowConfidenceRecordPercentage: Double
    public var musclesWithoutEnoughDirectExercises: [String]
    public var exercisesWithoutLowFatigueAlternative: [String]
    public var exercisesWithoutMachineCableAlternative: [String]
    public var substitutionGroupsTooSmall: [String]
    public var recordsNeedingHumanReview: [String]

    public init(
        totalExerciseCount: Int,
        muscleCount: Int,
        substitutionGroupCount: Int,
        countPerMuscleGroup: [SeedMuscleGroup: Int],
        countPerEquipment: [SeedEquipment: Int],
        countPerMovementPattern: [SeedMovementPattern: Int],
        countPerSubstitutionGroup: [String: Int],
        unknownResistanceProfilePercentage: Double,
        lowConfidenceRecordPercentage: Double,
        musclesWithoutEnoughDirectExercises: [String],
        exercisesWithoutLowFatigueAlternative: [String],
        exercisesWithoutMachineCableAlternative: [String],
        substitutionGroupsTooSmall: [String],
        recordsNeedingHumanReview: [String]
    ) {
        self.totalExerciseCount = totalExerciseCount
        self.muscleCount = muscleCount
        self.substitutionGroupCount = substitutionGroupCount
        self.countPerMuscleGroup = countPerMuscleGroup
        self.countPerEquipment = countPerEquipment
        self.countPerMovementPattern = countPerMovementPattern
        self.countPerSubstitutionGroup = countPerSubstitutionGroup
        self.unknownResistanceProfilePercentage = unknownResistanceProfilePercentage
        self.lowConfidenceRecordPercentage = lowConfidenceRecordPercentage
        self.musclesWithoutEnoughDirectExercises = musclesWithoutEnoughDirectExercises
        self.exercisesWithoutLowFatigueAlternative = exercisesWithoutLowFatigueAlternative
        self.exercisesWithoutMachineCableAlternative = exercisesWithoutMachineCableAlternative
        self.substitutionGroupsTooSmall = substitutionGroupsTooSmall
        self.recordsNeedingHumanReview = recordsNeedingHumanReview
    }

    public var debugSummary: String {
        """
        Exercise Seed Quality Report
        - Exercises: \(totalExerciseCount)
        - Muscles: \(muscleCount)
        - Substitution groups: \(substitutionGroupCount)
        - Unknown resistance profiles: \(String(format: "%.1f", unknownResistanceProfilePercentage))%
        - Low confidence records: \(String(format: "%.1f", lowConfidenceRecordPercentage))%
        - Groups requiring review: \(substitutionGroupsTooSmall.count)
        """
    }
}

public struct RawMuscleSeedFile: Codable, Equatable, Sendable {
    public var includeCoreMuscleSeed: Bool
    public var additionalMuscles: [MuscleSeedRecord]

    public init(includeCoreMuscleSeed: Bool, additionalMuscles: [MuscleSeedRecord]) {
        self.includeCoreMuscleSeed = includeCoreMuscleSeed
        self.additionalMuscles = additionalMuscles
    }
}

public struct ExerciseBiomechanicsSeedBundle: Equatable, Sendable {
    public var seedVersion: SeedVersion
    public var muscles: [MuscleSeedRecord]
    public var exercises: [ExerciseSeedRecord]
    public var biomechanics: [ExerciseBiomechanicsSeedRecord]
    public var stimulusProfiles: [ExerciseStimulusProfileSeedRecord]
    public var substitutionGroups: [ExerciseSubstitutionGroupSeedRecord]

    public init(
        seedVersion: SeedVersion,
        muscles: [MuscleSeedRecord],
        exercises: [ExerciseSeedRecord],
        biomechanics: [ExerciseBiomechanicsSeedRecord],
        stimulusProfiles: [ExerciseStimulusProfileSeedRecord],
        substitutionGroups: [ExerciseSubstitutionGroupSeedRecord]
    ) {
        self.seedVersion = seedVersion
        self.muscles = muscles
        self.exercises = exercises
        self.biomechanics = biomechanics
        self.stimulusProfiles = stimulusProfiles
        self.substitutionGroups = substitutionGroups
    }

    public var exercisesByID: [String: ExerciseSeedRecord] {
        Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })
    }

    public var biomechanicsByExerciseID: [String: ExerciseBiomechanicsSeedRecord] {
        Dictionary(uniqueKeysWithValues: biomechanics.map { ($0.exerciseId, $0) })
    }

    public var stimulusProfilesByExerciseID: [String: [ExerciseStimulusProfileSeedRecord]] {
        Dictionary(grouping: stimulusProfiles, by: \.exerciseId)
    }

    public var substitutionGroupsByID: [String: ExerciseSubstitutionGroupSeedRecord] {
        Dictionary(uniqueKeysWithValues: substitutionGroups.map { ($0.id, $0) })
    }
}
