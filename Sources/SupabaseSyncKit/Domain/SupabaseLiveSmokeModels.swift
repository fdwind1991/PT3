import Foundation
import PT3Core

public struct SupabaseLiveSmokeConfiguration: Sendable {
    public var enabled: Bool
    public var productionWorkoutBatchEnabled: Bool
    public var primaryEmail: String?
    public var primaryPassword: String?
    public var secondaryEmail: String?
    public var secondaryPassword: String?

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        self.enabled = environment["PT3_ENABLE_LIVE_SUPABASE_TESTS"]?.lowercased() == "true"
        self.productionWorkoutBatchEnabled = environment["PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS"]?.lowercased() == "true"
        self.primaryEmail = environment["PT3_TEST_SUPABASE_EMAIL"]
        self.primaryPassword = environment["PT3_TEST_SUPABASE_PASSWORD"]
        self.secondaryEmail = environment["PT3_TEST_SUPABASE_EMAIL_2"]
        self.secondaryPassword = environment["PT3_TEST_SUPABASE_PASSWORD_2"]
    }

    public var hasPrimaryCredentials: Bool {
        primaryEmail?.isEmpty == false && primaryPassword?.isEmpty == false
    }

    public var hasSecondaryCredentials: Bool {
        secondaryEmail?.isEmpty == false && secondaryPassword?.isEmpty == false
    }
}

public struct SupabaseLiveSmokeResult: Equatable, Sendable {
    public var name: String
    public var passed: Bool
    public var details: [String]

    public init(name: String, passed: Bool, details: [String] = []) {
        self.name = name
        self.passed = passed
        self.details = details
    }
}

public struct SupabaseAuthenticatedSession: Equatable, Sendable {
    public var userId: EntityID
    public var accessToken: String
    public var expiresAt: Date?

    public init(userId: EntityID, accessToken: String, expiresAt: Date? = nil) {
        self.userId = userId
        self.accessToken = accessToken
        self.expiresAt = expiresAt
    }

    public var authState: AuthSyncState {
        .authenticated(userId: userId, accessToken: accessToken)
    }
}
