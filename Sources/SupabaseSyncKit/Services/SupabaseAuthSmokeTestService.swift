import Foundation
import PT3Core

public struct SupabaseAuthSmokeTestService: Sendable {
    private let client: SupabaseRESTSmokeClient

    public init(configuration: SupabaseClientConfiguration) {
        self.client = SupabaseRESTSmokeClient(configuration: configuration)
    }

    public func checkConfiguration() -> SupabaseLiveSmokeResult {
        let configured = client.configuration.syncEnabled
        return SupabaseLiveSmokeResult(
            name: "Supabase config",
            passed: configured,
            details: [configured ? "Config present and sync enabled." : "Config missing or sync disabled."]
        )
    }

    public func signIn(email: String, password: String) async throws -> SupabaseAuthenticatedSession {
        let body = try client.encodeJSON(["email": email, "password": password])
        let (data, response) = try await client.request(
            method: "POST",
            path: "auth/v1/token",
            queryItems: [URLQueryItem(name: "grant_type", value: "password")],
            body: body
        )
        guard (200...299).contains(response.statusCode) else {
            throw SupabaseSyncError.remoteRejected("Supabase auth sign-in failed with status \(response.statusCode).")
        }
        let payload = try JSONDecoder().decode(AuthTokenResponse.self, from: data)
        return SupabaseAuthenticatedSession(userId: payload.user.id, accessToken: payload.accessToken)
    }

    public func signOut(session: SupabaseAuthenticatedSession) async {
        _ = try? await client.request(
            method: "POST",
            path: "auth/v1/logout",
            accessToken: session.accessToken
        )
    }
}

private struct AuthTokenResponse: Decodable {
    var accessToken: String
    var user: AuthUser

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case user
    }
}

private struct AuthUser: Decodable {
    var id: String
}
