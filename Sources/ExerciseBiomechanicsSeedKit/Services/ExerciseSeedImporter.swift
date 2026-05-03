import Foundation

public protocol ExerciseSeedStore: Sendable {
    func beginSeedImport(version: SeedVersion) async throws
    func upsertMuscles(_ records: [MuscleSeedRecord], seedVersion: SeedVersion) async throws
    func upsertExercises(_ records: [ExerciseSeedRecord], seedVersion: SeedVersion) async throws
    func upsertBiomechanics(_ records: [ExerciseBiomechanicsSeedRecord], seedVersion: SeedVersion) async throws
    func upsertStimulusProfiles(_ records: [ExerciseStimulusProfileSeedRecord], seedVersion: SeedVersion) async throws
    func upsertSubstitutionGroups(_ records: [ExerciseSubstitutionGroupSeedRecord], seedVersion: SeedVersion) async throws
    func softDeprecateExercise(id: String, replacementExerciseId: String?, seedVersion: SeedVersion) async throws
    func saveSeedVersion(_ version: SeedVersion) async throws
    func commitSeedImport(version: SeedVersion) async throws
    func rollbackSeedImport(version: SeedVersion) async
}

public enum ExerciseSeedImportError: Error, Equatable, Sendable {
    case missingResource(String)
    case invalidSeed([ExerciseSeedValidationIssue])
    case exerciseCountBelowMinimum(actual: Int, expected: Int)
}

public struct ExerciseSeedImportResult: Equatable, Sendable {
    public var bundle: ExerciseBiomechanicsSeedBundle
    public var validationReport: ExerciseSeedValidationReport
    public var qualityReport: ExerciseDataQualityReport

    public init(
        bundle: ExerciseBiomechanicsSeedBundle,
        validationReport: ExerciseSeedValidationReport,
        qualityReport: ExerciseDataQualityReport
    ) {
        self.bundle = bundle
        self.validationReport = validationReport
        self.qualityReport = qualityReport
    }
}

public struct ExerciseSeedImporter: Sendable {
    public let normalizer: ExerciseSeedNormalizer
    public let validator: ExerciseSeedValidator
    public let qualityService: ExerciseDataQualityService

    public init(
        normalizer: ExerciseSeedNormalizer = ExerciseSeedNormalizer(),
        validator: ExerciseSeedValidator = ExerciseSeedValidator(),
        qualityService: ExerciseDataQualityService = ExerciseDataQualityService()
    ) {
        self.normalizer = normalizer
        self.validator = validator
        self.qualityService = qualityService
    }

    public func loadBundledSeed() throws -> ExerciseSeedImportResult {
        let raw = try loadBundledRawSeedFiles()
        return try normalizeAndValidate(raw)
    }

    public func importBundledSeed(into store: ExerciseSeedStore) async throws -> ExerciseSeedImportResult {
        let result = try loadBundledSeed()
        try await importSeed(result.bundle, validationReport: result.validationReport, into: store)
        return result
    }

    public func importSeed(
        _ bundle: ExerciseBiomechanicsSeedBundle,
        validationReport: ExerciseSeedValidationReport? = nil,
        into store: ExerciseSeedStore
    ) async throws {
        let report = validationReport ?? validator.validate(bundle)
        guard report.isValid else {
            throw ExerciseSeedImportError.invalidSeed(report.errors)
        }

        let version = bundle.seedVersion
        do {
            try await store.beginSeedImport(version: version)
            try await store.upsertMuscles(bundle.muscles, seedVersion: version)
            try await store.upsertExercises(bundle.exercises, seedVersion: version)
            try await store.upsertBiomechanics(bundle.biomechanics, seedVersion: version)
            try await store.upsertStimulusProfiles(bundle.stimulusProfiles, seedVersion: version)
            try await store.upsertSubstitutionGroups(bundle.substitutionGroups, seedVersion: version)
            for exercise in bundle.exercises where exercise.isDeprecated {
                try await store.softDeprecateExercise(id: exercise.id, replacementExerciseId: exercise.replacementExerciseId, seedVersion: version)
            }
            try await store.saveSeedVersion(version)
            try await store.commitSeedImport(version: version)
        } catch {
            await store.rollbackSeedImport(version: version)
            throw error
        }
    }
}

private extension ExerciseSeedImporter {
    struct RawSeedFiles {
        var muscles: RawMuscleSeedFile
        var exercises: RawExerciseSeedFile
        var biomechanics: RawBiomechanicsSeedFile
        var stimulusProfiles: RawStimulusProfileSeedFile
        var substitutionGroups: RawSubstitutionGroupSeedFile
    }

    func loadBundledRawSeedFiles(bundle: Bundle = .module) throws -> RawSeedFiles {
        RawSeedFiles(
            muscles: try loadJSON("MuscleSeed", as: RawMuscleSeedFile.self, bundle: bundle),
            exercises: try loadJSON("ExerciseSeed", as: RawExerciseSeedFile.self, bundle: bundle),
            biomechanics: try loadJSON("ExerciseBiomechanicsSeed", as: RawBiomechanicsSeedFile.self, bundle: bundle),
            stimulusProfiles: try loadJSON("ExerciseStimulusProfiles", as: RawStimulusProfileSeedFile.self, bundle: bundle),
            substitutionGroups: try loadJSON("ExerciseSubstitutionGroups", as: RawSubstitutionGroupSeedFile.self, bundle: bundle)
        )
    }

    func normalizeAndValidate(_ raw: RawSeedFiles) throws -> ExerciseSeedImportResult {
        let bundle = normalizer.normalize(
            muscleFile: raw.muscles,
            exerciseFile: raw.exercises,
            biomechanicsFile: raw.biomechanics,
            stimulusFile: raw.stimulusProfiles,
            substitutionGroupFile: raw.substitutionGroups
        )
        if bundle.exercises.count < raw.exercises.minimumExpectedExerciseCount {
            throw ExerciseSeedImportError.exerciseCountBelowMinimum(
                actual: bundle.exercises.count,
                expected: raw.exercises.minimumExpectedExerciseCount
            )
        }
        let validation = validator.validate(bundle)
        guard validation.isValid else {
            throw ExerciseSeedImportError.invalidSeed(validation.errors)
        }
        let quality = qualityService.makeReport(for: bundle)
        return ExerciseSeedImportResult(bundle: bundle, validationReport: validation, qualityReport: quality)
    }

    func loadJSON<T: Decodable>(_ name: String, as type: T.Type, bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw ExerciseSeedImportError.missingResource("\(name).json")
        }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }
}
