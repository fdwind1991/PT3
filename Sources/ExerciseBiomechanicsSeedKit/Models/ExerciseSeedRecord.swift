import Foundation
import PT3Core

public struct ExerciseSeedRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var canonicalName: String
    public var displayNameNL: String
    public var aliases: [String]
    public var aliasSearchIndex: [String]
    public var slug: String
    public var category: ExerciseCategory
    public var equipment: [SeedEquipment]
    public var unilateral: Bool
    public var bilateral: Bool
    public var loadingClassification: [SeedEquipment]
    public var movementPattern: SeedMovementPattern
    public var primaryJointActions: [SeedJointAction]
    public var secondaryJointActions: [SeedJointAction]
    public var planeOfMotion: PlaneOfMotion
    public var chainType: ChainType
    public var exerciseClass: ExerciseClass
    public var exerciseFamily: ExerciseFamily
    public var primaryMuscles: [String]
    public var secondaryMuscles: [String]
    public var stabilizers: [String]
    public var substitutionGroupId: String
    public var commonFormFailures: [String]
    public var contraindicationNotes: [String]
    public var painSubstitutionHints: [String]
    public var closeAlternatives: [String]
    public var profileComplementAlternatives: [String]
    public var lowerFatigueAlternatives: [String]
    public var lowerJointStressAlternatives: [String]
    public var lengthenedBiasAlternatives: [String]
    public var shortenedBiasAlternatives: [String]
    public var machineStableAlternatives: [String]
    public var confidence: Double
    public var evidenceGrade: ExerciseSeedEvidenceGrade
    public var evidenceTags: [EvidenceTag]
    public var uncertaintyNotes: String
    public var lastReviewedYear: Int
    public var needsHumanReview: Bool
    public var isDeprecated: Bool
    public var replacementExerciseId: String?

    public init(
        id: String,
        canonicalName: String,
        displayNameNL: String,
        aliases: [String],
        aliasSearchIndex: [String],
        slug: String,
        category: ExerciseCategory,
        equipment: [SeedEquipment],
        unilateral: Bool,
        bilateral: Bool,
        loadingClassification: [SeedEquipment],
        movementPattern: SeedMovementPattern,
        primaryJointActions: [SeedJointAction],
        secondaryJointActions: [SeedJointAction],
        planeOfMotion: PlaneOfMotion,
        chainType: ChainType,
        exerciseClass: ExerciseClass,
        exerciseFamily: ExerciseFamily,
        primaryMuscles: [String],
        secondaryMuscles: [String],
        stabilizers: [String],
        substitutionGroupId: String,
        commonFormFailures: [String],
        contraindicationNotes: [String],
        painSubstitutionHints: [String],
        closeAlternatives: [String],
        profileComplementAlternatives: [String],
        lowerFatigueAlternatives: [String],
        lowerJointStressAlternatives: [String],
        lengthenedBiasAlternatives: [String],
        shortenedBiasAlternatives: [String],
        machineStableAlternatives: [String],
        confidence: Double,
        evidenceGrade: ExerciseSeedEvidenceGrade,
        evidenceTags: [EvidenceTag],
        uncertaintyNotes: String,
        lastReviewedYear: Int,
        needsHumanReview: Bool,
        isDeprecated: Bool = false,
        replacementExerciseId: String? = nil
    ) {
        self.id = id
        self.canonicalName = canonicalName
        self.displayNameNL = displayNameNL
        self.aliases = aliases
        self.aliasSearchIndex = aliasSearchIndex
        self.slug = slug
        self.category = category
        self.equipment = equipment
        self.unilateral = unilateral
        self.bilateral = bilateral
        self.loadingClassification = loadingClassification
        self.movementPattern = movementPattern
        self.primaryJointActions = primaryJointActions
        self.secondaryJointActions = secondaryJointActions
        self.planeOfMotion = planeOfMotion
        self.chainType = chainType
        self.exerciseClass = exerciseClass
        self.exerciseFamily = exerciseFamily
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.stabilizers = stabilizers
        self.substitutionGroupId = substitutionGroupId
        self.commonFormFailures = commonFormFailures
        self.contraindicationNotes = contraindicationNotes
        self.painSubstitutionHints = painSubstitutionHints
        self.closeAlternatives = closeAlternatives
        self.profileComplementAlternatives = profileComplementAlternatives
        self.lowerFatigueAlternatives = lowerFatigueAlternatives
        self.lowerJointStressAlternatives = lowerJointStressAlternatives
        self.lengthenedBiasAlternatives = lengthenedBiasAlternatives
        self.shortenedBiasAlternatives = shortenedBiasAlternatives
        self.machineStableAlternatives = machineStableAlternatives
        self.confidence = confidence.seedClamped01()
        self.evidenceGrade = evidenceGrade
        self.evidenceTags = evidenceTags
        self.uncertaintyNotes = uncertaintyNotes
        self.lastReviewedYear = lastReviewedYear
        self.needsHumanReview = needsHumanReview
        self.isDeprecated = isDeprecated
        self.replacementExerciseId = replacementExerciseId
    }
}

public struct RawExerciseSeedFile: Codable, Equatable, Sendable {
    public var seedVersion: SeedVersion
    public var includeCoreExerciseSeed: Bool
    public var minimumExpectedExerciseCount: Int
    public var displayNameOverrides: [String: String]
    public var aliases: [String: [String]]
    public var deprecatedExerciseIds: [String: String]

    public init(
        seedVersion: SeedVersion,
        includeCoreExerciseSeed: Bool,
        minimumExpectedExerciseCount: Int,
        displayNameOverrides: [String: String],
        aliases: [String: [String]],
        deprecatedExerciseIds: [String: String]
    ) {
        self.seedVersion = seedVersion
        self.includeCoreExerciseSeed = includeCoreExerciseSeed
        self.minimumExpectedExerciseCount = minimumExpectedExerciseCount
        self.displayNameOverrides = displayNameOverrides
        self.aliases = aliases
        self.deprecatedExerciseIds = deprecatedExerciseIds
    }
}

public struct SeedVersion: Codable, Equatable, Sendable {
    public var version: String
    public var createdAt: Date
    public var schemaVersion: String
    public var exerciseCount: Int
    public var muscleCount: Int
    public var checksum: String
    public var notes: String

    public init(
        version: String,
        createdAt: Date,
        schemaVersion: String,
        exerciseCount: Int,
        muscleCount: Int,
        checksum: String,
        notes: String
    ) {
        self.version = version
        self.createdAt = createdAt
        self.schemaVersion = schemaVersion
        self.exerciseCount = exerciseCount
        self.muscleCount = muscleCount
        self.checksum = checksum
        self.notes = notes
    }
}
