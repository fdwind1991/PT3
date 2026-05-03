import XCTest
import PT3Core
import HypertrophyScienceKit
@testable import AdaptiveTrainingOS

final class AdaptiveSplitEngineTests: XCTestCase {
    func testStartsWithPPLBootstrap() {
        let state = AdaptiveSplitEngine().initialState(userId: AdaptiveTrainingOSTestSupport.userId, startDate: AdaptiveTrainingOSTestSupport.date)

        XCTAssertEqual(state.currentMode, .bootstrapPPL)
        XCTAssertFalse(state.minimumDataReached)
        XCTAssertEqual(AdaptiveSplitEngine().nextBootstrapPPLDay(after: nil), .pushA)
    }

    func testShiftsPPLDayWhenTargetMusclesAreNotRecovered() {
        let state = AdaptiveSplitState(
            userId: AdaptiveTrainingOSTestSupport.userId,
            currentMode: .adaptivePPL,
            weeksOfData: 5,
            minimumDataReached: true
        )
        let opportunities = [
            TrainingOpportunity(candidateType: .quadGlute, targetMuscles: [MuscleID.rectusFemoris], estimatedHypertrophyValue: 70, estimatedRecoveryCost: 80, estimatedInterferenceRisk: 20, estimatedAdherenceCost: 10, readinessFit: 70, priorityScore: 25, confidence: 0.8, reason: "blocked", contraindications: ["quad recovery debt"]),
            TrainingOpportunity(candidateType: .pull, targetMuscles: [MuscleID.latsUpper], estimatedHypertrophyValue: 60, estimatedRecoveryCost: 35, estimatedInterferenceRisk: 5, estimatedAdherenceCost: 10, readinessFit: 80, priorityScore: 68, confidence: 0.8, reason: "ready")
        ]

        let kind = AdaptiveSplitEngine().preferredOpportunityKind(state: state, previousPPLDay: .pullA, opportunities: opportunities)

        XCTAssertEqual(kind, .pull)
    }

    func testLeavesFixedPPLAfterMinimumDataThreshold() {
        let engine = AdaptiveSplitEngine()
        let start = AdaptiveTrainingOSTestSupport.date.addingTimeInterval(-9 * 7 * 86_400)
        let state = AdaptiveSplitState(userId: AdaptiveTrainingOSTestSupport.userId, currentMode: .bootstrapPPL, bootstrapStartDate: start)
        let updated = engine.updateState(
            state,
            weeklyReport: AdaptiveTrainingOSTestSupport.weeklyReport(AdaptiveTrainingOSTestSupport.baseSummaries),
            date: AdaptiveTrainingOSTestSupport.date
        )

        XCTAssertTrue(updated.minimumDataReached)
        XCTAssertEqual(updated.currentMode, .fullAdaptive)
    }

    func testRaisesFrequencyForLaggingMuscle() {
        let engine = AdaptiveSplitEngine()
        var state = engine.initialState(userId: AdaptiveTrainingOSTestSupport.userId, startDate: AdaptiveTrainingOSTestSupport.date.addingTimeInterval(-6 * 7 * 86_400))
        state.weeksOfData = 6
        state.minimumDataReached = true
        state.muscleFrequencyMap[MuscleID.lateralDelt] = WeeklyFrequencyTarget(muscleId: MuscleID.lateralDelt, preferred: 2, maximum: 3)
        var summaries = AdaptiveTrainingOSTestSupport.baseSummaries
        summaries[3] = AdaptiveTrainingOSTestSupport.summary(muscleId: MuscleID.lateralDelt, status: .underdosed, effectiveSets: 5, recoveryDebt: 15, performanceTrend: .stable)

        let updated = engine.updateState(state, weeklyReport: AdaptiveTrainingOSTestSupport.weeklyReport(summaries), date: AdaptiveTrainingOSTestSupport.date)

        XCTAssertEqual(updated.currentMode, .musclePriorityRotation)
        XCTAssertEqual(updated.muscleFrequencyMap[MuscleID.lateralDelt]?.preferred, 3)
        XCTAssertTrue(updated.currentSpecializationMuscles.contains(MuscleID.lateralDelt))
    }

    func testLowersFrequencyForRecoveryLimitedMuscle() {
        let engine = AdaptiveSplitEngine()
        var state = engine.initialState(userId: AdaptiveTrainingOSTestSupport.userId, startDate: AdaptiveTrainingOSTestSupport.date.addingTimeInterval(-6 * 7 * 86_400))
        state.weeksOfData = 6
        state.minimumDataReached = true
        state.muscleFrequencyMap[MuscleID.rectusFemoris] = WeeklyFrequencyTarget(muscleId: MuscleID.rectusFemoris, preferred: 3, maximum: 4)
        var summaries = AdaptiveTrainingOSTestSupport.baseSummaries
        summaries[6] = AdaptiveTrainingOSTestSupport.summary(muscleId: MuscleID.rectusFemoris, status: .recoveryLimited, recoveryDebt: 88, performanceTrend: .declining)

        let updated = engine.updateState(state, weeklyReport: AdaptiveTrainingOSTestSupport.weeklyReport(summaries), date: AdaptiveTrainingOSTestSupport.date)

        XCTAssertEqual(updated.muscleFrequencyMap[MuscleID.rectusFemoris]?.preferred, 2)
        XCTAssertTrue(updated.recoveryLimitedMuscles.contains(MuscleID.rectusFemoris))
    }
}

