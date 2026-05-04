import Foundation
import PT3Core

public protocol RemoteEntityMappingStore: Sendable {
    func upsert(_ mappings: [RemoteEntityMapping]) async
    func mapping(entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping?
    func allMappings() async -> [RemoteEntityMapping]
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

    public func mapping(entityType: String, clientGeneratedId: EntityID) async -> RemoteEntityMapping? {
        mappingsByKey[Self.key(entityType: entityType, clientGeneratedId: clientGeneratedId)]
    }

    public func allMappings() async -> [RemoteEntityMapping] {
        Array(mappingsByKey.values).sorted {
            if $0.entityType != $1.entityType { return $0.entityType < $1.entityType }
            return $0.clientGeneratedId < $1.clientGeneratedId
        }
    }

    private static func key(entityType: String, clientGeneratedId: EntityID) -> String {
        "\(entityType):\(clientGeneratedId)"
    }
}
