import Foundation
import PT3Core

public struct SyncConflictRecord<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    public var value: Value
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(value: Value, updatedAt: Date, deletedAt: Date? = nil) {
        self.value = value
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

public struct SyncConflictResolution<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    public var value: Value
    public var warnings: [String]

    public init(value: Value, warnings: [String] = []) {
        self.value = value
        self.warnings = warnings
    }
}
