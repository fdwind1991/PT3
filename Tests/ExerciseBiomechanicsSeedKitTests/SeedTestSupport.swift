import XCTest
import PT3Core
@testable import ExerciseBiomechanicsSeedKit

enum SeedTestSupport {
    static func loadBundle(file: StaticString = #filePath, line: UInt = #line) throws -> ExerciseBiomechanicsSeedBundle {
        do {
            return try ExerciseSeedImporter().loadBundledSeed().bundle
        } catch {
            XCTFail("Bundled seed should load: \(error)", file: file, line: line)
            throw error
        }
    }

    static func exercise(_ nameOrAlias: String, in bundle: ExerciseBiomechanicsSeedBundle, file: StaticString = #filePath, line: UInt = #line) throws -> ExerciseSeedRecord {
        if let exact = bundle.exercises.first(where: { $0.canonicalName == nameOrAlias }) {
            return exact
        }
        if let alias = bundle.exercises.first(where: { $0.aliases.contains(nameOrAlias) }) {
            return alias
        }
        XCTFail("Missing exercise \(nameOrAlias)", file: file, line: line)
        throw NSError(domain: "SeedTestSupport", code: 1)
    }

    static func biomechanics(for exercise: ExerciseSeedRecord, in bundle: ExerciseBiomechanicsSeedBundle, file: StaticString = #filePath, line: UInt = #line) throws -> ExerciseBiomechanicsSeedRecord {
        guard let record = bundle.biomechanicsByExerciseID[exercise.id] else {
            XCTFail("Missing biomechanics for \(exercise.canonicalName)", file: file, line: line)
            throw NSError(domain: "SeedTestSupport", code: 2)
        }
        return record
    }

    static func profiles(for exercise: ExerciseSeedRecord, in bundle: ExerciseBiomechanicsSeedBundle) -> [ExerciseStimulusProfileSeedRecord] {
        bundle.stimulusProfilesByExerciseID[exercise.id] ?? []
    }

    static func profile(_ muscleId: String, for exercise: ExerciseSeedRecord, in bundle: ExerciseBiomechanicsSeedBundle, file: StaticString = #filePath, line: UInt = #line) throws -> ExerciseStimulusProfileSeedRecord {
        guard let profile = profiles(for: exercise, in: bundle).first(where: { $0.muscleId == muscleId }) else {
            XCTFail("Missing \(muscleId) profile for \(exercise.canonicalName)", file: file, line: line)
            throw NSError(domain: "SeedTestSupport", code: 3)
        }
        return profile
    }
}
