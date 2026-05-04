import XCTest
@testable import PT3AppUI
import PT3Core

@MainActor
final class PT3AppUITests: XCTestCase {
    func testTodayHighReadinessShowsTrainingAction() {
        let environment = PT3AppEnvironment()
        let state = TodayViewModel(environment: environment).state

        XCTAssertEqual(state.trainingType, .hypertrophyPrimary)
        XCTAssertEqual(state.primaryAction.title, "Start training")
        XCTAssertFalse(state.primaryAction.subtitle.isEmpty)
    }

    func testTodayLowReadinessUsesRecoveryWalkAndNoFailureChip() {
        let environment = PT3AppEnvironment()
        let state = TodayViewModel.makeState(
            profile: environment.profile,
            day: environment.todayDay,
            readiness: readiness(score: 42),
            recoveryMetric: environment.recoveryMetric,
            analytics: environment.analytics,
            recommendations: [],
            seed: environment.seed
        )

        XCTAssertEqual(state.trainingType, .recoveryWalk)
        XCTAssertEqual(state.primaryAction.title, "Start herstelwandeling")
        XCTAssertTrue(state.recommendationChips.contains { $0.title == "Geen failure" })
    }

    func testTodayFullRestDoesNotShowHeavyWorkoutAction() {
        let environment = PT3AppEnvironment()
        let state = TodayViewModel.makeState(
            profile: environment.profile,
            day: environment.todayDay,
            readiness: readiness(score: 18),
            recoveryMetric: environment.recoveryMetric,
            analytics: environment.analytics,
            recommendations: [],
            seed: environment.seed
        )

        XCTAssertEqual(state.trainingType, .fullRest)
        XCTAssertEqual(state.primaryAction.title, "Bekijk waarom rust beter is")
        XCTAssertFalse(state.primaryAction.title.localizedCaseInsensitiveContains("heavy"))
        XCTAssertFalse(state.primaryAction.title.localizedCaseInsensitiveContains("PR"))
    }

    func testTrainViewModelMapsRecommendedWorkout() {
        let environment = PT3AppEnvironment()
        environment.startWorkout(day: environment.todayDay)

        let state = TrainViewModel(environment: environment).state

        XCTAssertFalse(state.exercises.isEmpty)
        XCTAssertNotNil(state.currentExercise)
        XCTAssertFalse(state.targetMuscles.isEmpty)
    }

    func testRecommendationDetailCapsSignalsAtFour() {
        let recommendation = CoachRecommendation(
            userId: "user",
            type: .exerciseSubstitution,
            priority: 80,
            title: "Vervang RDL tijdelijk",
            explanation: "Hamstrings hebben recovery debt. Lumbar fatigue is verhoogd. Laatste week had veel RIR 0 exposure. Seated leg curl heeft lagere systemische kost. Dit extra signaal hoort niet in de hoofdkaart.",
            action: CoachAction(kind: .substituteExercise)
        )

        let state = RecommendationDetailViewModel().state(for: recommendation)

        XCTAssertEqual(state.detectedSignals.count, 4)
        XCTAssertEqual(state.evidenceGrade, "biomechanicsModel")
    }

    func testExerciseLibraryFiltersLowFatigueLengthenedAndEquipment() {
        let viewModel = ExerciseLibraryViewModel()

        let lowFatigue = viewModel.filteredExercises(query: "Cable Lateral Raise", filter: .lowFatigue)
        let lengthened = viewModel.filteredExercises(query: "Romanian Deadlift", filter: .lengthened)
        let machineCable = viewModel.filteredExercises(query: "Cable Curl", filter: .machineCable)

        XCTAssertTrue(lowFatigue.contains { $0.canonicalName == "Cable Lateral Raise" })
        XCTAssertTrue(lengthened.contains { $0.canonicalName == "Romanian Deadlift" })
        XCTAssertTrue(machineCable.allSatisfy { $0.equipment.contains(.machine) || $0.equipment.contains(.cable) || $0.equipment.contains(.smithMachine) || $0.equipment.contains(.plateLoaded) })
    }

    func testCardioPrescriptionUsesTalkTestFallbackWhenZoneConfidenceIsLow() {
        let state = CardioPrescriptionViewModel().recoveryWalk(
            readinessScore: 48,
            heartRateZoneConfidence: 0.20
        )

        XCTAssertTrue(state.usesTalkTestFallback)
        XCTAssertTrue(state.intensity.localizedCaseInsensitiveContains("praten"))
        XCTAssertEqual(state.interferenceRisk, "Laag")
    }

    func testAppEnvironmentForwardsSyncLifecycleRecovery() async {
        let lifecycle = RecordingSyncLifecycleHandler()
        let environment = PT3AppEnvironment(syncLifecycleHandler: lifecycle)

        await environment.recoverSyncOnAppLaunch()
        await environment.recoverSyncOnAppResume()

        let counts = await lifecycle.counts()
        XCTAssertEqual(counts.launch, 1)
        XCTAssertEqual(counts.resume, 1)
    }

    private func readiness(score: Double) -> ReadinessResult {
        ReadinessResult(
            score: score,
            recommendation: "Test",
            contributors: [
                ReadinessContributor(
                    name: "Testsignaal",
                    score: score,
                    weight: 1,
                    explanation: "Gecontroleerde UI-testwaarde."
                )
            ]
        )
    }
}

private actor RecordingSyncLifecycleHandler: PT3SyncLifecycleHandling {
    private var launchCount = 0
    private var resumeCount = 0

    func recoverOnAppLaunch() async {
        launchCount += 1
    }

    func recoverOnAppResume() async {
        resumeCount += 1
    }

    func counts() -> (launch: Int, resume: Int) {
        (launchCount, resumeCount)
    }
}
