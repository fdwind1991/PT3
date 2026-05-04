import XCTest
@testable import PT3AppUI

@MainActor
final class StrongImportSettingsViewModelTests: XCTestCase {
    func testStrongImportPreviewShowsAutomaticExerciseMappings() {
        let viewModel = StrongImportSettingsViewModel()
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Pull B",1h 39m,"Lat Pulldown (Cable)",1,82.0,10.0,0,0.0,8
        2026-04-05 14:17:10,"Pull B",1h 39m,"Lat Pulldown (Cable)",2,82.0,8.0,0,0.0,9
        2026-04-05 14:17:10,"Pull B",1h 39m,"Hammer Curl (Dumbbell)",1,18.0,8.0,0,0.0,
        """

        viewModel.load(csvData: Data(csv.utf8), fileName: "strong_workouts.csv", userId: "user-1")

        XCTAssertEqual(viewModel.phase, .previewReady)
        XCTAssertTrue(viewModel.canApplyImport)
        XCTAssertEqual(viewModel.summaryState?.sessions, "1")
        XCTAssertEqual(viewModel.summaryState?.automaticMappings, "2")
        XCTAssertEqual(viewModel.summaryState?.reviewMappings, "0")
        XCTAssertEqual(viewModel.mappingRows.first?.sourceName, "Lat Pulldown (Cable)")
        XCTAssertEqual(viewModel.mappingRows.first?.targetName, "Lat Pulldown")
        XCTAssertFalse(viewModel.mappingRows.first?.requiresReview ?? true)
    }

    func testStrongImportPreviewShowsReviewRowsForUnmatchedExercises() {
        let viewModel = StrongImportSettingsViewModel()
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Evening Workout",45m,"Custom Grip Thing",1,10.0,12.0,0,0.0,
        """

        viewModel.load(csvData: Data(csv.utf8), fileName: "strong_workouts.csv", userId: "user-1")

        XCTAssertEqual(viewModel.summaryState?.reviewMappings, "1")
        XCTAssertTrue(viewModel.mappingRows.first?.requiresReview == true)
        XCTAssertEqual(viewModel.warningRows.count, 1)
    }

    func testApplyImportedSessionsAddsOnlyNewSessions() {
        let environment = PT3AppEnvironment()
        let viewModel = StrongImportSettingsViewModel()
        let csv = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,RPE
        2026-04-05 14:17:10,"Pull B",1h,"Lat Pulldown (Cable)",1,82.0,10.0,0,0.0,8
        """
        viewModel.load(csvData: Data(csv.utf8), fileName: "strong_workouts.csv", userId: environment.profile.id)
        let preview = viewModel.preview!

        let firstApply = environment.applyImportedWorkoutSessions(preview.sessions)
        let secondApply = environment.applyImportedWorkoutSessions(preview.sessions)

        XCTAssertEqual(firstApply.addedSessionCount, 1)
        XCTAssertEqual(firstApply.addedSetCount, 1)
        XCTAssertEqual(secondApply.addedSessionCount, 0)
        XCTAssertEqual(secondApply.skippedDuplicateSessionCount, 1)
        XCTAssertEqual(environment.sessions.count, 1)
    }

    func testMissingHeadersShowsDutchErrorState() {
        let viewModel = StrongImportSettingsViewModel()
        let csv = """
        Date,Workout Name,Exercise Name
        2026-04-05 14:17:10,"Pull B","Lat Pulldown (Cable)"
        """

        viewModel.load(csvData: Data(csv.utf8), fileName: "broken.csv", userId: "user-1")

        XCTAssertEqual(viewModel.phase, .failed)
        XCTAssertTrue(viewModel.errorMessage?.contains("verplichte kolommen") == true)
        XCTAssertFalse(viewModel.canApplyImport)
    }
}
