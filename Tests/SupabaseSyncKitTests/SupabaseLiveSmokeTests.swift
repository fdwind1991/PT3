import XCTest
@testable import SupabaseSyncKit
@testable import PT3Core

final class SupabaseLiveSmokeTests: XCTestCase {
    func testLiveUnauthenticatedRLSWhenEnabled() async throws {
        let live = SupabaseLiveSmokeConfiguration()
        guard live.enabled else {
            throw XCTSkip("Live Supabase tests not enabled. Set PT3_ENABLE_LIVE_SUPABASE_TESTS=true.")
        }

        let provider = SupabaseConfigProvider()
        let configuration = provider.configuration()
        XCTAssertTrue(configuration.syncEnabled, "Live Supabase tests require enabled local config.")

        let authService = SupabaseAuthSmokeTestService(configuration: configuration)
        XCTAssertTrue(authService.checkConfiguration().passed)

        let rlsService = SupabaseRLSSmokeTestService(configuration: configuration)
        let unauthenticated = try await rlsService.runUnauthenticatedInsertCheck()
        XCTAssertTrue(unauthenticated.passed, unauthenticated.details.joined(separator: " "))
    }

    func testLiveAuthRLSAndWorkoutSyncWhenEnabled() async throws {
        let live = SupabaseLiveSmokeConfiguration()
        guard live.enabled else {
            throw XCTSkip("Live Supabase tests not enabled. Set PT3_ENABLE_LIVE_SUPABASE_TESTS=true.")
        }
        guard live.hasPrimaryCredentials, let email = live.primaryEmail, let password = live.primaryPassword else {
            throw XCTSkip("Live Supabase auth smoke skipped: primary credentials missing.")
        }

        let provider = SupabaseConfigProvider()
        let configuration = provider.configuration()
        XCTAssertTrue(configuration.syncEnabled, "Live Supabase tests require enabled local config.")

        let authService = SupabaseAuthSmokeTestService(configuration: configuration)
        XCTAssertTrue(authService.checkConfiguration().passed)
        let primary = try await authService.signIn(email: email, password: password)
        defer {
            Task { await authService.signOut(session: primary) }
        }

        let rlsService = SupabaseRLSSmokeTestService(configuration: configuration)
        let unauthenticated = try await rlsService.runUnauthenticatedInsertCheck()
        XCTAssertTrue(unauthenticated.passed, unauthenticated.details.joined(separator: " "))

        let ownRows = try await rlsService.runAuthenticatedOwnRowCheck(session: primary)
        XCTAssertTrue(ownRows.passed, ownRows.details.joined(separator: " "))

        if live.hasSecondaryCredentials, let email2 = live.secondaryEmail, let password2 = live.secondaryPassword {
            let secondary = try await authService.signIn(email: email2, password: password2)
            defer {
                Task { await authService.signOut(session: secondary) }
            }
            let crossUser = try await rlsService.runCrossUserCheck(ownerSession: primary, otherSession: secondary)
            XCTAssertTrue(crossUser.passed, crossUser.details.joined(separator: " "))
        }

        let workout = try await WorkoutSyncSmokeTestService(configuration: configuration).run(session: primary)
        XCTAssertTrue(workout.passed, workout.details.joined(separator: " "))
    }
}
