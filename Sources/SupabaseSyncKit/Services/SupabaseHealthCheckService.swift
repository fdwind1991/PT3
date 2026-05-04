import Foundation

public struct SupabaseHealthCheckService: Sendable {
    private let client: any SupabaseClientProtocol

    public init(client: any SupabaseClientProtocol) {
        self.client = client
    }

    public func isReachable() async -> Bool {
        await client.healthCheck()
    }
}
