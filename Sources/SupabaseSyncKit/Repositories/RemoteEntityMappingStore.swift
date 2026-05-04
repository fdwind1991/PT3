import Foundation
import PT3Core

public protocol RemoteEntityMappingStore: Sendable {
    func upsert(_ mappings: [RemoteEntityMapping]) async
    func upsert(_ mappings: [RemoteEntityMapping], userId: EntityID, batchId: EntityID?, now: Date) async
    func mapping(entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping?
    func mapping(userId: EntityID, entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping?
    func mappings(userId: EntityID, batchId: EntityID) async -> [RemoteEntityMapping]
    func allMappings() async -> [RemoteEntityMapping]
    func allMappings(userId: EntityID) async -> [RemoteEntityMapping]
    func deleteMappingsForUser(_ userId: EntityID) async
}

public extension RemoteEntityMappingStore {
    func upsert(_ mappings: [RemoteEntityMapping], userId: EntityID, batchId: EntityID?, now: Date = Date()) async {
        await upsert(mappings)
    }

    func mapping(userId: EntityID, entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping? {
        await mapping(entityType: entityType, clientGeneratedId: clientGeneratedId)
    }

    func mappings(userId: EntityID, batchId: EntityID) async -> [RemoteEntityMapping] {
        await allMappings(userId: userId).filter { _ in true }
    }

    func allMappings(userId: EntityID) async -> [RemoteEntityMapping] {
        await allMappings()
    }

    func deleteMappingsForUser(_ userId: EntityID) async {}
}

public actor InMemoryRemoteEntityMappingStore: RemoteEntityMappingStore {
    private var mappingsByKey: [String: RemoteEntityMapping] = [:]

    public init(mappings: [RemoteEntityMapping] = []) {
        for mapping in mappings {
            mappingsByKey[Self.key(entityType: mapping.entityType, clientGeneratedId: mapping.clientGeneratedId)] = mapping
        }
    }

    public func upsert(_ mappings: [RemoteEntityMapping]) async {
        for mapping in mappings {
            mappingsByKey[Self.key(entityType: mapping.entityType, clientGeneratedId: mapping.clientGeneratedId)] = mapping
        }
    }

    public func upsert(_ mappings: [RemoteEntityMapping], userId: EntityID, batchId: EntityID?, now: Date = Date()) async {
        await upsert(mappings)
    }

    public func mapping(entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping? {
        mappingsByKey[Self.key(entityType: entityType, clientGeneratedId: clientGeneratedId)]
    }

    public func mapping(userId: EntityID, entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping? {
        await mapping(entityType: entityType, clientGeneratedId: clientGeneratedId)
    }

    public func mappings(userId: EntityID, batchId: EntityID) async -> [RemoteEntityMapping] {
        await allMappings()
    }

    public func allMappings() async -> [RemoteEntityMapping] {
        Array(mappingsByKey.values).sorted {
            if $0.entityType != $1.entityType { return $0.entityType < $1.entityType }
            return $0.clientGeneratedId < $1.clientGeneratedId
        }
    }

    public func allMappings(userId: EntityID) async -> [RemoteEntityMapping] {
        await allMappings()
    }

    public func deleteMappingsForUser(_ userId: EntityID) async {
        mappingsByKey.removeAll()
    }

    private static func key(entityType: String, clientGeneratedId: EntityID) -> String {
        "\(entityType):\(clientGeneratedId)"
    }
}
