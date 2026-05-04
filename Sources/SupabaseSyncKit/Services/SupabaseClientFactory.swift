import Foundation
import PT3Core

public protocol SupabaseClientProtocol: Sendable {
    var isEnabled: Bool { get }
    func upsertRawJSON(_ payloads: [Data], table: String, authToken: String) async throws -> RemoteUpsertResult
    func invokeFunction(_ name: String, payload: Data, authToken: String) async throws -> SupabaseHTTPResult
    func callRPC(_ name: String, payload: Data, authToken: String) async throws -> SupabaseHTTPResult
    func healthCheck() async -> Bool
}

public struct SupabaseHTTPResult: Equatable, Sendable {
    public var data: Data
    public var statusCode: Int

    public init(data: Data, statusCode: Int) {
        self.data = data
        self.statusCode = statusCode
    }
}

public struct DisabledSupabaseClient: SupabaseClientProtocol {
    public var isEnabled: Bool { false }

    public init() {}

    public func upsertRawJSON(_ payloads: [Data], table: String, authToken: String) async throws -> RemoteUpsertResult {
        throw SupabaseSyncError.syncDisabled
    }

    public func invokeFunction(_ name: String, payload: Data, authToken: String) async throws -> SupabaseHTTPResult {
        throw SupabaseSyncError.syncDisabled
    }

    public func callRPC(_ name: String, payload: Data, authToken: String) async throws -> SupabaseHTTPResult {
        throw SupabaseSyncError.syncDisabled
    }

    public func healthCheck() async -> Bool {
        false
    }
}

public struct SupabaseRESTClient: SupabaseClientProtocol {
    public let configuration: SupabaseClientConfiguration

    public var isEnabled: Bool {
        configuration.syncEnabled
    }

    public init(configuration: SupabaseClientConfiguration) {
        self.configuration = configuration
    }

    public func upsertRawJSON(_ payloads: [Data], table: String, authToken: String) async throws -> RemoteUpsertResult {
        guard configuration.syncEnabled, let baseURL = configuration.url, let publishableKey = configuration.publishableKey else {
            throw SupabaseSyncError.missingConfiguration
        }
        guard !payloads.isEmpty else {
            return RemoteUpsertResult(acceptedIdempotencyKeys: [])
        }

        var components = URLComponents(url: baseURL.appendingPathComponent("rest/v1/\(table)"), resolvingAgainstBaseURL: false)
        if let conflictTarget = Self.conflictTarget(for: table) {
            components?.queryItems = [URLQueryItem(name: "on_conflict", value: conflictTarget)]
        }
        guard let url = components?.url else {
            throw SupabaseSyncError.missingConfiguration
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("resolution=merge-duplicates,return=representation", forHTTPHeaderField: "Prefer")
        request.httpBody = Self.jsonArrayData(from: payloads)

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SupabaseSyncError.networkUnavailable
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseSyncError.remoteRejected("Supabase upsert rejected with status \(httpResponse.statusCode).")
        }
        return RemoteUpsertResult(acceptedIdempotencyKeys: [], serverTime: Date())
    }

    public func invokeFunction(_ name: String, payload: Data, authToken: String) async throws -> SupabaseHTTPResult {
        guard configuration.syncEnabled, let baseURL = configuration.url, let publishableKey = configuration.publishableKey else {
            throw SupabaseSyncError.missingConfiguration
        }

        let url = baseURL.appendingPathComponent("functions/v1/\(name)")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = payload

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SupabaseSyncError.networkUnavailable
        }
        return SupabaseHTTPResult(data: data, statusCode: httpResponse.statusCode)
    }

    public func callRPC(_ name: String, payload: Data, authToken: String) async throws -> SupabaseHTTPResult {
        guard configuration.syncEnabled, let baseURL = configuration.url, let publishableKey = configuration.publishableKey else {
            throw SupabaseSyncError.missingConfiguration
        }

        let url = baseURL.appendingPathComponent("rest/v1/rpc/\(name)")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{\"payload\":\(String(data: payload, encoding: .utf8) ?? "{}")}".utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SupabaseSyncError.networkUnavailable
        }
        return SupabaseHTTPResult(data: data, statusCode: httpResponse.statusCode)
    }

    public func healthCheck() async -> Bool {
        guard configuration.syncEnabled, let baseURL = configuration.url else { return false }
        let url = baseURL.appendingPathComponent("auth/v1/health")
        do {
            let (_, response) = try await URLSession.shared.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse else { return false }
            return (200...299).contains(httpResponse.statusCode)
        } catch {
            return false
        }
    }

    private static func jsonArrayData(from payloads: [Data]) -> Data {
        let joined = payloads
            .compactMap { String(data: $0, encoding: .utf8) }
            .joined(separator: ",")
        return Data("[\(joined)]".utf8)
    }

    private static func conflictTarget(for table: String) -> String? {
        switch table {
        case "profiles":
            "id"
        case "personalization_model_states":
            "user_id,model_type"
        case "sync_mutation_receipts":
            "user_id,idempotency_key"
        default:
            "user_id,client_generated_id"
        }
    }
}

public struct SupabaseClientFactory: Sendable {
    public init() {}

    public func createClient(configuration: SupabaseClientConfiguration) -> any SupabaseClientProtocol {
        guard configuration.syncEnabled else {
            return DisabledSupabaseClient()
        }
        return SupabaseRESTClient(configuration: configuration)
    }
}
