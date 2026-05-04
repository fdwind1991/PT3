import Foundation
import PT3Core

public protocol SupabaseAuthStateProviding: Sendable {
    func currentAuthState() async -> AuthSyncState
}

public protocol SupabaseEmailAuthClient: Sendable {
    func signIn(email: String, password: String) async throws -> SupabaseAuthenticatedSession
    func signOut(accessToken: String) async
}

public struct DisabledSupabaseEmailAuthClient: SupabaseEmailAuthClient {
    public init() {}

    public func signIn(email: String, password: String) async throws -> SupabaseAuthenticatedSession {
        throw SupabaseSyncError.missingConfiguration
    }

    public func signOut(accessToken: String) async {}
}

public struct SupabaseRESTEmailAuthClient: SupabaseEmailAuthClient {
    private let configuration: SupabaseClientConfiguration
    private let urlSession: URLSession
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(configuration: SupabaseClientConfiguration, urlSession: URLSession = .shared) {
        self.configuration = configuration
        self.urlSession = urlSession
    }

    public func signIn(email: String, password: String) async throws -> SupabaseAuthenticatedSession {
        guard configuration.syncEnabled,
              let baseURL = configuration.url,
              let publishableKey = configuration.publishableKey
        else {
            throw SupabaseSyncError.missingConfiguration
        }

        var components = URLComponents(url: baseURL.appendingPathComponent("auth/v1/token"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "grant_type", value: "password")]
        guard let url = components?.url else {
            throw SupabaseSyncError.missingConfiguration
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(EmailPasswordSignInRequest(email: email, password: password))

        let (data, response) = try await urlSession.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseSyncError.networkUnavailable
        }
        guard (200...299).contains(http.statusCode) else {
            throw SupabaseSyncError.remoteRejected("Supabase auth sign-in failed with status \(http.statusCode).")
        }

        let payload = try decoder.decode(EmailPasswordSignInResponse.self, from: data)
        let expiresAt = payload.expiresAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
            ?? payload.expiresIn.map { Date().addingTimeInterval(TimeInterval($0)) }
        return SupabaseAuthenticatedSession(userId: payload.user.id, accessToken: payload.accessToken, expiresAt: expiresAt)
    }

    public func signOut(accessToken: String) async {
        guard configuration.syncEnabled,
              let baseURL = configuration.url,
              let publishableKey = configuration.publishableKey
        else { return }

        var request = URLRequest(url: baseURL.appendingPathComponent("auth/v1/logout"))
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        _ = try? await urlSession.data(for: request)
    }
}

private struct EmailPasswordSignInRequest: Encodable {
    var email: String
    var password: String
}

private struct EmailPasswordSignInResponse: Decodable {
    var accessToken: String
    var expiresIn: Int?
    var expiresAt: Int?
    var user: EmailPasswordAuthUser

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case expiresIn = "expires_in"
        case expiresAt = "expires_at"
        case user
    }
}

private struct EmailPasswordAuthUser: Decodable {
    var id: String
}

public actor SupabaseAuthService: SupabaseAuthStateProviding {
    private var state: AuthSyncState
    private let sessionStore: SupabaseSessionStore?
    private let emailAuthClient: any SupabaseEmailAuthClient

    public init(
        initialState: AuthSyncState = .unauthenticated,
        sessionStore: SupabaseSessionStore? = nil,
        emailAuthClient: any SupabaseEmailAuthClient = DisabledSupabaseEmailAuthClient()
    ) {
        self.state = initialState
        self.sessionStore = sessionStore
        self.emailAuthClient = emailAuthClient
    }

    public func currentAuthState() async -> AuthSyncState {
        if let sessionStore {
            return await sessionStore.currentAuthState()
        }
        return state
    }

    public func updateAuthState(_ state: AuthSyncState) async {
        if let sessionStore {
            await sessionStore.setAuthStateForTesting(state)
            return
        }
        self.state = state
    }

    public func currentUserId() async -> EntityID? {
        let state = await currentAuthState()
        return state.userId
    }

    public func signInWithEmail(_ email: String, password: String) async throws -> AuthSyncState {
        let session = try await emailAuthClient.signIn(email: email, password: password)
        if let sessionStore {
            await sessionStore.saveAuthenticatedSession(
                userId: session.userId,
                accessToken: session.accessToken,
                expiresAt: session.expiresAt
            )
            return await sessionStore.currentAuthState()
        }
        let authenticated = session.authState
        state = authenticated
        return authenticated
    }

    public func signOut() async {
        if let token = (await currentAuthState()).accessToken {
            await emailAuthClient.signOut(accessToken: token)
        }
        if let sessionStore {
            await sessionStore.signOut()
            return
        }
        state = .unauthenticated
    }
}
