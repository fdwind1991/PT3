import Foundation
import PT3Core

public protocol SupabaseAuthStateProviding: Sendable {
    func currentAuthState() async -> AuthSyncState
}

public actor SupabaseAuthService: SupabaseAuthStateProviding {
    private var state: AuthSyncState
    private let sessionStore: SupabaseSessionStore?

    public init(initialState: AuthSyncState = .unauthenticated, sessionStore: SupabaseSessionStore? = nil) {
        self.state = initialState
        self.sessionStore = sessionStore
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
        throw SupabaseSyncError.remoteRejected("Email sign-in must be wired to the Supabase SDK or REST auth endpoint before production use.")
    }

    public func signOut() async {
        if let sessionStore {
            await sessionStore.signOut()
            return
        }
        state = .unauthenticated
    }
}
