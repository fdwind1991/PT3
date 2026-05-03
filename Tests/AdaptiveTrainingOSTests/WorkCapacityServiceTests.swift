import XCTest
@testable import AdaptiveTrainingOS

final class WorkCapacityServiceTests: XCTestCase {
    func testGoodWorkCapacityReflectsStableCardioAndLowIntraSessionDrop() {
        let input = WorkCapacityInput(
            userId: AdaptiveTrainingOSTestSupport.userId,
            averageRestTimeEfficiency: 0.85,
            intraSessionPerformanceDrop: 0.04,
            heartRateRecoveryBetweenSets: 24,
            sessionRPEAverage: 7,
            volumeToleranceScore: 78,
            cardioStatus: AdaptiveTrainingOSTestSupport.cardio(status: .good, zone12: 180),
            averageDailySteps: 9_000,
            postSessionRecoveryQuality: 76,
            averageSessionDurationMinutes: 78,
            dataPoints: 10
        )

        let profile = WorkCapacityService().makeProfile(from: input)

        XCTAssertGreaterThan(profile.score, 65)
        XCTAssertEqual(profile.trend, .improving)
        XCTAssertGreaterThan(profile.confidence, 0.75)
    }

    func testPoorRecoveryAndLargePerformanceDropCreateDecliningTrend() {
        let input = WorkCapacityInput(
            userId: AdaptiveTrainingOSTestSupport.userId,
            averageRestTimeEfficiency: 0.4,
            intraSessionPerformanceDrop: 0.18,
            sessionRPEAverage: 9,
            volumeToleranceScore: 42,
            cardioStatus: AdaptiveTrainingOSTestSupport.cardio(status: .belowTarget, zone12: 25),
            averageDailySteps: 3_500,
            postSessionRecoveryQuality: 35,
            averageSessionDurationMinutes: 50,
            dataPoints: 6
        )

        let profile = WorkCapacityService().makeProfile(from: input)

        XCTAssertEqual(profile.trend, .declining)
        XCTAssertLessThan(profile.score, 55)
    }
}

