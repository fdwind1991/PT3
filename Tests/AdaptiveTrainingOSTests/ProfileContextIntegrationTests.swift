import XCTest
@testable import AdaptiveTrainingOS
import PT3Core

final class AdaptiveProfileContextIntegrationTests: XCTestCase {
    func testUpperLowerImbalanceIsExposedAsSignal() {
        let context = AdaptiveProfileContext(
            userId: "user",
            upperLowerStrengthBalance: UpperLowerStrengthBalance(status: .pullingLagging, confidence: 0.7)
        )

        let signals = AdaptiveProfileContextAdapter().signals(from: context)

        XCTAssertTrue(signals.contains { $0.localizedCaseInsensitiveContains("pulling") })
    }

    func testNoAutomaticMaleFemaleProgramming() {
        let context = AdaptiveProfileContext(userId: "user", trainingNormSex: .female, confidence: 0.8)

        XCTAssertFalse(AdaptiveProfileContextAdapter().usesGenderedProgramming(context))
    }

    func testIncompleteProfileStillProducesFallbackSignal() {
        let signals = AdaptiveProfileContextAdapter().signals(from: nil)

        XCTAssertFalse(signals.isEmpty)
        XCTAssertTrue(signals[0].localizedCaseInsensitiveContains("defaults"))
    }

    func testBodyweightChangeTriggersRecalculationWithoutDataLoss() {
        let adapter = AdaptiveProfileContextAdapter()

        XCTAssertTrue(adapter.bodyMassChangeRequiresRecalculation(previousBodyMassKg: 80, currentBodyMassKg: 81))
        XCTAssertFalse(adapter.bodyMassChangeRequiresRecalculation(previousBodyMassKg: 80, currentBodyMassKg: 80.2))
    }
}
