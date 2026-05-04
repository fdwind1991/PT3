import Foundation
import PT3Core

public enum StrongWeightUnit: String, Codable, Equatable, Sendable {
    case kilograms
    case pounds

    func loadKg(from value: Double) -> Double {
        switch self {
        case .kilograms:
            return value
        case .pounds:
            return value * 0.45359237
        }
    }
}

public struct StrongImportConfiguration: Equatable, Sendable {
    public var timeZoneIdentifier: String
    public var weightUnit: StrongWeightUnit
    public var defaultDayType: WorkoutDayType
    public var defaultRestSeconds: Int
    public var defaultSetType: SetType
    public var modelCompatibilityTargetRIR: Double
    public var sourceExerciseIDPrefix: String

    public init(
        timeZone: TimeZone = .current,
        weightUnit: StrongWeightUnit = .kilograms,
        defaultDayType: WorkoutDayType = .custom,
        defaultRestSeconds: Int = 0,
        defaultSetType: SetType = .working,
        modelCompatibilityTargetRIR: Double = 0,
        sourceExerciseIDPrefix: String = "strong"
    ) {
        self.timeZoneIdentifier = timeZone.identifier
        self.weightUnit = weightUnit
        self.defaultDayType = defaultDayType
        self.defaultRestSeconds = max(0, defaultRestSeconds)
        self.defaultSetType = defaultSetType
        self.modelCompatibilityTargetRIR = min(max(modelCompatibilityTargetRIR, 0), 10)
        self.sourceExerciseIDPrefix = sourceExerciseIDPrefix
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }
}

public enum StrongImportWarningKind: Equatable, Sendable {
    case emptyRow
    case invalidDate(String)
    case invalidDuration(String)
    case invalidNumber(column: String, value: String)
    case missingValue(column: String)
    case fractionalRepsRounded(value: Double, rounded: Int)
    case timeOrDistanceOnlySet
    case unmatchedExerciseName(String)
}

public struct StrongImportWarning: Equatable, Sendable {
    public var rowNumber: Int?
    public var kind: StrongImportWarningKind
    public var message: String

    public init(rowNumber: Int? = nil, kind: StrongImportWarningKind, message: String) {
        self.rowNumber = rowNumber
        self.kind = kind
        self.message = message
    }
}

public struct StrongImportSummary: Equatable, Sendable {
    public var sourceRowCount: Int
    public var importedSessionCount: Int
    public var importedExerciseCount: Int
    public var importedSetCount: Int
    public var skippedRowCount: Int
    public var unmatchedExerciseNames: [String]

    public init(
        sourceRowCount: Int,
        importedSessionCount: Int,
        importedExerciseCount: Int,
        importedSetCount: Int,
        skippedRowCount: Int,
        unmatchedExerciseNames: [String]
    ) {
        self.sourceRowCount = sourceRowCount
        self.importedSessionCount = importedSessionCount
        self.importedExerciseCount = importedExerciseCount
        self.importedSetCount = importedSetCount
        self.skippedRowCount = skippedRowCount
        self.unmatchedExerciseNames = unmatchedExerciseNames
    }
}

public struct StrongImportPreview: Equatable, Sendable {
    public var sessions: [WorkoutSession]
    public var exerciseMappings: [StrongExerciseMappingPreview]
    public var warnings: [StrongImportWarning]
    public var summary: StrongImportSummary

    public init(
        sessions: [WorkoutSession],
        exerciseMappings: [StrongExerciseMappingPreview] = [],
        warnings: [StrongImportWarning],
        summary: StrongImportSummary
    ) {
        self.sessions = sessions
        self.exerciseMappings = exerciseMappings
        self.warnings = warnings
        self.summary = summary
    }
}

public struct StrongExerciseMappingPreview: Identifiable, Equatable, Sendable {
    public var id: String
    public var sourceExerciseName: String
    public var mappedExerciseId: EntityID
    public var mappedCanonicalName: String?
    public var requiresReview: Bool
    public var sessionCount: Int
    public var setCount: Int

    public init(
        id: String,
        sourceExerciseName: String,
        mappedExerciseId: EntityID,
        mappedCanonicalName: String?,
        requiresReview: Bool,
        sessionCount: Int,
        setCount: Int
    ) {
        self.id = id
        self.sourceExerciseName = sourceExerciseName
        self.mappedExerciseId = mappedExerciseId
        self.mappedCanonicalName = mappedCanonicalName
        self.requiresReview = requiresReview
        self.sessionCount = sessionCount
        self.setCount = setCount
    }
}

public enum StrongImportError: Error, Equatable {
    case unreadableUTF8
    case emptyCSV
    case missingRequiredColumns([String])
}

struct StrongWorkoutCSVRow: Equatable {
    var sourceRowNumber: Int
    var startedAt: Date
    var workoutName: String
    var durationSeconds: Int
    var exerciseName: String
    var setOrder: Int
    var loadKg: Double
    var reps: Int
    var distance: Double?
    var seconds: Double?
    var rpe: Double?
}
