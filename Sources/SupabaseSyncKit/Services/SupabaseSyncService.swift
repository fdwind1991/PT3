import Foundation

public struct SupabaseSyncService: Sendable {
    private let queueService: SyncQueueService
    private let remoteRepository: any RemoteSyncRepository
    private let authProvider: any SupabaseAuthStateProviding
    private let consentService: SyncConsentService

    public init(
        queueService: SyncQueueService,
        remoteRepository: any RemoteSyncRepository,
        authProvider: any SupabaseAuthStateProviding,
        consentService: SyncConsentService = SyncConsentService()
    ) {
        self.queueService = queueService
        self.remoteRepository = remoteRepository
        self.authProvider = authProvider
        self.consentService = consentService
    }

    @discardableResult
    public func flushPending(consent: SyncConsentState, now: Date = Date()) async -> [SyncQueueMutationResult] {
        let authState = await authProvider.currentAuthState()
        let pending = await queueService.pendingItems(now: now)
        guard !pending.isEmpty else { return [] }

        var ready: [SyncQueueItem] = []
        var results: [SyncQueueMutationResult] = []

        for item in pending {
            let decision = consentService.decision(for: item, consent: consent)
            guard decision.allowed else {
                results.append(SyncQueueMutationResult(item: item, blockedReason: decision.reason))
                continue
            }

            switch authState {
            case .authenticated:
                ready.append(item)
            case .tokenExpired:
                await queueService.markBlockedByAuth(item, reason: "Supabase token expired.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase token expired."))
            case .unauthenticated:
                await queueService.markBlockedByAuth(item, reason: "Supabase user is not authenticated.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Supabase user is not authenticated."))
            case .offlineOnly, .syncDisabled:
                await queueService.markBlockedByAuth(item, reason: "Remote sync is disabled.", now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: "Remote sync is disabled."))
            case .error(let message):
                await queueService.markBlockedByAuth(item, reason: message, now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: message))
            }
        }

        guard !ready.isEmpty else { return results }

        for item in ready {
            await queueService.markInFlight(item, now: now)
        }

        do {
            let result = try await remoteRepository.upsertQueueItems(ready, authState: authState)
            let accepted = Set(result.acceptedIdempotencyKeys)
            for item in ready {
                if accepted.isEmpty || accepted.contains(item.idempotencyKey) {
                    await queueService.markSucceeded(item, now: result.serverTime)
                    results.append(SyncQueueMutationResult(item: item))
                }
            }
        } catch {
            for item in ready {
                await queueService.markFailed(item, error: error, now: now)
                results.append(SyncQueueMutationResult(item: item, blockedReason: String(describing: error)))
            }
        }

        return results
    }
}
