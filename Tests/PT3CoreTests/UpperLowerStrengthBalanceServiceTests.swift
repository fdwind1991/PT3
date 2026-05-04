import XCTest
@testable import PT3Core

final class UpperLowerStrengthBalanceServiceTests: XCTestCase {
    func testUnknownWithTooLittleData() {
        let profile = MovementStrengthProfile(
            userId: "user",
            movementPattern: .horizontalPush,
            sexBodyweightNormalizedScore: 70,
            upperLowerCategory: .upper,
            confidence: 0.7
        )

        let balance = UpperLowerStrengthBalanceService().evaluate(profiles: [.horizontalPush: profile])

        XCTAssertEqual(balance.status, .unknown)
    }

    func testUpperIndexUsesPressAndPull() {
        let profiles = makeProfiles(press: 70, pull: 60, squat: 65, hinge: 64)
        let balance = UpperLowerStrengthBalanceService().evaluate(profiles: profiles)

        XCTAssertEqual(balance.upperStrengthIndex ?? 0, 65, accuracy: 0.01)
    }

    func testLowerIndexUsesSquatAndHinge() {
        let profiles = makeProfiles(press: 60, pull: 60, squat: 80, hinge: 70)
        let balance = UpperLowerStrengthBalanceService().evaluate(profiles: profiles)

        XCTAssertGreaterThan(balance.lowerStrengthIndex ?? 0, balance.upperStrengthIndex ?? 100)
    }

    func testPosteriorChainLaggingDetectsHingeLag() {
        let profiles = makeProfiles(press: 55, pull: 55, squat: 82, hinge: 48)
        let balance = UpperLowerStrengthBalanceService().evaluate(profiles: profiles)

        XCTAssertEqual(balance.status, .posteriorChainLagging)
    }

    func testConfidenceDropsWithMissingPullData() {
        var profiles = makeProfiles(press: 65, pull: 65, squat: 65, hinge: 65)
        let full = UpperLowerStrengthBalanceService().evaluate(profiles: profiles)
        profiles.removeValue(forKey: .verticalPull)
        profiles[.verticalPush] = MovementStrengthProfile(userId: "user", movementPattern: .verticalPush, sexBodyweightNormalizedScore: 62, upperLowerCategory: .upper, confidence: 0.7)
        let missingPull = UpperLowerStrengthBalanceService().evaluate(profiles: profiles)

        XCTAssertLessThan(missingPull.confidence, full.confidence)
    }

    private func makeProfiles(press: Double, pull: Double, squat: Double, hinge: Double) -> [MovementPattern: MovementStrengthProfile] {
        [
            .horizontalPush: MovementStrengthProfile(userId: "user", movementPattern: .horizontalPush, sexBodyweightNormalizedScore: press, upperLowerCategory: .upper, confidence: 0.8),
            .verticalPull: MovementStrengthProfile(userId: "user", movementPattern: .verticalPull, sexBodyweightNormalizedScore: pull, upperLowerCategory: .upper, confidence: 0.8),
            .squat: MovementStrengthProfile(userId: "user", movementPattern: .squat, sexBodyweightNormalizedScore: squat, upperLowerCategory: .lower, confidence: 0.8),
            .hinge: MovementStrengthProfile(userId: "user", movementPattern: .hinge, sexBodyweightNormalizedScore: hinge, upperLowerCategory: .lower, confidence: 0.8)
        ]
    }
}
