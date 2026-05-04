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
        sessionClientId: EntityID? = nil,
        sourceDeviceId: EntityID? = nil,
        now: Date = Date()
    ) async throws -> SyncQueueMutationResult {
        let data = try encoder.encode(payload)
        var item = SyncQueueItem(
            userId: userId,
            entityType: entityType,
            entityClientId: entityClientId,
            operation: operation,
            payloadJSON: data,
            sessionClientId: sessionClientId,
            priority: configuration.priority(for: entityType),
            createdAt: now,
            updatedAt: now,
            nextAttemptAt: now,
            requiresHealthDataConsent: requiresHealthDataConsent,
            requiresPersonalizationCloudConsent: requiresPersonalizationCloudConsent,
            sourceDeviceId: sourceDeviceId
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
            sessionClientId: session.syncMetadata.clientGeneratedId,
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
            sessionClientId: sessionClientId,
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

    public func allItems() async -> [SyncQueueItem] {
        await repository.allItems()
    }

    public func dueRetryItems(now: Date = Date(), limit: Int = 50) async -> [SyncQueueItem] {
        await repository.dueRetryItems(now: now, limit: limit)
    }

    public func batchableWorkoutItems(sessionClientId: EntityID, now: Date = Date()) async -> [SyncQueueItem] {
        let pending = await repository.pending(now: now)
        let exerciseClientIds = Set(pending.compactMap { item -> EntityID? in
            item.entityType == .workoutExercise && item.sessionClientId == sessionClientId ? item.entityClientId : nil
        })

        return pending.filter { item in
            switch item.entityType {
            case .workoutSession:
                return item.entityClientId == sessionClientId
            case .workoutExercise:
                return item.sessionClientId == sessionClientId
            case .workoutSet:
                return exerciseClientIds.contains(decodedWorkoutExerciseClientId(from: item))
            default:
                return false
            }
        }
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
        updated.lastErrorCode = nil
        updated.lastErrorMessage = nil
        updated.retryable = false
        updated.completedAt = now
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
        let shouldStop = retryScheduler.shouldStopRetrying(afterAttemptCount: updated.attemptCount)
        updated.status = shouldStop ? .failed : .waitingForRetry
        updated.nextAttemptAt = retryScheduler.nextAttemptDate(afterAttemptCount: updated.attemptCount, from: now)
        updated.retryable = !shouldStop
        updated.lastErrorCode = syncErrorCode(for: error)
        updated.lastErrorMessage = String(describing: error)
        updated.lastError = updated.lastErrorMessage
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
        updated.retryable = false
        updated.lastErrorCode = reason
        updated.lastErrorMessage = reason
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
        updated.retryable = true
        updated.lastErrorCode = "blocked_by_auth"
        updated.lastErrorMessage = reason
        updated.lastError = reason
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markBlockedByConfig(_ item: SyncQueueItem, reason: String, now: Date = Date()) async {
        var updated = item
        updated.status = .blockedByConfig
        updated.retryable = true
        updated.lastErrorCode = "blocked_by_config"
        updated.lastErrorMessage = reason
        updated.lastError = reason
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markBlockedByConsent(_ item: SyncQueueItem, reason: String, now: Date = Date()) async {
        var updated = item
        updated.status = .blockedByConsent
        updated.retryable = true
        updated.lastErrorCode = "blocked_by_consent"
        updated.lastErrorMessage = reason
        updated.lastError = reason
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markPending(_ item: SyncQueueItem, now: Date = Date()) async {
        var updated = item
        updated.status = .pending
        updated.retryable = true
        updated.nextAttemptAt = now
        updated.updatedAt = now
        await repository.upsert(updated)
    }

    public func markBatchReady(sessionClientId: EntityID, userId: EntityID, batchId: EntityID = UUID().uuidString, now: Date = Date()) async {
        let items = await repository.allItems()
        for var item in items where item.userId == userId && (item.sessionClientId == sessionClientId || item.entityClientId == sessionClientId) {
            item.batchId = batchId
            item.updatedAt = now
            await repository.upsert(item)
        }
    }

    private func decodedWorkoutExerciseClientId(from item: SyncQueueItem) -> EntityID {
        guard item.entityType == .workoutSet,
              let dto = try? JSONDecoder.pt3SyncQueueDecoder.decode(SupabaseWorkoutSetDTO.self, from: item.payloadJSON)
        else { return "" }
        return dto.workoutExerciseClientId
    }

    private func syncErrorCode(for error: Error) -> String {
        if let syncError = error as? SupabaseSyncError {
            switch syncError {
            case .syncDisabled: return "sync_disabled"
            case .unauthenticated: return "unauthenticated"
            case .tokenExpired: return "token_expired"
            case .missingConfiguration: return "missing_configuration"
            case .consentRequired: return "consent_required"
            case .encodingFailed: return "encoding_failed"
            case .networkUnavailable: return "network_unavailable"
            case .remoteRejected: return "remote_rejected"
            case .remoteValidationFailed: return "remote_validation_failed"
            case .remoteRetryableFailure: return "remote_retryable_failure"
            }
        }
        return "sync_error"
    }
}

private extension JSONDecoder {
    static var pt3SyncQueueDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
