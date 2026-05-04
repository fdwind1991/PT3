import Foundation
import PT3Core

struct SupabaseRESTSmokeClient: Sendable {
    let configuration: SupabaseClientConfiguration

    func request(
        method: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        body: Data? = nil,
        accessToken: String? = nil,
        prefer: String? = nil
    ) async throws -> (Data, HTTPURLResponse) {
        guard configuration.syncEnabled,
              let baseURL = configuration.url,
              let publishableKey = configuration.publishableKey
        else {
            throw SupabaseSyncError.missingConfiguration
        }

        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        if !queryItems.isEmpty {
            components?.queryItems = queryItems
        }
        guard let url = components?.url else {
            throw SupabaseSyncError.missingConfiguration
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let accessToken {
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        }
        if let prefer {
            request.setValue(prefer, forHTTPHeaderField: "Prefer")
        }
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseSyncError.networkUnavailable
        }
        return (data, http)
    }

    func encodeJSON<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }
}

struct SupabaseRemoteRow: Decodable, Equatable, Sendable {
    var id: EntityID?
    var userId: EntityID?
    var clientGeneratedId: EntityID?
    var updatedAt: Date?
    var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }
}
