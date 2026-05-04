import XCTest
@testable import PT3AppUI
import PT3Core
import SupabaseSyncKit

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

    func testRuntimeEnvironmentMissingSupabaseConfigCreatesDisabledSyncRuntime() async {
        let runtime = PT3RuntimeEnvironment.makeDefault(
            appMode: .preview,
            bundleInfo: [:],
            processEnvironment: [:],
            inMemorySyncStore: true
        )

        XCTAssertFalse(runtime.supabaseConfig.syncEnabled)
        let authState = await runtime.authService.currentAuthState()
        XCTAssertEqual(authState, .syncDisabled)
        let status = await runtime.syncStatusProvider.snapshot(now: Date())
        XCTAssertFalse(status.syncEnabled)
        XCTAssertEqual(status.authState, .syncDisabled)
    }

    func testRuntimeEnvironmentValidConfigCreatesRuntimeWithoutNetworkOnConstruction() async {
        let runtime = PT3RuntimeEnvironment.makeDefault(
            appMode: .preview,
            bundleInfo: [:],
            processEnvironment: [
                "SUPABASE_URL": "https://example.supabase.co",
                "SUPABASE_PUBLISHABLE_KEY": "publishable-redacted",
                "SUPABASE_ENABLE_SYNC": "true"
            ],
            initialConsent: SyncConsentState(workoutSyncEnabled: true),
            inMemorySyncStore: true
        )

        XCTAssertTrue(runtime.supabaseConfig.syncEnabled)
        let authState = await runtime.authService.currentAuthState()
        XCTAssertEqual(authState, .restoring)
        XCTAssertEqual(runtime.registerBackgroundTasks(), .unavailable)
        let environment = runtime.makeAppEnvironment()
        let status = await environment.syncStatusSnapshot()
        XCTAssertNotNil(status)
    }

    func testPreviewRuntimeUsesNoOpSchedulerAndAppWorksWithoutAuth() async {
        let runtime = PT3RuntimeEnvironment.makePreview()
        let environment = runtime.makeAppEnvironment()

        await environment.recoverSyncOnAppLaunch()
        await environment.recoverSyncOnAppResume()
        let status = await environment.syncStatusSnapshot()

        XCTAssertEqual(status?.authState, .syncDisabled)
        XCTAssertFalse(status?.backgroundSchedulingAvailable ?? true)
    }

    func testRuntimeLifecycleMarksQueuedWorkoutBlockedByAuthWithoutBlockingLocalWorkout() async {
        let runtime = PT3RuntimeEnvironment.makeDefault(
            appMode: .preview,
            bundleInfo: [:],
            processEnvironment: [
                "SUPABASE_URL": "https://example.supabase.co",
                "SUPABASE_PUBLISHABLE_KEY": "publishable-redacted",
                "SUPABASE_ENABLE_SYNC": "true"
            ],
            initialConsent: SyncConsentState(workoutSyncEnabled: true),
            inMemorySyncStore: true
        )
        let environment = runtime.makeAppEnvironment()

        environment.startWorkout(day: environment.todayDay)
        if let exercise = environment.currentSession?.exercises.first {
            environment.completeSet(workoutExerciseId: exercise.id, loadKg: 100, reps: 8, rir: 2)
        }
        environment.finishWorkout()
        try? await Task.sleep(nanoseconds: 100_000_000)
        await environment.recoverSyncOnAppLaunch()

        let allItems = await runtime.syncQueueRepository.allItems()
        let blockedByAuthCount = allItems.filter { $0.status == .blockedByAuth }.count
        XCTAssertFalse(environment.sessions.isEmpty)
        XCTAssertGreaterThanOrEqual(blockedByAuthCount, 1)
    }

    func testXcodeProjectContainsBGTaskIdentifiersAndNoSecrets() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let project = try String(contentsOf: root.appendingPathComponent("PT3.xcodeproj/project.pbxproj"))
        let info = try String(contentsOf: root.appendingPathComponent("Apps/PT3iOSApp/Info.plist"))

        XCTAssertTrue(project.contains("INFOPLIST_FILE = Apps/PT3iOSApp/Info.plist;"))
        XCTAssertTrue(info.contains("BGTaskSchedulerPermittedIdentifiers"))
        XCTAssertTrue(info.contains("com.pt3.sync.refresh"))
        XCTAssertTrue(info.contains("com.pt3.sync.processing"))
        XCTAssertFalse(project.contains("SUPABASE_SERVICE_ROLE_KEY"))
        XCTAssertFalse(project.contains("Supabase.local.xcconfig"))
    }

    func testAccountSyncViewModelMissingConfigKeepsAppLocal() async {
        let viewModel = AccountSyncViewModel(service: PT3NoOpAccountSyncManager())

        await viewModel.load()

        XCTAssertEqual(viewModel.accountStatusTitle, "Sync niet geconfigureerd")
        XCTAssertFalse(viewModel.canSubmitSignIn)
        XCTAssertFalse(viewModel.workoutSyncEnabled)
        XCTAssertFalse(viewModel.healthKitDerivedSyncEnabled)
        XCTAssertFalse(viewModel.personalizationCloudSyncEnabled)
    }

    func testAccountSyncViewModelWorkoutConsentDoesNotEnableSensitiveSync() async {
        let service = RecordingAccountSyncManager()
        let viewModel = AccountSyncViewModel(service: service)
        viewModel.email = "user@example.com"
        viewModel.password = "password-redacted"

        await viewModel.load()
        await viewModel.signIn()
        await viewModel.setWorkoutSyncEnabled(true)

        XCTAssertEqual(viewModel.accountStatusTitle, "Ingelogd")
        XCTAssertTrue(viewModel.workoutSyncEnabled)
        XCTAssertFalse(viewModel.healthKitDerivedSyncEnabled)
        XCTAssertFalse(viewModel.personalizationCloudSyncEnabled)
        XCTAssertEqual(viewModel.password, "")
    }

    func testAccountSyncViewModelSensitiveConsentIsExplicitAndSeparate() async {
        let service = RecordingAccountSyncManager()
        let viewModel = AccountSyncViewModel(service: service)
        viewModel.email = "user@example.com"
        viewModel.password = "password-redacted"

        await viewModel.load()
        await viewModel.signIn()
        await viewModel.setHealthKitDerivedSyncEnabled(true)
        await viewModel.setPersonalizationCloudSyncEnabled(true)

        XCTAssertFalse(viewModel.workoutSyncEnabled)
        XCTAssertTrue(viewModel.healthKitDerivedSyncEnabled)
        XCTAssertTrue(viewModel.personalizationCloudSyncEnabled)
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

    nonisolated func registerBackgroundTasks() -> BackgroundSyncRegistrationStatus {
        .unavailable
    }

    func recoverOnAppLaunch() async {
        launchCount += 1
    }

    func recoverOnAppResume() async {
        resumeCount += 1
    }

    func prepareForAppBackground() async {}

    func handleAuthChanged() async {}

    func handleConsentChanged() async {}

    func counts() -> (launch: Int, resume: Int) {
        (launchCount, resumeCount)
    }
}

private actor RecordingAccountSyncManager: PT3AccountSyncManaging {
    private var runtimeState = PT3AccountSyncRuntimeState(
        syncAvailable: true,
        authState: .unauthenticated,
        consent: .privacyFirstDefault,
        status: SyncStatusSnapshot(pendingCount: 2, blockedByAuthCount: 1, syncEnabled: true, authState: .unauthenticated)
    )

    func loadState() async -> PT3AccountSyncRuntimeState {
        runtimeState
    }

    func signIn(email: String, password: String) async throws -> PT3AccountSyncRuntimeState {
        runtimeState.authState = .authenticated
        runtimeState.status?.authState = .authenticated
        return runtimeState
    }

    func signOut() async -> PT3AccountSyncRuntimeState {
        runtimeState.authState = .unauthenticated
        runtimeState.status?.authState = .unauthenticated
        return runtimeState
    }

    func setWorkoutSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        runtimeState.consent.workoutSyncEnabled = enabled
        return runtimeState
    }

    func setHealthKitDerivedSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        runtimeState.consent.healthKitDerivedSyncEnabled = enabled
        return runtimeState
    }

    func setPersonalizationCloudSyncEnabled(_ enabled: Bool) async -> PT3AccountSyncRuntimeState {
        runtimeState.consent.personalizationCloudSyncEnabled = enabled
        return runtimeState
    }
}
