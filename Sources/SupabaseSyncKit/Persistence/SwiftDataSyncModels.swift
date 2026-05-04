#if canImport(SwiftData)
import Foundation
import SwiftData
import PT3Core

@Model
public final class PersistentSyncQueueItem {
    @Attribute(.unique) public var id: String
    public var userId: String
    public var entityType: String
    public var entityClientId: String
    public var operation: String
    public var payloadJSON: Data
    public var idempotencyKey: String
    public var batchId: String?
    public var sessionClientId: String?
    public var priority: Int
    public var status: String
    public var requiresHealthDataConsent: Bool
    public var requiresPersonalizationCloudConsent: Bool
    public var createdAt: Date
    public var updatedAt: Date
    public var nextAttemptAt: Date
    public var attemptCount: Int
    public var lastErrorCode: String?
    public var lastErrorMessage: String?
    public var retryable: Bool
    public var sourceDeviceId: String?
    public var completedAt: Date?

    public init(item: SyncQueueItem) {
        id = item.id
        userId = item.userId
        entityType = item.entityType.rawValue
        entityClientId = item.entityClientId
        operation = item.operation.rawValue
        payloadJSON = item.payloadJSON
        idempotencyKey = item.idempotencyKey
        batchId = item.batchId
        sessionClientId = item.sessionClientId
        priority = item.priority
        status = item.status.rawValue
        requiresHealthDataConsent = item.requiresHealthDataConsent
        requiresPersonalizationCloudConsent = item.requiresPersonalizationCloudConsent
        createdAt = item.createdAt
        updatedAt = item.updatedAt
        nextAttemptAt = item.nextAttemptAt
        attemptCount = item.attemptCount
        lastErrorCode = item.lastErrorCode
        lastErrorMessage = item.lastErrorMessage ?? item.lastError
        retryable = item.retryable
        sourceDeviceId = item.sourceDeviceId
        completedAt = item.completedAt
    }

    public func apply(_ item: SyncQueueItem) {
        userId = item.userId
        entityType = item.entityType.rawValue
        entityClientId = item.entityClientId
        operation = item.operation.rawValue
        payloadJSON = item.payloadJSON
        idempotencyKey = item.idempotencyKey
        batchId = item.batchId
        sessionClientId = item.sessionClientId
        priority = item.priority
        status = item.status.rawValue
        requiresHealthDataConsent = item.requiresHealthDataConsent
        requiresPersonalizationCloudConsent = item.requiresPersonalizationCloudConsent
        createdAt = item.createdAt
        updatedAt = item.updatedAt
        nextAttemptAt = item.nextAttemptAt
        attemptCount = item.attemptCount
        lastErrorCode = item.lastErrorCode
        lastErrorMessage = item.lastErrorMessage ?? item.lastError
        retryable = item.retryable
        sourceDeviceId = item.sourceDeviceId
        completedAt = item.completedAt
    }

    public func domainItem() -> SyncQueueItem? {
        guard let entityType = SupabaseSyncEntityType(rawValue: entityType),
              let operation = SupabaseSyncOperation(rawValue: operation),
              let status = SyncQueueStatus(rawValue: status)
        else { return nil }

        return SyncQueueItem(
            id: id,
            userId: userId,
            entityType: entityType,
            entityClientId: entityClientId,
            operation: operation,
            payloadJSON: payloadJSON,
            idempotencyKey: idempotencyKey,
            batchId: batchId,
            sessionClientId: sessionClientId,
            priority: priority,
            createdAt: createdAt,
            updatedAt: updatedAt,
            nextAttemptAt: nextAttemptAt,
            attemptCount: attemptCount,
            lastError: lastErrorMessage,
            lastErrorCode: lastErrorCode,
            lastErrorMessage: lastErrorMessage,
            status: status,
            requiresHealthDataConsent: requiresHealthDataConsent,
            requiresPersonalizationCloudConsent: requiresPersonalizationCloudConsent,
            retryable: retryable,
            sourceDeviceId: sourceDeviceId,
            completedAt: completedAt
        )
    }
}

@Model
public final class PersistentRemoteEntityMapping {
    @Attribute(.unique) public var id: String
    public var userId: String
    public var entityType: String
    public var clientGeneratedId: String
    public var remoteId: String
    public var firstSeenBatchId: String?
    public var lastSeenBatchId: String?
    public var createdAt: Date
    public var updatedAt: Date
    public var lastSyncedAt: Date?

    public init(userId: String, mapping: RemoteEntityMapping, batchId: String? = nil, now: Date = Date()) {
        id = Self.makeId(userId: userId, entityType: mapping.entityType, clientGeneratedId: mapping.clientGeneratedId)
        self.userId = userId
        entityType = mapping.entityType
        clientGeneratedId = mapping.clientGeneratedId
        remoteId = mapping.remoteId
        firstSeenBatchId = batchId
        lastSeenBatchId = batchId
        createdAt = now
        updatedAt = now
        lastSyncedAt = mapping.updatedAt ?? now
    }

    public static func makeId(userId: String, entityType: String, clientGeneratedId: String) -> String {
        "\(userId):\(entityType):\(clientGeneratedId)"
    }

    public func apply(_ mapping: RemoteEntityMapping, batchId: String?, now: Date) {
        remoteId = mapping.remoteId
        if firstSeenBatchId == nil { firstSeenBatchId = batchId }
        lastSeenBatchId = batchId ?? lastSeenBatchId
        updatedAt = now
        lastSyncedAt = mapping.updatedAt ?? now
    }

    public func domainMapping() -> RemoteEntityMapping {
        RemoteEntityMapping(entityType: entityType, clientGeneratedId: clientGeneratedId, remoteId: remoteId, updatedAt: lastSyncedAt)
    }
}

@Model
public final class PersistentSyncBatchRun {
    @Attribute(.unique) public var id: String
    public var userId: String
    public var batchId: String
    public var idempotencyKey: String
    public var status: String
    public var entityCount: Int
    public var sessionCount: Int
    public var exerciseCount: Int
    public var setCount: Int
    public var startedAt: Date?
    public var finishedAt: Date?
    public var durationMs: Int?
    public var errorCode: String?
    public var errorMessage: String?
    public var requestHash: String?
    public var responseHash: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(run: LocalSyncBatchRun) {
        id = run.id
        userId = run.userId
        batchId = run.batchId
        idempotencyKey = run.idempotencyKey
        status = run.status.rawValue
        entityCount = run.entityCount
        sessionCount = run.sessionCount
        exerciseCount = run.exerciseCount
        setCount = run.setCount
        startedAt = run.startedAt
        finishedAt = run.finishedAt
        durationMs = run.durationMs
        errorCode = run.errorCode
        errorMessage = run.errorMessage
        requestHash = run.requestHash
        responseHash = run.responseHash
        createdAt = run.createdAt
        updatedAt = run.updatedAt
    }

    public func apply(_ run: LocalSyncBatchRun) {
        userId = run.userId
        batchId = run.batchId
        idempotencyKey = run.idempotencyKey
        status = run.status.rawValue
        entityCount = run.entityCount
        sessionCount = run.sessionCount
        exerciseCount = run.exerciseCount
        setCount = run.setCount
        startedAt = run.startedAt
        finishedAt = run.finishedAt
        durationMs = run.durationMs
        errorCode = run.errorCode
        errorMessage = run.errorMessage
        requestHash = run.requestHash
        responseHash = run.responseHash
        updatedAt = run.updatedAt
    }

    public func domainRun() -> LocalSyncBatchRun? {
        guard let status = LocalSyncBatchRunStatus(rawValue: status) else { return nil }
        return LocalSyncBatchRun(
            id: id,
            userId: userId,
            batchId: batchId,
            idempotencyKey: idempotencyKey,
            status: status,
            entityCount: entityCount,
            sessionCount: sessionCount,
            exerciseCount: exerciseCount,
            setCount: setCount,
            startedAt: startedAt,
            finishedAt: finishedAt,
            durationMs: durationMs,
            errorCode: errorCode,
            errorMessage: errorMessage,
            requestHash: requestHash,
            responseHash: responseHash,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}

@Model
public final class PersistentSyncErrorLog {
    @Attribute(.unique) public var id: String
    public var userId: String?
    public var batchId: String?
    public var entityType: String?
    public var entityClientId: String?
    public var errorScope: String
    public var errorCode: String?
    public var errorMessage: String?
    public var retryable: Bool
    public var createdAt: Date

    public init(error: LocalSyncErrorLog) {
        id = error.id
        userId = error.userId
        batchId = error.batchId
        entityType = error.entityType
        entityClientId = error.entityClientId
        errorScope = error.errorScope.rawValue
        errorCode = error.errorCode
        errorMessage = error.errorMessage
        retryable = error.retryable
        createdAt = error.createdAt
    }

    public func domainError() -> LocalSyncErrorLog? {
        guard let scope = SyncErrorScope(rawValue: errorScope) else { return nil }
        return LocalSyncErrorLog(
            id: id,
            userId: userId,
            batchId: batchId,
            entityType: entityType,
            entityClientId: entityClientId,
            errorScope: scope,
            errorCode: errorCode,
            errorMessage: errorMessage,
            retryable: retryable,
            createdAt: createdAt
        )
    }
}

public enum SwiftDataSyncModelContainerFactory {
    public static func makeModelContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([
            PersistentSyncQueueItem.self,
            PersistentRemoteEntityMapping.self,
            PersistentSyncBatchRun.self,
            PersistentSyncErrorLog.self
        ])
        return try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)]
        )
    }
}
#endif
