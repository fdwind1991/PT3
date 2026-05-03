import XCTest
@testable import AdaptiveTrainingOS

final class CardioConditioningServiceTests: XCTestCase {
    func testClassifiesUnknownWithInsufficientData() {
        let input = CardioConditioningInput(userId: AdaptiveTrainingOSTestSupport.userId, dataDays: 0)

        let snapshot = CardioConditioningService().makeSnapshot(from: input)

        XCTAssertEqual(snapshot.conditioningStatus, .unknown)
        XCTAssertLessThan(snapshot.confidence, 0.3)
    }

    func testDetectsBelowTargetWithLowZone12AndHighRHRTrend() {
        let input = CardioConditioningInput(
            userId: AdaptiveTrainingOSTestSupport.userId,
            restingHeartRateDelta28d: 6,
            weeklyZoneMinutes: [1: 15, 2: 20],
            weeklySteps: 24_000,
            dataDays: 21
        )

        let snapshot = CardioConditioningService().makeSnapshot(from: input)

        XCTAssertEqual(snapshot.conditioningStatus, .belowTarget)
        XCTAssertEqual(snapshot.restingHeartRateTrend, .declining)
    }

    func testDetectsGoodWithStableRHRAndSufficientCardioLoad() {
        let input = CardioConditioningInput(
            userId: AdaptiveTrainingOSTestSupport.userId,
            restingHeartRateDelta28d: 0,
            heartRateRecovery: 24,
            weeklyZoneMinutes: [1: 55, 2: 125],
            weeklySteps: 70_000,
            cardioLoad7d: 38,
            cardioLoad28d: 130,
            dataDays: 28
        )

        let snapshot = CardioConditioningService().makeSnapshot(from: input)

        XCTAssertTrue([.good, .excellent].contains(snapshot.conditioningStatus))
        XCTAssertGreaterThan(snapshot.aerobicBaseScore, 65)
    }

    func testVO2MaxIsSupportiveOnly() {
        let input = CardioConditioningInput(
            userId: AdaptiveTrainingOSTestSupport.userId,
            vo2Max: 55,
            vo2MaxTrend: .improving,
            vo2MaxSamples: 5,
            restingHeartRateDelta28d: 6,
            weeklyZoneMinutes: [1: 10, 2: 15],
            weeklySteps: 18_000,
            dataDays: 28
        )

        let snapshot = CardioConditioningService().makeSnapshot(from: input)

        XCTAssertTrue([.poor, .belowTarget].contains(snapshot.conditioningStatus))
        XCTAssertLessThan(snapshot.aerobicBaseScore, 50)
    }

    func testHRVNeverAloneDecidesCardioReadiness() {
        let input = CardioConditioningInput(
            userId: AdaptiveTrainingOSTestSupport.userId,
            restingHeartRateDelta28d: 0,
            hrvTrend: .declining,
            weeklyZoneMinutes: [1: 60, 2: 120],
            weeklySteps: 65_000,
            dataDays: 28
        )

        let snapshot = CardioConditioningService().makeSnapshot(from: input)

        XCTAssertNotEqual(snapshot.conditioningStatus, .poor)
        XCTAssertNotEqual(snapshot.conditioningStatus, .belowTarget)
    }
}
