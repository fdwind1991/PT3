import Foundation
import PT3Core

public protocol SupabaseAuthStateProviding: Sendable {
    func currentAuthState() async -> AuthSyncState
}

public actor SupabaseAuthService: SupabaseAuthStateProviding {
    private var state: AuthSyncState

    public init(initialState: AuthSyncState = .unauthenticated) {
        self.state = initialState
    }

    public func currentAuthState() async -> AuthSyncState {
        state
    }

    public func updateAuthState(_ state: AuthSyncState) async {
        self.state = state
    }

    public func currentUserId() async -> EntityID? {
        state.userId
    }

    public func signInWithEmail(_ email: String, password: String) async throws -> AuthSyncState {
        throw SupabaseSyncError.remoteRejected("Email sign-in must be wired to the Supabase SDK or REST auth endpoint before production use.")
    }

    public func signOut() async {
        state = .unauthenticated
    }
}
