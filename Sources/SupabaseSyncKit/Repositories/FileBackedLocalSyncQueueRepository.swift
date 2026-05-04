import Foundation
import PT3Core

public actor FileBackedLocalSyncQueueRepository: LocalSyncQueueRepository {
    private let fileURL: URL
    private var itemsById: [EntityID: SyncQueueItem]
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(fileURL: URL) {
        self.fileURL = fileURL
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
        self.itemsById = Self.loadItems(from: fileURL, decoder: decoder)
    }

    public func upsert(_ item: SyncQueueItem) async {
        if let duplicate = itemsById.first(where: { $0.value.idempotencyKey == item.idempotencyKey && $0.key != item.id }) {
            itemsById.removeValue(forKey: duplicate.key)
        }
        itemsById[item.id] = item
        persist()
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
        persist()
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try encoder.encode(Array(itemsById.values))
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Queue persistence failures should be surfaced through diagnostics later,
            // but must not block the local workout write path.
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

    private static func loadItems(from fileURL: URL, decoder: JSONDecoder) -> [EntityID: SyncQueueItem] {
        guard let data = try? Data(contentsOf: fileURL),
              let items = try? decoder.decode([SyncQueueItem].self, from: data)
        else {
            return [:]
        }
        return Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
    }
}
