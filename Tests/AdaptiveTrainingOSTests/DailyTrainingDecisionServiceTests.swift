import XCTest
import PT3Core
import HypertrophyScienceKit
@testable import AdaptiveTrainingOS

final class DailyTrainingDecisionServiceTests: XCTestCase {
    func testChoosesHypertrophyWhenTargetMuscleUnderdosedAndRecoveryGood() {
        var summaries = AdaptiveTrainingOSTestSupport.baseSummaries
        summaries[0] = AdaptiveTrainingOSTestSupport.summary(
            muscleId: MuscleID.upperChest,
            status: .underdosed,
            effectiveSets: 6,
            recoveryDebt: 18,
            performanceTrend: .stable
        )
        let context = AdaptiveTrainingOSTestSupport.context(
            summaries: summaries,
            readiness: .normal,
            priorityMuscles: [MuscleID.upperChest]
        )

        let decision = DailyTrainingDecisionService().decide(context: context)

        XCTAssertTrue([.hypertrophyPrimary, .weakPointSpecialization].contains(decision.selectedTrainingType))
        XCTAssertTrue(decision.priorityMuscles.contains(MuscleID.upperChest))
        XCTAssertGreaterThan(decision.expectedStimulus, decision.expectedFatigueCost * 0.5)
    }

    func testChoosesRecoveryWalkWhenReadinessLowButFullRestNotNeeded() {
        let context = AdaptiveTrainingOSTestSupport.context(
            summaries: AdaptiveTrainingOSTestSupport.baseSummaries,
            readiness: .low,
            neuromuscularProfile: AdaptiveTrainingOSTestSupport.neuromuscular(global: 55, systemic: 58),
            neuromuscularClass: .elevated,
            cardioStatus: AdaptiveTrainingOSTestSupport.cardio(status: .belowTarget, zone12: 35),
            recovery: AdaptiveTrainingOSTestSupport.recoveryContext(soreness: 5, pain: 1)
        )

        let decision = DailyTrainingDecisionService().decide(context: context)

        XCTAssertEqual(decision.selectedTrainingType, .cardioRecovery)
        XCTAssertEqual(decision.recommendedRecoveryAction, .recoveryWalk)
        XCTAssertNotEqual(decision.priority, .blocked)
    }

    func testChoosesFullRestForHighGlobalFatigueAndPoorBiomarkers() {
        let context = AdaptiveTrainingOSTestSupport.context(
            summaries: AdaptiveTrainingOSTestSupport.baseSummaries,
            readiness: .deloadRecommended,
            neuromuscularProfile: AdaptiveTrainingOSTestSupport.neuromuscular(
                global: 91,
                systemic: 88,
                axial: 80,
                signals: ["prestatiedaling in meerdere spiergroepen"]
            ),
            neuromuscularClass: .excessive,
            recovery: AdaptiveTrainingOSTestSupport.recoveryContext(soreness: 8, pain: 6)
        )

        let decision = DailyTrainingDecisionService().decide(context: context)

        XCTAssertEqual(decision.selectedTrainingType, .fullRest)
        XCTAssertEqual(decision.recommendedRecoveryAction, .fullRest)
        XCTAssertTrue(decision.explanation.contains("zware sessie"))
    }

    func testBlocksLegsWhenQuadRecoveryDebtIsHigh() {
        var summaries = AdaptiveTrainingOSTestSupport.baseSummaries
        summaries[6] = AdaptiveTrainingOSTestSupport.summary(muscleId: MuscleID.rectusFemoris, recoveryDebt: 84)
        summaries[7] = AdaptiveTrainingOSTestSupport.summary(muscleId: MuscleID.vastusLateralis, recoveryDebt: 82)
        let context = AdaptiveTrainingOSTestSupport.context(
            summaries: summaries,
            readiness: .normal,
            splitMode: .adaptivePPL,
            previousPPLDay: .pullA,
            recovery: AdaptiveTrainingOSTestSupport.recoveryContext(
                sorenessByMuscle: [MuscleID.rectusFemoris: 8, MuscleID.vastusLateralis: 8]
            )
        )

        let decision = DailyTrainingDecisionService().decide(context: context)

        XCTAssertTrue(decision.blockedMuscles.contains(MuscleID.rectusFemoris))
        XCTAssertFalse(decision.priorityMuscles.contains(MuscleID.rectusFemoris))
        XCTAssertFalse(decision.priorityMuscles.contains(MuscleID.vastusLateralis))
    }

    func testPlansWeakPointSessionForUnderdosedMuscleAndNormalSystemicFatigue() {
        var summaries = AdaptiveTrainingOSTestSupport.baseSummaries
        summaries[3] = AdaptiveTrainingOSTestSupport.summary(
            muscleId: MuscleID.lateralDelt,
            status: .underdosed,
            effectiveSets: 5,
            recoveryDebt: 12,
            performanceTrend: .stable
        )
        let context = AdaptiveTrainingOSTestSupport.context(
            summaries: summaries,
            readiness: .normal,
            priorityMuscles: [MuscleID.lateralDelt]
        )

        let decision = DailyTrainingDecisionService().decide(context: context)

        XCTAssertEqual(decision.selectedTrainingType, .weakPointSpecialization)
        XCTAssertTrue(decision.priorityMuscles.contains(MuscleID.lateralDelt))
    }

    func testDoesNotAddWeakPointVolumeWhenSystemicFatigueIsHigh() {
        var summaries = AdaptiveTrainingOSTestSupport.baseSummaries
        summaries[3] = AdaptiveTrainingOSTestSupport.summary(
            muscleId: MuscleID.lateralDelt,
            status: .underdosed,
            effectiveSets: 5,
            recoveryDebt: 20
        )
        let context = AdaptiveTrainingOSTestSupport.context(
            summaries: summaries,
            readiness: .normal,
            neuromuscularProfile: AdaptiveTrainingOSTestSupport.neuromuscular(global: 62, systemic: 76),
            neuromuscularClass: .high,
            priorityMuscles: [MuscleID.lateralDelt]
        )

        let decision = DailyTrainingDecisionService().decide(context: context)

        XCTAssertNotEqual(decision.selectedTrainingType, .weakPointSpecialization)
        XCTAssertTrue(decision.preferredExerciseProfiles.contains { $0.kind == .stableMachineCable || $0.kind == .lowNeuromuscularCost })
        XCTAssertTrue(decision.explanation.contains("geen extra volume") || decision.explanation.contains("systemische vermoeidheid"))
    }
}

