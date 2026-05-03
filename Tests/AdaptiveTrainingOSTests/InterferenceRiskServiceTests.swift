import XCTest
import HypertrophyScienceKit
@testable import AdaptiveTrainingOS

final class InterferenceRiskServiceTests: XCTestCase {
    func testRunningCloseToLegDayIsHighRisk() {
        let risk = InterferenceRiskService().assess(
            cardioType: .easyRun,
            intensityZone: 3,
            durationMinutes: 45,
            proximityToLegTrainingHours: 6,
            lowerBodySoreness: 5,
            energyPhase: .maintenance,
            readiness: .normal,
            cardioLoad7d: 30,
            cardioLoad28d: 100
        )

        XCTAssertGreaterThanOrEqual(risk.interferenceRiskScore, 70)
        XCTAssertTrue([.avoidToday, .reduceIntensity, .separateFromLegs].contains(risk.recommendation))
    }

    func testWalkingIsLowRisk() {
        let risk = InterferenceRiskService().assess(
            cardioType: .walk,
            intensityZone: 1,
            durationMinutes: 30,
            proximityToLegTrainingHours: 48,
            lowerBodySoreness: 1,
            energyPhase: .maintenance,
            readiness: .normal,
            cardioLoad7d: 20,
            cardioLoad28d: 90
        )

        XCTAssertLessThan(risk.interferenceRiskScore, 25)
        XCTAssertEqual(risk.recommendation, .safe)
    }

    func testCyclingIsModerateRiskWithQuadSoreness() {
        let risk = InterferenceRiskService().assess(
            cardioType: .cycling,
            intensityZone: 2,
            durationMinutes: 40,
            proximityToLegTrainingHours: 36,
            lowerBodySoreness: 7,
            energyPhase: .maintenance,
            readiness: .normal,
            cardioLoad7d: 30,
            cardioLoad28d: 100
        )

        XCTAssertGreaterThan(risk.interferenceRiskScore, 35)
        XCTAssertLessThan(risk.interferenceRiskScore, 70)
    }

    func testIntervalsAfterHeavyLegsAreDiscouraged() {
        let risk = InterferenceRiskService().assess(
            cardioType: .intervals,
            intensityZone: 5,
            durationMinutes: 20,
            proximityToLegTrainingHours: 4,
            lowerBodySoreness: 6,
            energyPhase: .maintenance,
            readiness: .caution,
            cardioLoad7d: 45,
            cardioLoad28d: 100,
            afterHeavyLegs: true
        )

        XCTAssertEqual(risk.recommendation, .avoidToday)
        XCTAssertGreaterThan(risk.lowerBodyMuscleDamageRisk, 80)
    }

    func testCardioAddonAfterUpperHypertrophyCanBeAcceptable() {
        let risk = InterferenceRiskService().assess(
            cardioType: .walk,
            intensityZone: 1,
            durationMinutes: 20,
            proximityToLegTrainingHours: nil,
            lowerBodySoreness: 1,
            energyPhase: .surplus,
            readiness: .normal,
            cardioLoad7d: 20,
            cardioLoad28d: 90
        )

        XCTAssertTrue([.safe, .acceptable].contains(risk.recommendation))
        XCTAssertLessThan(risk.interferenceRiskScore, 30)
    }
}

