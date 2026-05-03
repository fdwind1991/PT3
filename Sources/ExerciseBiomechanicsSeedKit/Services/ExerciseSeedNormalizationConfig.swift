import Foundation

public struct ExerciseSeedNormalizationConfig: Equatable, Sendable {
    public var seedVersion: String
    public var schemaVersion: String
    public var reviewedYear: Int
    public var lowConfidenceWarningThreshold: Double
    public var minimumExerciseCount: Int
    public var minimumSubstitutionGroupSize: Int
    public var lowerFatigueDelta: Double
    public var lowerJointStressDelta: Double
    public var highLengthenedThreshold: Double
    public var highShortenedThreshold: Double
    public var lowSystemicFatigueThreshold: Double
    public var stableEquipment: Set<SeedEquipment>
    public var heavyFreeWeightEquipment: Set<SeedEquipment>
    public var majorMuscleGroups: Set<SeedMuscleGroup>
    public var minimumDirectExerciseCoverage: [SeedMuscleGroup: Int]

    public init(
        seedVersion: String = "2026.05.03-biomechanics-seed",
        schemaVersion: String = "1.0",
        reviewedYear: Int = 2026,
        lowConfidenceWarningThreshold: Double = 0.55,
        minimumExerciseCount: Int = 250,
        minimumSubstitutionGroupSize: Int = 2,
        lowerFatigueDelta: Double = 1.0,
        lowerJointStressDelta: Double = 1.0,
        highLengthenedThreshold: Double = 0.70,
        highShortenedThreshold: Double = 0.60,
        lowSystemicFatigueThreshold: Double = 3.0,
        stableEquipment: Set<SeedEquipment> = [.machine, .cable, .smithMachine, .plateLoadedMachine, .assistedMachine],
        heavyFreeWeightEquipment: Set<SeedEquipment> = [.barbell, .dumbbell, .trapBar, .safetyBar],
        majorMuscleGroups: Set<SeedMuscleGroup> = [.chest, .back, .shoulders, .biceps, .triceps, .quads, .hamstrings, .glutes, .calves, .abs],
        minimumDirectExerciseCoverage: [SeedMuscleGroup: Int] = [
            .chest: 24,
            .back: 34,
            .shoulders: 26,
            .biceps: 18,
            .triceps: 16,
            .forearms: 8,
            .quads: 19,
            .hamstrings: 15,
            .glutes: 16,
            .adductors: 4,
            .abductors: 4,
            .calves: 10,
            .abs: 14
        ]
    ) {
        self.seedVersion = seedVersion
        self.schemaVersion = schemaVersion
        self.reviewedYear = reviewedYear
        self.lowConfidenceWarningThreshold = lowConfidenceWarningThreshold
        self.minimumExerciseCount = minimumExerciseCount
        self.minimumSubstitutionGroupSize = minimumSubstitutionGroupSize
        self.lowerFatigueDelta = lowerFatigueDelta
        self.lowerJointStressDelta = lowerJointStressDelta
        self.highLengthenedThreshold = highLengthenedThreshold
        self.highShortenedThreshold = highShortenedThreshold
        self.lowSystemicFatigueThreshold = lowSystemicFatigueThreshold
        self.stableEquipment = stableEquipment
        self.heavyFreeWeightEquipment = heavyFreeWeightEquipment
        self.majorMuscleGroups = majorMuscleGroups
        self.minimumDirectExerciseCoverage = minimumDirectExerciseCoverage
    }

    public static let defaultAdvancedNaturalBodybuilding = ExerciseSeedNormalizationConfig()
}
