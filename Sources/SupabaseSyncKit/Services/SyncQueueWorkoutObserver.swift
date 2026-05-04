import Foundation
import PT3Core

public actor SyncQueueWorkoutObserver: WorkoutPersistenceObserver {
    private let queueService: SyncQueueService
    private let consentProvider: @Sendable () async -> SyncConsentState
    private let authStateProvider: (@Sendable () async -> AuthSyncState)?
    private(set) var batchReadySessionIds: [EntityID] = []
    private(set) var warnings: [String] = []

    public init(
        queueService: SyncQueueService,
        consentProvider: @escaping @Sendable () async -> SyncConsentState,
        authStateProvider: (@Sendable () async -> AuthSyncState)? = nil
    ) {
        self.queueService = queueService
        self.consentProvider = consentProvider
        self.authStateProvider = authStateProvider
    }

    public func didPersist(event: WorkoutPersistenceEvent) async {
        let consent = await consentProvider()
        do {
            switch event {
            case .createWorkoutSession(let session), .updateWorkoutSession(let session):
                let result = try await queueService.enqueueWorkoutSession(session, consent: consent)
                await applyAuthGateIfNeeded(to: result.item)
            case .finishWorkoutSession(let session):
                let result = try await queueService.enqueueWorkoutSession(session, consent: consent)
                await applyAuthGateIfNeeded(to: result.item)
                await queueService.markBatchReady(sessionClientId: session.syncMetadata.clientGeneratedId, userId: session.userId)
                batchReadySessionIds.append(session.syncMetadata.clientGeneratedId)
            case .createWorkoutExercise(let exercise, let userId, let sessionClientId),
                 .updateWorkoutExercise(let exercise, let userId, let sessionClientId):
                let result = try await queueService.enqueueWorkoutExercise(exercise, userId: userId, sessionClientId: sessionClientId, consent: consent)
                await applyAuthGateIfNeeded(to: result.item)
            case .createWorkoutSet(let set, let userId), .updateWorkoutSet(let set, let userId):
                let result = try await queueService.enqueueWorkoutSet(set, userId: userId, consent: consent)
                await applyAuthGateIfNeeded(to: result.item)
            }
        } catch {
            warnings.append(String(describing: error))
        }
    }

    public func hasBatchReadySession(_ sessionClientId: EntityID) -> Bool {
        batchReadySessionIds.contains(sessionClientId)
    }

    private func applyAuthGateIfNeeded(to item: SyncQueueItem) async {
        guard item.status != .blockedByConsent, let authStateProvider else { return }
        switch await authStateProvider() {
        case .authenticated:
            return
        case .tokenExpired:
            await queueService.markBlockedByAuth(item, reason: "Token expired.")
        case .syncDisabled:
            await queueService.markBlockedByAuth(item, reason: "Sync disabled.")
        case .offlineOnly:
            await queueService.markBlockedByAuth(item, reason: "Offline-only mode.")
        case .unauthenticated:
            await queueService.markBlockedByAuth(item, reason: "Authentication required.")
        case .restoring:
            await queueService.markBlockedByAuth(item, reason: "Session restoring.")
        case .error(let message):
            await queueService.markBlockedByAuth(item, reason: message)
        }
    }
}
