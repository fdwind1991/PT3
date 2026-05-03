#if canImport(SwiftData)
import Foundation
import SwiftData
import PT3Core

@Model
public final class UserProfileModel {
    @Attribute(.unique) public var id: String
    public var name: String
    public var birthYear: Int?
    public var sex: String?
    public var bodyweightKg: Double
    public var heightCm: Double?
    public var trainingExperience: String
    public var goal: String
    public var preferredSplit: String
    public var availableEquipment: [String]
    public var injuryConstraints: [String]
    public var createdAt: Date
    public var updatedAt: Date

    public init(profile: UserProfile) {
        id = profile.id
        name = profile.name
        birthYear = profile.birthYear
        sex = profile.sex
        bodyweightKg = profile.bodyweightKg
        heightCm = profile.heightCm
        trainingExperience = profile.trainingExperience.rawValue
        goal = profile.goal.rawValue
        preferredSplit = profile.preferredSplit.rawValue
        availableEquipment = profile.availableEquipment.map(\.rawValue)
        injuryConstraints = profile.injuryConstraints
        createdAt = profile.createdAt
        updatedAt = profile.updatedAt
    }
}

@Model
public final class ExerciseModel {
    @Attribute(.unique) public var id: String
    public var canonicalName: String
    public var displayNameNL: String
    public var aliases: [String]
    public var equipment: [String]
    public var category: String
    public var movementPattern: String
    public var primaryMuscles: [String]
    public var secondaryMuscles: [String]
    public var stabilizers: [String]
    public var resistanceProfile: String
    public var hardestPosition: String
    public var muscleLengthBias: String
    public var strengthCurve: String
    public var fatigueCost: Int
    public var stimulusPotential: Int
    public var substitutionGroupId: String
    public var createdAt: Date
    public var updatedAt: Date

    public init(exercise: Exercise) {
        id = exercise.id
        canonicalName = exercise.canonicalName
        displayNameNL = exercise.displayNameNL
        aliases = exercise.aliases
        equipment = exercise.equipment.map(\.rawValue)
        category = exercise.category.rawValue
        movementPattern = exercise.movementPattern.rawValue
        primaryMuscles = exercise.primaryMuscles
        secondaryMuscles = exercise.secondaryMuscles
        stabilizers = exercise.stabilizers
        resistanceProfile = exercise.resistanceProfile.rawValue
        hardestPosition = exercise.hardestPosition.rawValue
        muscleLengthBias = exercise.muscleLengthBias.rawValue
        strengthCurve = exercise.strengthCurve.rawValue
        fatigueCost = exercise.fatigueCost
        stimulusPotential = exercise.stimulusPotential
        substitutionGroupId = exercise.substitutionGroupId
        createdAt = exercise.createdAt
        updatedAt = exercise.updatedAt
    }
}

@Model
public final class WorkoutSessionModel {
    @Attribute(.unique) public var id: String
    public var userId: String
    public var planId: String?
    public var dayType: String
    public var startedAt: Date
    public var endedAt: Date?
    public var readinessScore: Double?
    public var recoveryScore: Double?
    public var notes: String
    public var source: String
    public var updatedAt: Date
    public var deletedAt: Date?
    @Relationship(deleteRule: .cascade) public var exercises: [WorkoutExerciseModel]

    public init(session: WorkoutSession) {
        id = session.id
        userId = session.userId
        planId = session.planId
        dayType = session.dayType.rawValue
        startedAt = session.startedAt
        endedAt = session.endedAt
        readinessScore = session.readinessScore
        recoveryScore = session.recoveryScore
        notes = session.notes
        source = session.source.rawValue
        updatedAt = session.syncMetadata.updatedAt
        deletedAt = session.syncMetadata.deletedAt
        exercises = session.exercises.map(WorkoutExerciseModel.init(workoutExercise:))
    }
}

@Model
public final class WorkoutExerciseModel {
    @Attribute(.unique) public var id: String
    public var sessionId: String
    public var exerciseId: String
    public var order: Int
    public var targetSets: Int
    public var targetRepRangeMin: Int
    public var targetRepRangeMax: Int
    public var targetRIR: Double
    public var notes: String
    @Relationship(deleteRule: .cascade) public var sets: [WorkoutSetModel]

    public init(workoutExercise: WorkoutExercise) {
        id = workoutExercise.id
        sessionId = workoutExercise.sessionId
        exerciseId = workoutExercise.exerciseId
        order = workoutExercise.order
        targetSets = workoutExercise.targetSets
        targetRepRangeMin = workoutExercise.targetRepRangeMin
        targetRepRangeMax = workoutExercise.targetRepRangeMax
        targetRIR = workoutExercise.targetRIR
        notes = workoutExercise.notes
        sets = workoutExercise.actualSets.map(WorkoutSetModel.init(set:))
    }
}

@Model
public final class WorkoutSetModel {
    @Attribute(.unique) public var id: String
    public var workoutExerciseId: String
    public var setNumber: Int
    public var setType: String
    public var loadKg: Double
    public var reps: Int
    public var targetReps: Int?
    public var rir: Double?
    public var rpe: Double?
    public var tempo: String
    public var restSeconds: Int
    public var completedAt: Date?
    public var isPR: Bool
    public var estimatedOneRepMax: Double
    public var volumeLoad: Double
    public var effectiveRepsEstimate: Double
    public var painScore: Double?
    public var techniqueScore: Double?
    public var romQualityScore: Double?
    public var updatedAt: Date

    public init(set: WorkoutSet) {
        id = set.id
        workoutExerciseId = set.workoutExerciseId
        setNumber = set.setNumber
        setType = set.setType.rawValue
        loadKg = set.loadKg
        reps = set.reps
        targetReps = set.targetReps
        rir = set.rir
        rpe = set.rpe
        tempo = set.tempo.label
        restSeconds = set.restSeconds
        completedAt = set.completedAt
        isPR = set.isPR
        estimatedOneRepMax = set.estimatedOneRepMax
        volumeLoad = set.volumeLoad
        effectiveRepsEstimate = set.effectiveRepsEstimate
        painScore = set.painScore
        techniqueScore = set.techniqueScore
        romQualityScore = set.romQualityScore
        updatedAt = set.syncMetadata.updatedAt
    }
}

public enum PT3ModelContainerFactory {
    @MainActor
    public static func makeModelContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([
            UserProfileModel.self,
            ExerciseModel.self,
            WorkoutSessionModel.self,
            WorkoutExerciseModel.self,
            WorkoutSetModel.self
        ])
        return try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)]
        )
    }
}
#endif
