#if canImport(SwiftData)
import Foundation
import SwiftData
import PT3Core

public actor SwiftDataLocalSyncQueueRepository: LocalSyncQueueRepository {
    private let container: ModelContainer

    public init(container: ModelContainer) {
        self.container = container
    }

    public func upsert(_ item: SyncQueueItem) async {
        do {
            let context = ModelContext(container)
            let models = try context.fetch(FetchDescriptor<PersistentSyncQueueItem>())
            for duplicate in models where duplicate.idempotencyKey == item.idempotencyKey && duplicate.id != item.id {
                context.delete(duplicate)
            }
            if let existing = models.first(where: { $0.id == item.id }) {
                existing.apply(item)
            } else {
                context.insert(PersistentSyncQueueItem(item: item))
            }
            try context.save()
        } catch {
            // Local workout writes must stay non-blocking even if sync persistence
            // temporarily fails. Diagnostics are handled by higher-level stores.
        }
    }

    public func item(id: EntityID) async -> SyncQueueItem? {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncQueueItem>())
                .first { $0.id == id }?
                .domainItem()
        } catch {
            return nil
        }
    }

    public func pending(now: Date) async -> [SyncQueueItem] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncQueueItem>())
                .compactMap { $0.domainItem() }
                .deduplicatedByIdempotency()
                .filter { ($0.status == .pending || $0.status == .waitingForRetry) && $0.nextAttemptAt <= now }
                .sorted { lhs, rhs in
                    if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                    return lhs.createdAt < rhs.createdAt
                }
        } catch {
            return []
        }
    }

    public func allItems() async -> [SyncQueueItem] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncQueueItem>())
                .compactMap { $0.domainItem() }
                .sorted { $0.createdAt < $1.createdAt }
        } catch {
            return []
        }
    }

    public func deleteItems(ids: [EntityID]) async {
        guard !ids.isEmpty else { return }
        do {
            let idSet = Set(ids)
            let context = ModelContext(container)
            for model in try context.fetch(FetchDescriptor<PersistentSyncQueueItem>()) where idSet.contains(model.id) {
                context.delete(model)
            }
            try context.save()
        } catch {
            // Deletion cleanup is best-effort and must not block local work.
        }
    }
}

public actor SwiftDataRemoteEntityMappingStore: RemoteEntityMappingStore {
    private let container: ModelContainer

    public init(container: ModelContainer) {
        self.container = container
    }

    public func upsert(_ mappings: [RemoteEntityMapping]) async {
        await upsert(mappings, userId: "", batchId: nil, now: Date())
    }

    public func upsert(_ mappings: [RemoteEntityMapping], userId: EntityID, batchId: EntityID?, now: Date = Date()) async {
        guard !mappings.isEmpty else { return }
        do {
            let context = ModelContext(container)
            let existing = try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>())
            for mapping in mappings {
                let id = PersistentRemoteEntityMapping.makeId(userId: userId, entityType: mapping.entityType, clientGeneratedId: mapping.clientGeneratedId)
                if let model = existing.first(where: { $0.id == id }) {
                    model.apply(mapping, batchId: batchId, now: now)
                } else {
                    context.insert(PersistentRemoteEntityMapping(userId: userId, mapping: mapping, batchId: batchId, now: now))
                }
            }
            try context.save()
        } catch {
            // Remote mapping persistence is best-effort; queue state remains local.
        }
    }

    public func mapping(entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping? {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>())
                .first { $0.entityType == entityType && $0.clientGeneratedId == clientGeneratedId }?
                .domainMapping()
        } catch {
            return nil
        }
    }

    public func mapping(userId: EntityID, entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping? {
        do {
            let id = PersistentRemoteEntityMapping.makeId(userId: userId, entityType: entityType, clientGeneratedId: clientGeneratedId)
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>())
                .first { $0.id == id }?
                .domainMapping()
        } catch {
            return nil
        }
    }

    public func mappings(userId: EntityID, batchId: EntityID) async -> [RemoteEntityMapping] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>())
                .filter { $0.userId == userId && ($0.firstSeenBatchId == batchId || $0.lastSeenBatchId == batchId) }
                .map { $0.domainMapping() }
        } catch {
            return []
        }
    }

    public func allMappings() async -> [RemoteEntityMapping] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>())
                .map { $0.domainMapping() }
                .sorted {
                    if $0.entityType != $1.entityType { return $0.entityType < $1.entityType }
                    return $0.clientGeneratedId < $1.clientGeneratedId
                }
        } catch {
            return []
        }
    }

    public func allMappings(userId: EntityID) async -> [RemoteEntityMapping] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>())
                .filter { $0.userId == userId }
                .map { $0.domainMapping() }
        } catch {
            return []
        }
    }

    public func deleteMappingsForUser(_ userId: EntityID) async {
        do {
            let context = ModelContext(container)
            for model in try context.fetch(FetchDescriptor<PersistentRemoteEntityMapping>()) where model.userId == userId {
                context.delete(model)
            }
            try context.save()
        } catch {
            // Best-effort privacy cleanup; callers should surface diagnostics.
        }
    }
}

public actor SwiftDataSyncBatchRunStore: SyncBatchRunStore {
    private let container: ModelContainer

    public init(container: ModelContainer) {
        self.container = container
    }

    public func createBatchRun(_ run: LocalSyncBatchRun) async -> LocalSyncBatchRun {
        await upsert(run)
        return run
    }

    public func markProcessing(id: EntityID, startedAt: Date) async {
        await mutate(id: id) { run in
            run.status = .processing
            run.startedAt = startedAt
            run.updatedAt = startedAt
        }
    }

    public func markSucceeded(id: EntityID, finishedAt: Date, responseHash: String?) async {
        await mutate(id: id) { run in
            run.status = .succeeded
            run.finishedAt = finishedAt
            run.responseHash = responseHash
            run.durationMs = durationMs(start: run.startedAt, end: finishedAt)
            run.updatedAt = finishedAt
        }
    }

    public func markFailed(id: EntityID, finishedAt: Date, errorCode: String?, errorMessage: String?, retryable: Bool) async {
        await mutate(id: id) { run in
            run.status = .failed
            run.finishedAt = finishedAt
            run.errorCode = errorCode
            run.errorMessage = errorMessage
            run.durationMs = durationMs(start: run.startedAt, end: finishedAt)
            run.updatedAt = finishedAt
        }
    }

    public func findByIdempotencyKey(_ idempotencyKey: String, userId: EntityID) async -> LocalSyncBatchRun? {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncBatchRun>())
                .first { $0.userId == userId && $0.idempotencyKey == idempotencyKey }?
                .domainRun()
        } catch {
            return nil
        }
    }

    public func recentRuns(userId: EntityID, limit: Int) async -> [LocalSyncBatchRun] {
        await runs(userId: userId, limit: limit) { _ in true }
    }

    public func failedRuns(userId: EntityID, limit: Int) async -> [LocalSyncBatchRun] {
        await runs(userId: userId, limit: limit) { $0.status == .failed }
    }

    private func upsert(_ run: LocalSyncBatchRun) async {
        do {
            let context = ModelContext(container)
            let existing = try context.fetch(FetchDescriptor<PersistentSyncBatchRun>())
            if let model = existing.first(where: { $0.id == run.id }) {
                model.apply(run)
            } else {
                context.insert(PersistentSyncBatchRun(run: run))
            }
            try context.save()
        } catch {
            // Batch run persistence is best-effort and must not block local sync state.
        }
    }

    private func mutate(id: EntityID, _ mutation: (inout LocalSyncBatchRun) -> Void) async {
        guard var run = await run(id: id) else { return }
        mutation(&run)
        await upsert(run)
    }

    private func run(id: EntityID) async -> LocalSyncBatchRun? {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncBatchRun>())
                .first { $0.id == id }?
                .domainRun()
        } catch {
            return nil
        }
    }

    private func runs(userId: EntityID, limit: Int, filter: (LocalSyncBatchRun) -> Bool) async -> [LocalSyncBatchRun] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncBatchRun>())
                .compactMap { $0.domainRun() }
                .filter { $0.userId == userId && filter($0) }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(max(0, limit))
                .map { $0 }
        } catch {
            return []
        }
    }
}

public actor SwiftDataSyncErrorLogStore: SyncErrorLogStore {
    private let container: ModelContainer

    public init(container: ModelContainer) {
        self.container = container
    }

    public func recordError(_ error: LocalSyncErrorLog) async {
        do {
            let context = ModelContext(container)
            context.insert(PersistentSyncErrorLog(error: error))
            try context.save()
        } catch {
            // Error logging is best-effort and must never block workout logging.
        }
    }

    public func recentErrors(userId: EntityID?, limit: Int) async -> [LocalSyncErrorLog] {
        do {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PersistentSyncErrorLog>())
                .compactMap { $0.domainError() }
                .filter { userId == nil || $0.userId == userId }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(max(0, limit))
                .map { $0 }
        } catch {
            return []
        }
    }

    public func deleteOldErrors(before date: Date) async -> Int {
        do {
            let context = ModelContext(container)
            let oldModels = try context.fetch(FetchDescriptor<PersistentSyncErrorLog>())
                .filter { $0.createdAt < date }
            for model in oldModels {
                context.delete(model)
            }
            try context.save()
            return oldModels.count
        } catch {
            return 0
        }
    }
}

private extension Array where Element == SyncQueueItem {
    func deduplicatedByIdempotency() -> [SyncQueueItem] {
        var latestByKey: [String: SyncQueueItem] = [:]
        for item in self {
            if let existing = latestByKey[item.idempotencyKey] {
                latestByKey[item.idempotencyKey] = existing.updatedAt >= item.updatedAt ? existing : item
            } else {
                latestByKey[item.idempotencyKey] = item
            }
        }
        return Array(latestByKey.values)
    }
}

private func durationMs(start: Date?, end: Date) -> Int? {
    guard let start else { return nil }
    return max(0, Int(end.timeIntervalSince(start) * 1_000))
}
#endif
