import XCTest
@testable import PT3Core

final class StrengthLevelServiceTests: XCTestCase {
    func testStrengthLevelUnknownWhenBodyweightMissing() {
        let entry = StrengthBaselineEntry(
            userId: "user",
            movementPattern: .horizontalPush,
            canonicalLiftName: "Bench Press",
            loadKg: 100,
            reps: 5
        )

        let profile = StrengthLevelService().makeMovementProfile(
            from: entry,
            bodyMassKg: nil,
            trainingNormSex: .male
        )

        XCTAssertEqual(profile.strengthLevel, .unknown)
        XCTAssertNil(profile.bodyMassRelativeStrength)
    }

    func testE1RMBodyweightRatioIsCalculated() {
        let entry = StrengthBaselineEntry(
            userId: "user",
            movementPattern: .horizontalPush,
            canonicalLiftName: "Bench Press",
            loadKg: 100,
            reps: 5,
            source: .manual
        )

        let profile = StrengthLevelService().makeMovementProfile(
            from: entry,
            bodyMassKg: 80,
            trainingNormSex: .male
        )

        XCTAssertEqual(profile.bestEstimatedOneRepMaxKg ?? 0, 116.666, accuracy: 0.01)
        XCTAssertEqual(profile.bodyMassRelativeStrength ?? 0, 1.458, accuracy: 0.01)
    }

    func testNormContextChangesNormalizedScoreNotRawE1RM() {
        let entry = StrengthBaselineEntry(
            userId: "user",
            movementPattern: .horizontalPush,
            canonicalLiftName: "Bench Press",
            loadKg: 80,
            reps: 8
        )
        let service = StrengthLevelService()

        let male = service.makeMovementProfile(from: entry, bodyMassKg: 70, trainingNormSex: .male)
        let female = service.makeMovementProfile(from: entry, bodyMassKg: 70, trainingNormSex: .female)

        XCTAssertEqual(male.bestEstimatedOneRepMaxKg, female.bestEstimatedOneRepMaxKg)
        XCTAssertNotEqual(male.sexBodyweightNormalizedScore, female.sexBodyweightNormalizedScore)
    }

    func testHeuristicProviderHasLowModerateConfidenceAndNoPercentileClaim() {
        let result = HeuristicStrengthStandardsProvider().classify(
            e1RMKg: 120,
            bodyMassKg: 80,
            movementPattern: .horizontalPush,
            trainingNormSex: .male,
            ageBand: .twentyFiveToThirtyFour
        )

        XCTAssertLessThan(result.confidence, 0.7)
        XCTAssertTrue(result.explanation.localizedCaseInsensitiveContains("geen exact"))
    }

    func testWorkoutHistoryGetsHigherConfidenceThanManualEstimate() {
        let manual = StrengthBaselineEntry(userId: "user", movementPattern: .squat, canonicalLiftName: "Squat", loadKg: 120, reps: 5, source: .manual)
        let history = StrengthBaselineEntry(userId: "user", movementPattern: .squat, canonicalLiftName: "Squat", loadKg: 120, reps: 5, source: .workoutHistory)
        let service = StrengthLevelService()

        let manualProfile = service.makeMovementProfile(from: manual, bodyMassKg: 82, trainingNormSex: .unspecified)
        let historyProfile = service.makeMovementProfile(from: history, bodyMassKg: 82, trainingNormSex: .unspecified)

        XCTAssertGreaterThan(historyProfile.confidence, manualProfile.confidence)
    }
}
