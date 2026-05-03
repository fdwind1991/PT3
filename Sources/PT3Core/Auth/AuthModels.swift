import Foundation

public struct AuthSession: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var accessToken: String
    public var expiresAt: Date

    public init(userId: EntityID, accessToken: String, expiresAt: Date) {
        self.userId = userId
        self.accessToken = accessToken
        self.expiresAt = expiresAt
    }

    public var isExpired: Bool {
        Date() >= expiresAt
    }
}

public protocol AuthTokenProvider: Sendable {
    func accessToken() async -> String?
}
