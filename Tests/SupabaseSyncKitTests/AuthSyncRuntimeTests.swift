import XCTest
import PT3Core
@testable import SupabaseSyncKit

final class AuthSyncRuntimeTests: XCTestCase {
    func testSessionStoreMissingConfigIsSyncDisabled() async {
        let store = SupabaseSessionStore(
            configuration: .disabled,
            storage: InMemorySupabaseSessionStorage()
        )

        let initial = await store.currentAuthState()
        let restored = await store.restoreSession()

        XCTAssertEqual(initial, .syncDisabled)
        XCTAssertEqual(restored, .syncDisabled)
    }

    func testSessionStoreNoSessionIsUnauthenticatedAfterRestore() async {
        let store = SupabaseSessionStore(
            configuration: configuredSupabase(),
            storage: InMemorySupabaseSessionStorage()
        )

        let initial = await store.currentAuthState()
        let restored = await store.restoreSession()
        XCTAssertEqual(initial, .restoring)
        XCTAssertEqual(restored, .unauthenticated)
    }

    func testSessionStoreAuthenticatedUserIdAndSignOutPreserveLocalQueue() async {
        let repository = InMemoryLocalSyncQueueRepository()
        let store = SupabaseSessionStore(
            configuration: configuredSupabase(),
            storage: InMemorySupabaseSessionStorage()
        )
        await repository.upsert(makeQueueItem())

        await store.saveAuthenticatedSession(userId: "user-1", accessToken: "token-redacted")
        let authenticated = await store.currentAuthState()
        XCTAssertEqual(authenticated.userId, "user-1")

        await store.signOut()

        let signedOut = await store.currentAuthState()
        let remainingItems = await repository.allItems()
        XCTAssertEqual(signedOut, .unauthenticated)
        XCTAssertEqual(remainingItems.count, 1)
    }

    func testSessionStoreExpiredTokenMarksTokenExpired() async {
        let storage = InMemorySupabaseSessionStorage(session: SupabaseStoredSession(
            userId: "user-1",
            accessToken: "token-redacted",
            expiresAt: Date(timeIntervalSince1970: 900)
        ))
        let store = SupabaseSessionStore(
            configuration: configuredSupabase(),
            storage: storage,
            now: { Date(timeIntervalSince1970: 1_000) }
        )

        let restored = await store.restoreSession()
        XCTAssertEqual(restored, .tokenExpired)
    }

    func testSessionRestoreErrorDoesNotExposeToken() async {
        let store = SupabaseSessionStore(
            configuration: configuredSupabase(),
            storage: FailingSessionStorage()
        )

        let restored = await store.restoreSession()

        XCTAssertEqual(restored, .error("Supabase session restore failed."))
        XCTAssertFalse(String(describing: restored).contains("token"))
    }

    func testSyncStatusProviderCountsSafelyAndHidesPayloads() async {
        let repository = InMemoryLocalSyncQueueRepository()
        let runs = InMemorySyncBatchRunStore()
        let errors = InMemorySyncErrorLogStore()
        let auth = SupabaseAuthService(initialState: .authenticated(userId: "user-1", accessToken: "token-redacted"))
        let now = Date(timeIntervalSince1970: 1_000)
        await repository.upsert(makeQueueItem(id: "pending", payload: Data("secret-payload".utf8), status: .pending, nextAttemptAt: now))
        await repository.upsert(makeQueueItem(id: "flight", status: .inFlight, nextAttemptAt: now))
        await repository.upsert(makeQueueItem(id: "failed", status: .failed, nextAttemptAt: now))
        await repository.upsert(makeQueueItem(id: "auth", status: .blockedByAuth, nextAttemptAt: now))
        await repository.upsert(makeQueueItem(id: "consent", status: .blockedByConsent, nextAttemptAt: now))
        await repository.upsert(makeQueueItem(id: "retry", status: .waitingForRetry, nextAttemptAt: now.addingTimeInterval(60)))
        _ = await runs.createBatchRun(LocalSyncBatchRun(
            id: "run-1",
            userId: "user-1",
            batchId: "batch-1",
            idempotencyKey: "batch-key",
            status: .succeeded,
            finishedAt: now,
            createdAt: now,
            updatedAt: now
        ))
        await errors.recordError(LocalSyncErrorLog(userId: "user-1", errorScope: .network, errorCode: "timeout", errorMessage: "Do not include payload.", retryable: true, createdAt: now))
        let provider = SyncStatusProvider(
            queueRepository: repository,
            batchRunStore: runs,
            errorLogStore: errors,
            authProvider: auth,
            syncEnabledProvider: { true },
            backgroundSchedulingAvailableProvider: { true }
        )

        let snapshot = await provider.snapshot(now: now)

        XCTAssertEqual(snapshot.pendingCount, 2)
        XCTAssertEqual(snapshot.inFlightCount, 1)
        XCTAssertEqual(snapshot.failedCount, 1)
        XCTAssertEqual(snapshot.blockedByAuthCount, 1)
        XCTAssertEqual(snapshot.blockedByConsentCount, 1)
        XCTAssertEqual(snapshot.lastSuccessfulSyncAt, now)
        XCTAssertEqual(snapshot.lastErrorCode, "timeout")
        XCTAssertEqual(snapshot.authState, .authenticated)
        XCTAssertTrue(snapshot.backgroundSchedulingAvailable)
        XCTAssertEqual(snapshot.nextRetryAt, now.addingTimeInterval(60))
        XCTAssertFalse(String(describing: snapshot).contains("secret-payload"))
        XCTAssertFalse(String(describing: snapshot).contains("token-redacted"))
    }

    func testNoOpBackgroundSchedulerRegistrationAndIdentifiers() async {
        let scheduler = NoOpBackgroundSyncScheduler()

        XCTAssertEqual(BackgroundSyncTaskIdentifiers.refresh, "com.pt3.sync.refresh")
        XCTAssertEqual(BackgroundSyncTaskIdentifiers.processing, "com.pt3.sync.processing")
        XCTAssertEqual(scheduler.registerLaunchHandlers { _ in true }, .unavailable)
        let noWork = await scheduler.scheduleIfNeeded(
            context: BackgroundSyncContext(pendingWorkCount: 0, syncEnabled: true, authState: .authenticated(userId: "user-1", accessToken: "token-redacted")),
            earliestBeginDate: nil
        )
        XCTAssertEqual(noWork, .skippedNoPendingWork)
    }

    func testEmailSignInSavesSessionAndSignOutKeepsLocalQueue() async throws {
        let repository = InMemoryLocalSyncQueueRepository()
        let sessionStore = SupabaseSessionStore(
            configuration: configuredSupabase(),
            storage: InMemorySupabaseSessionStorage()
        )
        let authClient = RecordingEmailAuthClient(session: SupabaseAuthenticatedSession(
            userId: "user-1",
            accessToken: "token-redacted",
            expiresAt: Date(timeIntervalSince1970: 2_000)
        ))
        let service = SupabaseAuthService(sessionStore: sessionStore, emailAuthClient: authClient)
        await repository.upsert(makeQueueItem())

        let signedIn = try await service.signInWithEmail("user@example.com", password: "password-redacted")

        XCTAssertEqual(signedIn.userId, "user-1")
        let storedSignedIn = await sessionStore.currentAuthState()
        XCTAssertEqual(storedSignedIn.userId, "user-1")

        await service.signOut()

        let signedOut = await sessionStore.currentAuthState()
        let remainingItems = await repository.allItems()
        let didSignOut = await authClient.didSignOut()
        XCTAssertEqual(signedOut, .unauthenticated)
        XCTAssertEqual(remainingItems.count, 1)
        XCTAssertTrue(didSignOut)
    }

    func testConsentStorePersistsWorkoutOnlyWithoutSensitiveSync() async {
        let storage = InMemorySyncConsentStateStorage()
        let store = SyncConsentStateStore(initialState: .privacyFirstDefault, storage: storage)

        await store.updateConsentState { state in
            state.workoutSyncEnabled = true
        }

        let restartedStore = SyncConsentStateStore(initialState: .privacyFirstDefault, storage: storage)
        let restored = await restartedStore.restoreConsentState()

        XCTAssertTrue(restored.workoutSyncEnabled)
        XCTAssertFalse(restored.healthKitDerivedSyncEnabled)
        XCTAssertFalse(restored.personalizationCloudSyncEnabled)
        XCTAssertFalse(restored.profileSyncEnabled)
    }

    private func configuredSupabase() -> SupabaseClientConfiguration {
        SupabaseClientConfiguration(
            url: URL(string: "https://example.supabase.co"),
            publishableKey: "publishable-redacted",
            syncEnabled: true
        )
    }

    private func makeQueueItem(
        id: EntityID = UUID().uuidString,
        payload: Data = Data("{}".utf8),
        status: SyncQueueStatus = .pending,
        nextAttemptAt: Date = Date(timeIntervalSince1970: 1_000)
    ) -> SyncQueueItem {
        SyncQueueItem(
            id: id,
            userId: "user-1",
            entityType: .workoutSet,
            entityClientId: "set-\(id)",
            operation: .upsert,
            payloadJSON: payload,
            idempotencyKey: "key-\(id)",
            priority: 100,
            createdAt: Date(timeIntervalSince1970: 900),
            updatedAt: Date(timeIntervalSince1970: 900),
            nextAttemptAt: nextAttemptAt,
            status: status
        )
    }
}

private struct FailingSessionStorage: SupabaseSessionStorage {
    func loadSession() async throws -> SupabaseStoredSession? {
        throw SupabaseSyncError.remoteRejected("storage unavailable")
    }

    func saveSession(_ session: SupabaseStoredSession) async throws {}

    func deleteSession() async throws {}
}

private actor RecordingEmailAuthClient: SupabaseEmailAuthClient {
    private let session: SupabaseAuthenticatedSession
    private var signOutCalled = false

    init(session: SupabaseAuthenticatedSession) {
        self.session = session
    }

    func signIn(email: String, password: String) async throws -> SupabaseAuthenticatedSession {
        session
    }

    func signOut(accessToken: String) async {
        signOutCalled = true
    }

    func didSignOut() -> Bool {
        signOutCalled
    }
}
