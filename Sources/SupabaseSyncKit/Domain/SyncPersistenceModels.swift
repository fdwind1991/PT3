import Foundation
import PT3Core

public enum LocalSyncBatchRunStatus: String, Codable, CaseIterable, Sendable {
    case received
    case processing
    case succeeded
    case failed
    case duplicate
}

public struct LocalSyncBatchRun: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var batchId: EntityID
    public var idempotencyKey: String
    public var status: LocalSyncBatchRunStatus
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

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        batchId: EntityID,
        idempotencyKey: String,
        status: LocalSyncBatchRunStatus = .received,
        entityCount: Int = 0,
        sessionCount: Int = 0,
        exerciseCount: Int = 0,
        setCount: Int = 0,
        startedAt: Date? = nil,
        finishedAt: Date? = nil,
        durationMs: Int? = nil,
        errorCode: String? = nil,
        errorMessage: String? = nil,
        requestHash: String? = nil,
        responseHash: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.batchId = batchId
        self.idempotencyKey = idempotencyKey
        self.status = status
        self.entityCount = entityCount
        self.sessionCount = sessionCount
        self.exerciseCount = exerciseCount
        self.setCount = setCount
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.durationMs = durationMs
        self.errorCode = errorCode
        self.errorMessage = errorMessage
        self.requestHash = requestHash
        self.responseHash = responseHash
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public enum SyncErrorScope: String, Codable, CaseIterable, Sendable {
    case validation
    case auth
    case rls
    case database
    case mapping
    case idempotency
    case network
    case config
    case consent
    case unknown
}

public struct LocalSyncErrorLog: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID?
    public var batchId: EntityID?
    public var entityType: String?
    public var entityClientId: EntityID?
    public var errorScope: SyncErrorScope
    public var errorCode: String?
    public var errorMessage: String?
    public var retryable: Bool
    public var createdAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID? = nil,
        batchId: EntityID? = nil,
        entityType: String? = nil,
        entityClientId: EntityID? = nil,
        errorScope: SyncErrorScope = .unknown,
        errorCode: String? = nil,
        errorMessage: String? = nil,
        retryable: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.batchId = batchId
        self.entityType = entityType
        self.entityClientId = entityClientId
        self.errorScope = errorScope
        self.errorCode = errorCode
        self.errorMessage = errorMessage
        self.retryable = retryable
        self.createdAt = createdAt
    }
}

public protocol SyncBatchRunStore: Sendable {
    @discardableResult
    func createBatchRun(_ run: LocalSyncBatchRun) async -> LocalSyncBatchRun
    func markProcessing(id: EntityID, startedAt: Date) async
    func markSucceeded(id: EntityID, finishedAt: Date, responseHash: String?) async
    func markFailed(id: EntityID, finishedAt: Date, errorCode: String?, errorMessage: String?, retryable: Bool) async
    func findByIdempotencyKey(_ idempotencyKey: String, userId: EntityID) async -> LocalSyncBatchRun?
    func recentRuns(userId: EntityID, limit: Int) async -> [LocalSyncBatchRun]
    func failedRuns(userId: EntityID, limit: Int) async -> [LocalSyncBatchRun]
}

public protocol SyncErrorLogStore: Sendable {
    func recordError(_ error: LocalSyncErrorLog) async
    func recentErrors(userId: EntityID?, limit: Int) async -> [LocalSyncErrorLog]
    func deleteOldErrors(before date: Date) async -> Int
}

public actor InMemorySyncBatchRunStore: SyncBatchRunStore {
    private var runs: [EntityID: LocalSyncBatchRun] = [:]

    public init() {}

    public func createBatchRun(_ run: LocalSyncBatchRun) async -> LocalSyncBatchRun {
        runs[run.id] = run
        return run
    }

    public func markProcessing(id: EntityID, startedAt: Date) async {
        guard var run = runs[id] else { return }
        run.status = .processing
        run.startedAt = startedAt
        run.updatedAt = startedAt
        runs[id] = run
    }

    public func markSucceeded(id: EntityID, finishedAt: Date, responseHash: String?) async {
        guard var run = runs[id] else { return }
        run.status = .succeeded
        run.finishedAt = finishedAt
        run.responseHash = responseHash
        run.durationMs = durationMs(start: run.startedAt, end: finishedAt)
        run.updatedAt = finishedAt
        runs[id] = run
    }

    public func markFailed(id: EntityID, finishedAt: Date, errorCode: String?, errorMessage: String?, retryable: Bool) async {
        guard var run = runs[id] else { return }
        run.status = .failed
        run.finishedAt = finishedAt
        run.errorCode = errorCode
        run.errorMessage = errorMessage
        run.durationMs = durationMs(start: run.startedAt, end: finishedAt)
        run.updatedAt = finishedAt
        runs[id] = run
    }

    public func findByIdempotencyKey(_ idempotencyKey: String, userId: EntityID) async -> LocalSyncBatchRun? {
        runs.values.first { $0.userId == userId && $0.idempotencyKey == idempotencyKey }
    }

    public func recentRuns(userId: EntityID, limit: Int) async -> [LocalSyncBatchRun] {
        runs.values
            .filter { $0.userId == userId }
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(max(0, limit))
            .map { $0 }
    }

    public func failedRuns(userId: EntityID, limit: Int) async -> [LocalSyncBatchRun] {
        runs.values
            .filter { $0.userId == userId && $0.status == .failed }
            .sorted { $0.updatedAt > $1.updatedAt }
            .prefix(max(0, limit))
            .map { $0 }
    }

    private func durationMs(start: Date?, end: Date) -> Int? {
        guard let start else { return nil }
        return max(0, Int(end.timeIntervalSince(start) * 1_000))
    }
}

public actor InMemorySyncErrorLogStore: SyncErrorLogStore {
    private var errors: [EntityID: LocalSyncErrorLog] = [:]

    public init() {}

    public func recordError(_ error: LocalSyncErrorLog) async {
        errors[error.id] = error
    }

    public func recentErrors(userId: EntityID?, limit: Int) async -> [LocalSyncErrorLog] {
        errors.values
            .filter { userId == nil || $0.userId == userId }
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(max(0, limit))
            .map { $0 }
    }

    public func deleteOldErrors(before date: Date) async -> Int {
        let oldIds = errors.values.filter { $0.createdAt < date }.map(\.id)
        for id in oldIds {
            errors.removeValue(forKey: id)
        }
        return oldIds.count
    }
}
