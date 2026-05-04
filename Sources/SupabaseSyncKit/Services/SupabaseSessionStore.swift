import Foundation
import PT3Core

#if canImport(Security)
import Security
#endif

public struct SupabaseStoredSession: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var accessToken: String
    public var expiresAt: Date?
    public var savedAt: Date

    public init(userId: EntityID, accessToken: String, expiresAt: Date? = nil, savedAt: Date = Date()) {
        self.userId = userId
        self.accessToken = accessToken
        self.expiresAt = expiresAt
        self.savedAt = savedAt
    }
}

public protocol SupabaseSessionStorage: Sendable {
    func loadSession() async throws -> SupabaseStoredSession?
    func saveSession(_ session: SupabaseStoredSession) async throws
    func deleteSession() async throws
}

public actor InMemorySupabaseSessionStorage: SupabaseSessionStorage {
    private var session: SupabaseStoredSession?

    public init(session: SupabaseStoredSession? = nil) {
        self.session = session
    }

    public func loadSession() async throws -> SupabaseStoredSession? {
        session
    }

    public func saveSession(_ session: SupabaseStoredSession) async throws {
        self.session = session
    }

    public func deleteSession() async throws {
        session = nil
    }
}

#if canImport(Security)
public struct KeychainSupabaseSessionStorage: SupabaseSessionStorage {
    private let service: String
    private let account: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(service: String = "com.pt3.supabase.session", account: String = "current") {
        self.service = service
        self.account = account
    }

    public func loadSession() async throws -> SupabaseStoredSession? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw SupabaseSyncError.remoteRejected("Keychain session load failed.")
        }
        return try decoder.decode(SupabaseStoredSession.self, from: data)
    }

    public func saveSession(_ session: SupabaseStoredSession) async throws {
        let data = try encoder.encode(session)
        var query = baseQuery()
        let attributes: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecSuccess { return }
        if status != errSecItemNotFound {
            throw SupabaseSyncError.remoteRejected("Keychain session update failed.")
        }

        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let addStatus = SecItemAdd(query as CFDictionary, nil)
        guard addStatus == errSecSuccess else {
            throw SupabaseSyncError.remoteRejected("Keychain session save failed.")
        }
    }

    public func deleteSession() async throws {
        let status = SecItemDelete(baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw SupabaseSyncError.remoteRejected("Keychain session delete failed.")
        }
    }

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
#endif

public actor SupabaseSessionStore: SupabaseAuthStateProviding {
    private let configuration: SupabaseClientConfiguration
    private let storage: any SupabaseSessionStorage
    private let now: @Sendable () -> Date
    private var state: AuthSyncState
    private var continuations: [UUID: AsyncStream<AuthSyncState>.Continuation] = [:]

    public init(
        configuration: SupabaseClientConfiguration,
        storage: any SupabaseSessionStorage,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.configuration = configuration
        self.storage = storage
        self.now = now
        self.state = configuration.syncEnabled ? .restoring : .syncDisabled
    }

    public static func makeDefault(configuration: SupabaseClientConfiguration) -> SupabaseSessionStore {
        #if canImport(Security)
        SupabaseSessionStore(configuration: configuration, storage: KeychainSupabaseSessionStorage())
        #else
        SupabaseSessionStore(configuration: configuration, storage: InMemorySupabaseSessionStorage())
        #endif
    }

    public func currentAuthState() async -> AuthSyncState {
        state
    }

    @discardableResult
    public func restoreSession() async -> AuthSyncState {
        guard configuration.syncEnabled else {
            await updateState(.syncDisabled)
            return .syncDisabled
        }

        do {
            guard let session = try await storage.loadSession() else {
                await updateState(.unauthenticated)
                return .unauthenticated
            }
            if let expiresAt = session.expiresAt, expiresAt <= now() {
                await updateState(.tokenExpired)
                return .tokenExpired
            }
            let restored = AuthSyncState.authenticated(userId: session.userId, accessToken: session.accessToken)
            await updateState(restored)
            return restored
        } catch {
            let errorState = AuthSyncState.error("Supabase session restore failed.")
            await updateState(errorState)
            return errorState
        }
    }

    public func saveAuthenticatedSession(userId: EntityID, accessToken: String, expiresAt: Date? = nil) async {
        guard configuration.syncEnabled else {
            await updateState(.syncDisabled)
            return
        }

        do {
            try await storage.saveSession(SupabaseStoredSession(userId: userId, accessToken: accessToken, expiresAt: expiresAt, savedAt: now()))
            await updateState(.authenticated(userId: userId, accessToken: accessToken))
        } catch {
            await updateState(.error("Supabase session save failed."))
        }
    }

    public func setAuthStateForTesting(_ state: AuthSyncState) async {
        await updateState(state)
    }

    public func signOut() async {
        do {
            try await storage.deleteSession()
            await updateState(configuration.syncEnabled ? .unauthenticated : .syncDisabled)
        } catch {
            await updateState(.error("Supabase sign-out failed."))
        }
    }

    public func stateUpdates() -> AsyncStream<AuthSyncState> {
        let id = UUID()
        return AsyncStream { continuation in
            continuations[id] = continuation
            continuation.yield(state)
            continuation.onTermination = { [weak self] _ in
                Task {
                    await self?.removeContinuation(id)
                }
            }
        }
    }

    private func updateState(_ newState: AuthSyncState) async {
        state = newState
        for continuation in continuations.values {
            continuation.yield(newState)
        }
    }

    private func removeContinuation(_ id: UUID) {
        continuations[id] = nil
    }
}
