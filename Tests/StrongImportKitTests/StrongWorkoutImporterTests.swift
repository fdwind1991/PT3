import XCTest
@testable import StrongImportKit
import PT3Core

final class StrongWorkoutImporterTests: XCTestCase {
    func testStrongCSVRowsBecomeReviewableImportedWorkoutSessions() throws {
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Pull B",1h 39m,"Lat Pulldown (Cable)",1,82.0,10.0,0,0.0,8
        2026-04-05 14:17:10,"Pull B",1h 39m,"Lat Pulldown (Cable)",2,82.0,8.0,0,0.0,9
        2026-04-05 14:17:10,"Pull B",1h 39m,"Hammer Curl (Dumbbell)",1,18.0,8.0,0,0.0,
        """
        let importer = StrongWorkoutImporter(configuration: StrongImportConfiguration(timeZone: TimeZone(secondsFromGMT: 0)!))

        let preview = try importer.makeMigrationPreview(csvText: csv, userId: "user-1")

        XCTAssertEqual(preview.summary.importedSessionCount, 1)
        XCTAssertEqual(preview.summary.importedExerciseCount, 2)
        XCTAssertEqual(preview.summary.importedSetCount, 3)
        XCTAssertTrue(preview.summary.unmatchedExerciseNames.isEmpty)
        XCTAssertEqual(preview.exerciseMappings.count, 2)
        XCTAssertEqual(preview.exerciseMappings.first?.sourceExerciseName, "Lat Pulldown (Cable)")
        XCTAssertEqual(preview.exerciseMappings.first?.mappedCanonicalName, "Lat Pulldown")
        XCTAssertEqual(preview.exerciseMappings.first?.setCount, 2)
        XCTAssertFalse(preview.exerciseMappings.first?.requiresReview ?? true)

        let session = try XCTUnwrap(preview.sessions.first)
        XCTAssertEqual(session.userId, "user-1")
        XCTAssertEqual(session.source, .imported)
        XCTAssertEqual(session.dayType, .pullB)
        XCTAssertEqual(session.endedAt?.timeIntervalSince(session.startedAt), 5_940)

        let pulldown = try XCTUnwrap(session.exercises.first)
        XCTAssertEqual(pulldown.exerciseId, ExerciseSeedData.exerciseID(for: "Lat Pulldown"))
        XCTAssertEqual(pulldown.targetSets, 2)
        XCTAssertEqual(pulldown.targetRepRangeMin, 8)
        XCTAssertEqual(pulldown.targetRepRangeMax, 10)
        XCTAssertEqual(pulldown.actualSets.map(\.reps), [10, 8])
        XCTAssertEqual(pulldown.actualSets.first?.rpe, 8)
    }

    func testUnmatchedExercisesArePreservedAsReviewRequiredCustomIds() throws {
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Evening Workout",45m,"Custom Grip Thing",1,10.0,12.0,0,0.0,
        """
        let importer = StrongWorkoutImporter(configuration: StrongImportConfiguration(timeZone: TimeZone(secondsFromGMT: 0)!))

        let preview = try importer.makeMigrationPreview(csvText: csv, userId: "user-1")

        XCTAssertEqual(preview.summary.unmatchedExerciseNames, ["Custom Grip Thing"])
        XCTAssertEqual(preview.exerciseMappings.first?.sourceExerciseName, "Custom Grip Thing")
        XCTAssertNil(preview.exerciseMappings.first?.mappedCanonicalName)
        XCTAssertTrue(preview.exerciseMappings.first?.requiresReview == true)
        XCTAssertEqual(preview.warnings.count, 1)
        XCTAssertEqual(preview.sessions.first?.exercises.first?.exerciseId, "strong-exercise-custom-grip-thing")
        XCTAssertTrue(preview.sessions.first?.exercises.first?.notes.contains("should be reviewed") == true)
    }

    func testAmbiguousBiomechanicsNamesRequireReviewInsteadOfWrongAutomaticMapping() throws {
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Lower",45m,"Cable Pull Through",1,35.0,12.0,0,0.0,
        2026-04-05 14:17:10,"Lower",45m,"Side Bend (Dumbbell)",1,22.0,12.0,0,0.0,
        """
        let importer = StrongWorkoutImporter(configuration: StrongImportConfiguration(timeZone: TimeZone(secondsFromGMT: 0)!))

        let preview = try importer.makeMigrationPreview(csvText: csv, userId: "user-1")

        XCTAssertEqual(preview.summary.unmatchedExerciseNames, ["Cable Pull Through", "Side Bend (Dumbbell)"])
        XCTAssertEqual(preview.exerciseMappings.map(\.sourceExerciseName), ["Cable Pull Through", "Side Bend (Dumbbell)"])
        XCTAssertTrue(preview.exerciseMappings.allSatisfy(\.requiresReview))
        XCTAssertTrue(preview.exerciseMappings.allSatisfy { $0.mappedCanonicalName == nil })
    }

    func testRepeatedStrongExerciseMappingsAreConsolidatedAcrossSessions() throws {
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Pull B",30m,"Seated Row (Cable)",1,70.0,10.0,0,0.0,
        2026-04-08 14:17:10,"Pull A",30m,"Seated Row (Cable)",1,72.0,9.0,0,0.0,
        """
        let importer = StrongWorkoutImporter(configuration: StrongImportConfiguration(timeZone: TimeZone(secondsFromGMT: 0)!))

        let preview = try importer.makeMigrationPreview(csvText: csv, userId: "user-1")

        XCTAssertEqual(preview.exerciseMappings.count, 1)
        XCTAssertEqual(preview.exerciseMappings.first?.mappedCanonicalName, "Seated Cable Row")
        XCTAssertEqual(preview.exerciseMappings.first?.sessionCount, 2)
        XCTAssertEqual(preview.exerciseMappings.first?.setCount, 2)
    }

    func testTimeOnlyStrongRowsAreSkippedBecauseWorkoutSetsRequireReps() throws {
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Cardio",20m,"Running (Treadmill)",1,0.0,0.0,3000,1200.0,
        """
        let importer = StrongWorkoutImporter(configuration: StrongImportConfiguration(timeZone: TimeZone(secondsFromGMT: 0)!))

        let preview = try importer.makeMigrationPreview(csvText: csv, userId: "user-1")

        XCTAssertTrue(preview.sessions.isEmpty)
        XCTAssertEqual(preview.summary.skippedRowCount, 1)
        XCTAssertEqual(preview.warnings.first?.kind, .timeOrDistanceOnlySet)
    }

    func testMissingRequiredHeadersFailFast() {
        let csv = """
        Date,Workout Name,Exercise Name
        2026-04-05 14:17:10,"Pull B","Lat Pulldown (Cable)"
        """
        let importer = StrongWorkoutImporter(configuration: StrongImportConfiguration(timeZone: TimeZone(secondsFromGMT: 0)!))

        XCTAssertThrowsError(try importer.makeMigrationPreview(csvText: csv, userId: "user-1")) { error in
            XCTAssertEqual(
                error as? StrongImportError,
                .missingRequiredColumns(["Duration", "Set Order", "Weight", "Reps"])
            )
        }
    }

    func testQuotedCSVFieldsAndEscapedQuotesAreParsed() {
        let table = StrongCSVParser().parse("Name,Notes\n\"Pull, Heavy\",\"Use \"\"strict\"\" reps\"\n")

        XCTAssertEqual(table, [
            ["Name", "Notes"],
            ["Pull, Heavy", "Use \"strict\" reps"]
        ])
    }

    func testDurationParsingSupportsHoursMinutesAndSeconds() {
        XCTAssertEqual(StrongWorkoutImporter.parseDurationSeconds("1h 39m"), 5_940)
        XCTAssertEqual(StrongWorkoutImporter.parseDurationSeconds("45m 30s"), 2_730)
        XCTAssertEqual(StrongWorkoutImporter.parseDurationSeconds("90s"), 90)
    }
}
