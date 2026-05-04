import Foundation
import PT3Core

public protocol LocalSyncQueueRepository: Sendable {
    func upsert(_ item: SyncQueueItem) async
    func item(id: EntityID) async -> SyncQueueItem?
    func pending(now: Date) async -> [SyncQueueItem]
    func allItems() async -> [SyncQueueItem]
    func deleteItems(ids: [EntityID]) async
}

public actor InMemoryLocalSyncQueueRepository: LocalSyncQueueRepository {
    private var itemsById: [EntityID: SyncQueueItem] = [:]

    public init(items: [SyncQueueItem] = []) {
        for item in items {
            itemsById[item.id] = item
        }
    }

    public func upsert(_ item: SyncQueueItem) async {
        if let duplicate = itemsById.first(where: { $0.value.idempotencyKey == item.idempotencyKey && $0.key != item.id }) {
            itemsById.removeValue(forKey: duplicate.key)
        }
        itemsById[item.id] = item
    }

    public func item(id: EntityID) async -> SyncQueueItem? {
        itemsById[id]
    }

    public func pending(now: Date) async -> [SyncQueueItem] {
        uniqueByIdempotency(itemsById.values)
            .filter { ($0.status == .pending || $0.status == .waitingForRetry) && $0.nextAttemptAt <= now }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                return lhs.createdAt < rhs.createdAt
            }
    }

    public func allItems() async -> [SyncQueueItem] {
        Array(itemsById.values).sorted { $0.createdAt < $1.createdAt }
    }

    public func deleteItems(ids: [EntityID]) async {
        for id in ids {
            itemsById.removeValue(forKey: id)
        }
    }

    private func uniqueByIdempotency(_ items: Dictionary<EntityID, SyncQueueItem>.Values) -> [SyncQueueItem] {
        var latestByKey: [String: SyncQueueItem] = [:]
        for item in items {
            if let existing = latestByKey[item.idempotencyKey] {
                latestByKey[item.idempotencyKey] = existing.updatedAt >= item.updatedAt ? existing : item
            } else {
                latestByKey[item.idempotencyKey] = item
            }
        }
        return Array(latestByKey.values)
    }
}

public extension LocalSyncQueueRepository {
    func upsert(_ items: [SyncQueueItem]) async {
        for item in items {
            await upsert(item)
        }
    }

    func updateStatus(itemId: EntityID, status: SyncQueueStatus, now: Date = Date()) async {
        guard var item = await item(id: itemId) else { return }
        item.status = status
        item.updatedAt = now
        await upsert(item)
    }

    func dueRetryItems(now: Date = Date(), limit: Int = 50) async -> [SyncQueueItem] {
        let items = await allItems()
        return items
            .filter { $0.status == .waitingForRetry && $0.nextAttemptAt <= now }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                return lhs.nextAttemptAt < rhs.nextAttemptAt
            }
            .prefix(max(0, limit))
            .map { $0 }
    }

    func countByStatus() async -> [SyncQueueStatus: Int] {
        await allItems().reduce(into: [SyncQueueStatus: Int]()) { counts, item in
            counts[item.status, default: 0] += 1
        }
    }

    @discardableResult
    func resetInFlightOnLaunch(staleBefore: Date, now: Date = Date()) async -> Int {
        let items = await allItems()
        var resetCount = 0
        for var item in items where item.status == .inFlight && item.updatedAt <= staleBefore {
            item.status = item.attemptCount > 0 ? .waitingForRetry : .pending
            item.nextAttemptAt = max(item.nextAttemptAt, now)
            item.updatedAt = now
            item.lastErrorCode = "stale_in_flight_reset"
            item.lastErrorMessage = "Reset stale in-flight sync item after app launch."
            item.lastError = item.lastErrorMessage
            await upsert(item)
            resetCount += 1
        }
        return resetCount
    }

    @discardableResult
    func coalesceDuplicateItems() async -> Int {
        let items = await allItems()
        let grouped = Dictionary(grouping: items, by: \.idempotencyKey)
        var removedIds: [EntityID] = []
        for duplicates in grouped.values where duplicates.count > 1 {
            let keep = duplicates.max { lhs, rhs in
                if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
                return lhs.createdAt < rhs.createdAt
            }
            removedIds.append(contentsOf: duplicates.filter { $0.id != keep?.id }.map(\.id))
        }
        await deleteItems(ids: removedIds)
        return removedIds.count
    }

    @discardableResult
    func deleteSucceededOlderThan(_ date: Date) async -> Int {
        let ids = await allItems()
            .filter { $0.status == .succeeded && ($0.completedAt ?? $0.updatedAt) < date }
            .map(\.id)
        await deleteItems(ids: ids)
        return ids.count
    }
}
