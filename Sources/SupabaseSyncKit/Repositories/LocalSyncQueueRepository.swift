import Foundation
import PT3Core

public protocol LocalSyncQueueRepository: Sendable {
    func upsert(_ item: SyncQueueItem) async
    func item(id: EntityID) async -> SyncQueueItem?
    func pending(now: Date) async -> [SyncQueueItem]
    func allItems() async -> [SyncQueueItem]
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
            .filter { $0.status == .pending && $0.nextAttemptAt <= now }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                return lhs.createdAt < rhs.createdAt
            }
    }

    public func allItems() async -> [SyncQueueItem] {
        Array(itemsById.values).sorted { $0.createdAt < $1.createdAt }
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
