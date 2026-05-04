import XCTest
@testable import PersonalizedLearningKit
import PT3Core

final class ProfileContextIntegrationTests: XCTestCase {
    func testProfileLearningContextIsAddedToFeatureSnapshot() {
        let context = ProfileLearningContext(userId: "user", bodyMassKg: 82, profileCompletenessScore: 70, profileConfidence: 0.65)
        let source = LearningSourceData(
            userId: "user",
            nutritionContext: NutritionContextFeatureVector(energyPhase: .maintenance, proteinAdherence: .unknown, confidence: 0.3),
            adherence: AdherenceFeatureVector(plannedSessions7d: 6, completedSessions7d: 6, modifiedSessions7d: 0, skippedSessions7d: 0, acceptedRecommendations28d: 0, dismissedRecommendations28d: 0, adherenceScore: 0.9),
            profileContext: context
        )

        let snapshot = FeatureExtractionService().makeSnapshot(from: source)

        XCTAssertEqual(snapshot.profileContext, context)
    }

    func testMissingProfileDataLowersConfidenceModifier() {
        let adapter = PersonalizedProfileContextAdapter()

        XCTAssertLessThan(adapter.confidenceModifier(for: nil), 1)
        XCTAssertLessThan(adapter.confidenceModifier(for: ProfileLearningContext(userId: "user", profileCompletenessScore: 20, profileConfidence: 0.2)), 0.9)
    }

    func testBodyweightRelativeE1RMTrendCalculatesWhenWeightKnown() {
        let trend = PersonalizedProfileContextAdapter().bodyweightRelativeE1RMTrend(
            previousE1RMKg: 100,
            currentE1RMKg: 105,
            previousBodyMassKg: 80,
            currentBodyMassKg: 82
        )

        XCTAssertNotNil(trend)
        XCTAssertGreaterThan(trend ?? 0, 0)
    }

    func testProfilePriorsNotUsedOutsideMinimumThresholdFallback() {
        let adapter = PersonalizedProfileContextAdapter()
        let context = ProfileLearningContext(userId: "user", profileCompletenessScore: 80, profileConfidence: 0.7)

        XCTAssertTrue(adapter.shouldUseProfilePriors(context: context, personalizedDataPoints: 2))
        XCTAssertFalse(adapter.shouldUseProfilePriors(context: context, personalizedDataPoints: 8))
    }
}
