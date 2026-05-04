import Foundation
import PT3Core
import SupabaseSyncKit

public enum ServerAnalysisFunction: String, Codable, Sendable {
    case analysisHealth = "analysis-health"
    case dataQualityScan = "data-quality-scan"
    case recomputeUserAnalytics = "recompute-user-analytics"
    case auditRecommendations = "audit-recommendations"
    case labelRecommendationOutcomes = "label-recommendation-outcomes"
}

public struct ServerAnalysisFunctionResponse: Codable, Equatable, Sendable {
    public var status: String
    public var analysisRunId: EntityID?
    public var rowsProcessed: Int
    public var issuesFound: Int
    public var durationMs: Int
    public var warnings: [String]

    public init(
        status: String,
        analysisRunId: EntityID? = nil,
        rowsProcessed: Int = 0,
        issuesFound: Int = 0,
        durationMs: Int = 0,
        warnings: [String] = []
    ) {
        self.status = status
        self.analysisRunId = analysisRunId
        self.rowsProcessed = rowsProcessed
        self.issuesFound = issuesFound
        self.durationMs = durationMs
        self.warnings = warnings
    }
}

public enum ServerAnalysisClientError: Error, Equatable, Sendable {
    case missingConfiguration
    case unauthenticated
    case tokenExpired
    case remoteRejected(Int)
    case invalidResponse
}

public protocol ServerAnalysisHTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public struct URLSessionServerAnalysisHTTPClient: ServerAnalysisHTTPClient {
    public init() {}

    public func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ServerAnalysisClientError.invalidResponse
        }
        return (data, http)
    }
}

public struct ServerAnalysisClient: Sendable {
    private let configuration: SupabaseClientConfiguration
    private let httpClient: any ServerAnalysisHTTPClient
    private let decoder: JSONDecoder

    public init(
        configuration: SupabaseClientConfiguration,
        httpClient: any ServerAnalysisHTTPClient = URLSessionServerAnalysisHTTPClient()
    ) {
        self.configuration = configuration
        self.httpClient = httpClient
        self.decoder = JSONDecoder()
    }

    public func invoke(_ function: ServerAnalysisFunction, authState: AuthSyncState) async throws -> ServerAnalysisFunctionResponse {
        guard configuration.syncEnabled,
              let baseURL = configuration.url,
              let publishableKey = configuration.publishableKey
        else {
            throw ServerAnalysisClientError.missingConfiguration
        }
        guard case .authenticated(_, let accessToken) = authState else {
            if authState == .tokenExpired { throw ServerAnalysisClientError.tokenExpired }
            throw ServerAnalysisClientError.unauthenticated
        }

        let url = baseURL
            .appendingPathComponent("functions")
            .appendingPathComponent("v1")
            .appendingPathComponent(function.rawValue)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)

        let (data, response) = try await httpClient.data(for: request)
        guard (200...299).contains(response.statusCode) else {
            if response.statusCode == 401 { throw ServerAnalysisClientError.unauthenticated }
            throw ServerAnalysisClientError.remoteRejected(response.statusCode)
        }
        return try decoder.decode(ServerAnalysisFunctionResponse.self, from: data)
    }

    public func safeDiagnosticMessage() -> String {
        configuration.syncEnabled ? "Server analysis config present." : "Server analysis config missing; analysis sync disabled."
    }
}
