import Foundation

public struct SupabaseClientConfiguration: Codable, Equatable, Sendable {
    public var url: URL?
    public var publishableKey: String?
    public var syncEnabled: Bool

    public init(url: URL? = nil, publishableKey: String? = nil, syncEnabled: Bool = false) {
        self.url = url
        self.publishableKey = publishableKey?.isEmpty == true ? nil : publishableKey
        self.syncEnabled = syncEnabled && url != nil && self.publishableKey != nil
    }

    public var isConfigured: Bool {
        url != nil && publishableKey != nil
    }

    public static let disabled = SupabaseClientConfiguration()
}
