import XCTest
import HypertrophyScienceKit
@testable import AdaptiveTrainingOS

final class CardioPrescriptionServiceTests: XCTestCase {
    func testPrescribesRecoveryWalkForLowReadiness() {
        let prescription = CardioPrescriptionService().prescribe(
            userId: AdaptiveTrainingOSTestSupport.userId,
            status: AdaptiveTrainingOSTestSupport.cardio(status: .adequate),
            readiness: .low,
            heartRateZones: nil,
            lowerBodyRecoveryDebt: 40,
            lowerBodySoreness: 4,
            energyPhase: .maintenance,
            proximityToLegTrainingHours: nil
        )

        XCTAssertEqual(prescription.type, .recoveryWalk)
        XCTAssertEqual(prescription.goal, .recovery)
        XCTAssertNil(prescription.targetZone)
        XCTAssertTrue(prescription.watchInstructions.contains("makkelijk kunnen praten"))
    }

    func testPrescribesZone2BaseWalkForBelowTargetCardioStatus() {
        let zones = CardioPrescriptionService().makeHeartRateZoneModel(
            userId: AdaptiveTrainingOSTestSupport.userId,
            restingHeartRate: 55,
            maxHeartRate: 185
        )
        let prescription = CardioPrescriptionService().prescribe(
            userId: AdaptiveTrainingOSTestSupport.userId,
            status: AdaptiveTrainingOSTestSupport.cardio(status: .belowTarget, zone12: 35),
            readiness: .normal,
            heartRateZones: zones,
            lowerBodyRecoveryDebt: 20,
            lowerBodySoreness: 2,
            energyPhase: .maintenance,
            proximityToLegTrainingHours: 48
        )

        XCTAssertEqual(prescription.goal, .aerobicBase)
        XCTAssertEqual(prescription.targetZone, 2)
        XCTAssertNotNil(prescription.targetHeartRateMin)
    }

    func testAvoidsIntervalsWithLowerBodyRecoveryDebt() {
        let prescription = CardioPrescriptionService().prescribe(
            userId: AdaptiveTrainingOSTestSupport.userId,
            status: AdaptiveTrainingOSTestSupport.cardio(status: .good, zone12: 180),
            readiness: .high,
            heartRateZones: nil,
            goalHint: .workCapacity,
            lowerBodyRecoveryDebt: 82,
            lowerBodySoreness: 7,
            energyPhase: .maintenance,
            proximityToLegTrainingHours: 8
        )

        XCTAssertNotEqual(prescription.type, .intervals)
        XCTAssertLessThanOrEqual(prescription.targetRPE.max, 5)
    }

    func testLowersCardioIntensityInDeficitWithStrengthDecline() {
        let prescription = CardioPrescriptionService().prescribe(
            userId: AdaptiveTrainingOSTestSupport.userId,
            status: AdaptiveTrainingOSTestSupport.cardio(status: .belowTarget, zone12: 45),
            readiness: .normal,
            heartRateZones: nil,
            lowerBodyRecoveryDebt: 30,
            lowerBodySoreness: 2,
            energyPhase: .deficit,
            proximityToLegTrainingHours: 72,
            strengthPerformanceDeclining: true
        )

        XCTAssertLessThanOrEqual(prescription.targetRPE.max, 5)
        XCTAssertNotEqual(prescription.type, .intervals)
    }

    func testUsesRPETalkTestFallbackWhenZoneConfidenceLow() {
        let lowConfidenceZones = HeartRateZoneModel.insufficientData(userId: AdaptiveTrainingOSTestSupport.userId)

        let prescription = CardioPrescriptionService().prescribe(
            userId: AdaptiveTrainingOSTestSupport.userId,
            status: AdaptiveTrainingOSTestSupport.cardio(status: .belowTarget, zone12: 40),
            readiness: .normal,
            heartRateZones: lowConfidenceZones,
            lowerBodyRecoveryDebt: 10,
            lowerBodySoreness: 1,
            energyPhase: .maintenance,
            proximityToLegTrainingHours: nil
        )

        XCTAssertNil(prescription.targetZone)
        XCTAssertFalse(prescription.hapticAlertsEnabled)
        XCTAssertTrue(prescription.explanation.contains("talk-test"))
    }
}

