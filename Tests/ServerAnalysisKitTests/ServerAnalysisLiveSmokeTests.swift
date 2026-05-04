import XCTest
@testable import ServerAnalysisKit
@testable import SupabaseSyncKit
@testable import PT3Core

final class ServerAnalysisLiveSmokeTests: XCTestCase {
    func testLiveAnalysisFunctionsWhenEnabled() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard environment["PT3_ENABLE_LIVE_SUPABASE_TESTS"]?.lowercased() == "true",
              environment["PT3_ENABLE_LIVE_ANALYSIS_TESTS"]?.lowercased() == "true"
        else {
            throw XCTSkip("Live server analysis tests not enabled.")
        }

        let live = SupabaseLiveSmokeConfiguration(environment: environment)
        guard live.hasPrimaryCredentials, let email = live.primaryEmail, let password = live.primaryPassword else {
            throw XCTSkip("Live server analysis smoke skipped: primary credentials missing.")
        }

        let configuration = SupabaseConfigProvider(processEnvironment: environment).configuration()
        XCTAssertTrue(configuration.syncEnabled, "Live analysis tests require enabled Supabase config.")
        let authService = SupabaseAuthSmokeTestService(configuration: configuration)
        let session = try await authService.signIn(email: email, password: password)
        defer {
            Task { await authService.signOut(session: session) }
        }

        let client = ServerAnalysisClient(configuration: configuration)
        let dataQuality = try await client.invoke(ServerAnalysisFunction.dataQualityScan, authState: session.authState)
        XCTAssertEqual(dataQuality.status, "ok")
        XCTAssertNotNil(dataQuality.analysisRunId)

        let recompute = try await client.invoke(ServerAnalysisFunction.recomputeUserAnalytics, authState: session.authState)
        XCTAssertEqual(recompute.status, "ok")
        XCTAssertNotNil(recompute.analysisRunId)

        let audit = try await client.invoke(ServerAnalysisFunction.auditRecommendations, authState: session.authState)
        XCTAssertEqual(audit.status, "ok")
        XCTAssertNotNil(audit.analysisRunId)

        let outcomes = try await client.invoke(ServerAnalysisFunction.labelRecommendationOutcomes, authState: session.authState)
        XCTAssertEqual(outcomes.status, "ok")
        XCTAssertNotNil(outcomes.analysisRunId)
    }
}
