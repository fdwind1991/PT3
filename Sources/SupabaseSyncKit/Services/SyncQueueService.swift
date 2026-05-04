import Foundation
import PT3Core

public struct SyncQueueService: Sendable {
    private let repository: any LocalSyncQueueRepository
    private let consentService: SyncConsentService
    private let retryScheduler: SyncRetryScheduler
    private let configuration: SupabaseSyncConfiguration
    private let encoder: JSONEncoder
    private let workoutMapper: WorkoutSyncMapper

    public init(
        repository: any LocalSyncQueueRepository,
        consentService: SyncConsentService = SyncConsentService(),
        retryScheduler: SyncRetryScheduler = SyncRetryScheduler(),
        configuration: SupabaseSyncConfiguration = .standard,
        workoutMapper: WorkoutSyncMapper = WorkoutSyncMapper()
    ) {
        self.repository = repository
        self.consentService = consentService
        self.retryScheduler = retryScheduler
        self.configuration = configuration
        self.workoutMapper = workoutMapper

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder
    }

    @discardableResult
    public func enqueuePayload<Payload: Encodable & Sendable>(
        userId: EntityID,
        entityType: SupabaseSyncEntityType,
        entityClientId: EntityID,
        operation: SupabaseSyncOperation = .upsert,
        payload: Payload,
        consent: SyncConsentState,
        requiresHealthDataConsent: Bool = false,
        requiresPersonalizationCloudConsent: Bool = false,
        now: Date = Date()
    ) async throws -> SyncQueueMutationResult {
        let data = try encoder.encode(payload)
        var item = SyncQueueItem(
            userId: userId,
            entityType: entityType,
            entityClientId: entityClientId,
            operation: operation,
            payloadJSON: data,
            priority: configuration.priority(for: entityType),
            createdAt: now,
            updatedAt: now,
            nextAttemptAt: now,
            requiresHealthDataConsent: requiresHealthDataConsent,
            requiresPersonalizationCloudConsent: requiresPersonalizationCloudConsent
        )

        let decision = consentService.decision(for: item, consent: consent)
        if !decision.allowed {
            item.status = .blockedByConsent
            item.lastError = decision.reason
        }

        await repository.upsert(item)
        return SyncQueueMutationResult(item: item, blockedReason: decision.reason)
    }

    @discardableResult
    public func enqueueWorkoutSession(_ session: WorkoutSession, consent: SyncConsentState, now: Date = Date()) async throws -> SyncQueueMutationResult {
        let dto = workoutMapper.sessionDTO(from: session)
        return try await enqueuePayload(
            userId: session.userId,
            entityType: .workoutSession,
            entityClientId: session.syncMetadata.clientGeneratedId,
            payload: dto,
            consent: consent,
            now: now
        )
    }

    @discardableResult
    public func enqueueWorkoutExercise(_ exercise: WorkoutExercise, userId: EntityID, sessionClientId: EntityID, consent: SyncConsentState, now: Date = Date()) async throws -> SyncQueueMutationResult {
        let dto = workoutMapper.exerciseDTO(from: exercise, userId: userId, sessionClientId: sessionClientId)
        return try await enqueuePayload(
            userId: userId,
            entityType: .workoutExercise,
            entityClientId: dto.clientGeneratedId,
            payload: dto,
            consent: consent,
            now: now
        )
    }

    @discardableResult
    public func enqueueWorkoutSet(_ set: WorkoutSet, userId: EntityID, consent: SyncConsentState, now: Date = Date()) async throws -> SyncQueueMutationResult {
        let dto = workoutMapper.setDTO(from: set, userId: userId)
        return try await enqueuePayload(
            userId: userId,
            entityType: .workoutSet,
            entityClientId: set.syncMetadata.clientGeneratedId,
            payload: dto,
            consent: consent,
            now: now
        )
    }

    public func pendingItems(now: Date = Date()) async -> [SyncQueueItem] {
        await repository.pending(now: now)
    }

    public func batchableWorkoutItems(for session: WorkoutSession, now: Date = Date()) async -> [SyncQueueItem] {
        let pending = await repository.pending(now: now)
        let sessionClientId = session.syncMetadata.clientGeneratedId
        let exerciseClientIds = Set(session.exercises.map(\.id))
        let setClientIds = Set(session.exercises.flatMap { $0.actualSets.map(\.syncMetadata.clientGeneratedId) })

        return pending.filter { item in
            guard item.userId == session.userId else { return false }
            switch item.entityType {
            case .workoutSession:
                return item.entityClientId == sessionClientId
            case .workoutExercise:
                return exerciseClientIds.contains(item.entityClientId)
            case .workoutSet:
                return setClientIds.contains(item.entityClientId)
            default:
                return false
            }
        }
    }

    public func markInFlight(_ item: SyncQueueItem, now: Date = Date()) async {
        var updated = item
        updated.status = .inFlight
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markSucceeded(_ item: SyncQueueItem, now: Date = Date()) async {
        var updated = item
        updated.status = .succeeded
        updated.lastError = nil
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markSucceeded(_ items: [SyncQueueItem], now: Date = Date()) async {
        for item in items {
            await markSucceeded(item, now: now)
        }
    }

    public func markFailed(_ item: SyncQueueItem, error: Error, now: Date = Date()) async {
        var updated = item
        updated.attemptCount += 1
        updated.status = retryScheduler.shouldStopRetrying(afterAttemptCount: updated.attemptCount) ? .failed : .pending
        updated.nextAttemptAt = retryScheduler.nextAttemptDate(afterAttemptCount: updated.attemptCount, from: now)
        updated.lastError = String(describing: error)
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markFailed(_ items: [SyncQueueItem], error: Error, now: Date = Date()) async {
        for item in items {
            await markFailed(item, error: error, now: now)
        }
    }

    public func markNonRetryableFailed(_ item: SyncQueueItem, reason: String, now: Date = Date()) async {
        var updated = item
        updated.attemptCount += 1
        updated.status = .failed
        updated.lastError = reason
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markNonRetryableFailed(_ items: [SyncQueueItem], reason: String, now: Date = Date()) async {
        for item in items {
            await markNonRetryableFailed(item, reason: reason, now: now)
        }
    }

    public func markBlockedByAuth(_ item: SyncQueueItem, reason: String, now: Date = Date()) async {
        var updated = item
        updated.status = .blockedByAuth
        updated.lastError = reason
        updated.updatedAt = now
        await repository.upsert(updated)
    }
}
