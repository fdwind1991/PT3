import XCTest
@testable import ServerAnalysisKit
@testable import SupabaseSyncKit
@testable import PT3Core

final class ServerAnalysisKitTests: XCTestCase {
    func testAnalysisMigrationsContainTablesRLSConstraintsAndInvalidationQueue() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let migrations = [
            "supabase/migrations/000005_analysis_engine.sql",
            "supabase/migrations/000006_data_quality.sql",
            "supabase/migrations/000007_recommendation_audit.sql",
            "supabase/migrations/000008_feature_snapshots_and_outcomes.sql",
            "supabase/migrations/000009_analysis_invalidation_queue.sql"
        ]
        for migration in migrations {
            XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent(migration).path), migration)
        }
        let combined = try migrations
            .map { try String(contentsOf: root.appendingPathComponent($0)) }
            .joined(separator: "\n")

        for table in [
            "analysis_engine_versions",
            "analysis_runs",
            "analysis_run_items",
            "server_muscle_analytics_snapshots",
            "data_quality_reports",
            "data_quality_issues",
            "recommendation_audits",
            "recommendation_signals",
            "recommendation_guardrails",
            "recommendation_outcomes",
            "feature_snapshots",
            "analytics_invalidation_queue",
            "analysis_job_logs"
        ] {
            XCTAssertTrue(combined.contains(table), table)
        }
        XCTAssertTrue(combined.contains("enable row level security"))
        XCTAssertTrue(combined.contains("auth.uid() = user_id"))
        XCTAssertTrue(combined.contains("contains_healthkit_derived_data = false"))
        XCTAssertTrue(combined.contains("contains_personalization_data = false"))
        XCTAssertTrue(combined.contains("pt3_enqueue_analysis_invalidation"))
        XCTAssertTrue(combined.contains("after insert or update on public.workout_sets"))
        XCTAssertTrue(combined.contains("create index if not exists analytics_invalidation_queue_status_priority_idx"))

        let appSources = try shell("rg -n \"service[_ -]?role|SERVICE_ROLE\" Sources Config .env.example supabase/.env.example || true", at: root)
        XCTAssertTrue(appSources.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    func testDataQualityFlagsBlockingAndWarningIssues() {
        let engine = ServerDataQualityEngine()
        let now = Date(timeIntervalSince1970: 1_000)
        let input = DataQualityInput(
            sessions: [
                ServerWorkoutSessionRecord(id: "session-1", clientGeneratedId: "session-client-1", startedAt: now, endedAt: now.addingTimeInterval(-60))
            ],
            exercises: [
                ServerWorkoutExerciseRecord(id: "exercise-1", clientGeneratedId: "exercise-client-1", sessionClientId: "missing-session", exerciseId: nil, exerciseOrder: -1)
            ],
            sets: [
                ServerWorkoutSetRecord(id: "set-1", clientGeneratedId: "set-client-1", workoutExerciseClientId: "exercise-client-1", setNumber: 1, loadKg: -5, reps: -1),
                ServerWorkoutSetRecord(id: "set-2", clientGeneratedId: "set-client-2", workoutExerciseClientId: "exercise-client-1", setNumber: 1, loadKg: 1100, reps: 101, rir: 11, rpe: -1, painScore: 8)
            ],
            bodyMetrics: [
                ServerBodyMetricRecord(id: "body-1", clientGeneratedId: "body-client-1", measuredAt: now, bodyMassKg: 80, heightCm: 180),
                ServerBodyMetricRecord(id: "body-2", clientGeneratedId: "body-client-2", measuredAt: now.addingTimeInterval(60 * 60), bodyMassKg: 88, heightCm: 180)
            ],
            recoveryMetrics: [
                ServerRecoveryMetricRecord(id: "recovery-1", clientGeneratedId: "recovery-client-1", hrvSDNN: 300, restingHeartRate: 130, sleepDurationMinutes: 1_000, healthKitDerived: true, cloudSyncAllowed: false)
            ]
        )

        let report = engine.scan(input)

        XCTAssertEqual(report.status, .blockingIssues)
        XCTAssertTrue(report.issues.contains { $0.issueType == "negative_reps" && $0.severity == .blocking })
        XCTAssertTrue(report.issues.contains { $0.issueType == "negative_load" && $0.severity == .blocking })
        XCTAssertTrue(report.issues.contains { $0.issueType == "body_mass_jump" && $0.severity == .warning })
        XCTAssertTrue(report.issues.contains { $0.issueType == "healthkit_without_cloud_consent" && $0.severity == .blocking })
        XCTAssertTrue(report.issues.contains { $0.issueType == "session_ended_before_started" && $0.severity == .blocking })
        XCTAssertTrue(report.issues.contains { $0.issueType == "duplicate_set_number" && $0.severity == .warning })
    }

    func testDataQualityCleanWorkoutPasses() {
        let now = Date(timeIntervalSince1970: 1_000)
        let report = ServerDataQualityEngine().scan(DataQualityInput(
            sessions: [ServerWorkoutSessionRecord(id: "session-1", clientGeneratedId: "session-client-1", startedAt: now, endedAt: now.addingTimeInterval(3_600))],
            exercises: [ServerWorkoutExerciseRecord(id: "exercise-1", clientGeneratedId: "exercise-client-1", sessionClientId: "session-client-1", exerciseId: "bench_press", exerciseOrder: 0)],
            sets: [ServerWorkoutSetRecord(id: "set-1", clientGeneratedId: "set-client-1", workoutExerciseClientId: "exercise-client-1", setNumber: 1, loadKg: 100, reps: 8, rir: 2, rpe: 8)]
        ))

        XCTAssertEqual(report.status, .clean)
        XCTAssertTrue(report.issues.isEmpty)
        XCTAssertEqual(report.score, 100)
    }

    func testRecommendationAuditFlagsMissingConfidenceHRVOnlyDeloadHingeFailureAndStale() {
        let engine = ServerRecommendationAuditEngine(configuration: ServerAnalysisConfiguration(staleRecommendationDays: 7))
        let now = Date(timeIntervalSince1970: 10_000)

        let missingConfidence = engine.audit(ServerRecommendationRecord(clientGeneratedId: "rec-1", title: "Deload", explanation: "Slaap en prestaties dalen", action: "Deload", evidenceGrade: "expertHeuristic"), now: now)
        XCTAssertEqual(missingConfidence.auditStatus, .warning)
        XCTAssertTrue(missingConfidence.guardrails.contains { $0.key == "confidence_present" })

        let hrvOnly = engine.audit(ServerRecommendationRecord(clientGeneratedId: "rec-2", title: "Deload", explanation: "HRV laag", action: "Deload", confidence: 0.5, evidenceGrade: "expertHeuristic"), now: now)
        XCTAssertEqual(hrvOnly.auditStatus, .guardrailViolation)
        XCTAssertTrue(hrvOnly.guardrails.contains { $0.key == "no_hrv_only_deload" && $0.status == .blocked })

        let hingeFailure = engine.audit(ServerRecommendationRecord(clientGeneratedId: "rec-3", title: "Deadlift", explanation: "Heavy hinge", action: "RIR 0 deadlift failure", confidence: 0.5, evidenceGrade: "expertHeuristic"), now: now)
        XCTAssertEqual(hingeFailure.auditStatus, .guardrailViolation)
        XCTAssertTrue(hingeFailure.guardrails.contains { $0.key == "no_failure_on_high_risk_hinge" && $0.status == .blocked })

        let stale = engine.audit(ServerRecommendationRecord(clientGeneratedId: "rec-4", title: "Walk", explanation: "Recovery", action: "Walk", confidence: 0.5, evidenceGrade: "expertHeuristic", createdAt: now.addingTimeInterval(-10 * 24 * 60 * 60)), now: now)
        XCTAssertEqual(stale.auditStatus, .stale)
    }

    func testValidRecommendationPassesAudit() {
        let result = ServerRecommendationAuditEngine().audit(ServerRecommendationRecord(
            clientGeneratedId: "rec-1",
            title: "Start herstelwandeling",
            explanation: "Je herstelbelasting is verhoogd door slaap en prestatiesignalen.",
            action: "Wandel 30 minuten op lage intensiteit.",
            confidence: 0.6,
            evidenceGrade: "expertHeuristic"
        ))

        XCTAssertEqual(result.auditStatus, .valid)
        XCTAssertTrue(result.guardrails.contains { $0.key == "recommendation_audit_baseline" && $0.status == .passed })
    }

    func testOutcomeLabelingImprovedInsufficientDataHighPainAndAdherence() {
        let engine = ServerOutcomeLabelingEngine()

        let improved = engine.label(ServerOutcomeEvidence(baselineE1RM: 100, nextE1RM: 103, nextSessionRPE: 8, maxPainScore: 0, accepted: true, completed: true))
        XCTAssertEqual(improved.performanceOutcome, .improved)
        XCTAssertEqual(improved.adherenceOutcome, .completed)
        XCTAssertGreaterThan(improved.compositeRewardScore, 0)

        let insufficient = engine.label(ServerOutcomeEvidence())
        XCTAssertEqual(insufficient.performanceOutcome, .insufficientData)
        XCTAssertLessThan(insufficient.confidence, 0.3)

        let pain = engine.label(ServerOutcomeEvidence(baselineE1RM: 100, nextE1RM: 105, nextSessionRPE: 8, maxPainScore: 8, accepted: true, completed: true))
        XCTAssertEqual(pain.painOutcome, .severe)
        XCTAssertLessThan(pain.compositeRewardScore, improved.compositeRewardScore)
    }

    func testFeatureSnapshotsRequireConsentForHealthKitAndPersonalizationData() throws {
        let service = ServerFeatureSnapshotService()

        XCTAssertThrowsError(try service.weeklyUserSnapshot(
            userId: "user-1",
            date: Date(),
            workoutCount: 1,
            setCount: 8,
            effectiveSetEstimate: 8,
            containsHealthKitDerivedData: true,
            cloudSyncAllowed: false
        ))
        XCTAssertThrowsError(try service.weeklyUserSnapshot(
            userId: "user-1",
            date: Date(),
            workoutCount: 1,
            setCount: 8,
            effectiveSetEstimate: 8,
            containsPersonalizationData: true,
            cloudSyncAllowed: false
        ))

        let snapshot = try service.weeklyUserSnapshot(
            userId: "user-1",
            date: Date(timeIntervalSince1970: 100),
            workoutCount: 2,
            setCount: 16,
            effectiveSetEstimate: 14
        )
        XCTAssertEqual(snapshot.featureSchemaVersion, "pt3-feature-schema-v1")
        XCTAssertEqual(snapshot.features["workoutCount"], 2)
        XCTAssertFalse(snapshot.containsHealthKitDerivedData)
        XCTAssertFalse(snapshot.containsPersonalizationData)
    }

    func testServerAnalysisClientFailsSafelyAndParsesFunctionResponses() async throws {
        let missing = ServerAnalysisClient(configuration: .disabled, httpClient: MockAnalysisHTTPClient(status: 200))
        await XCTAssertAsyncThrows(try await missing.invoke(.dataQualityScan, authState: .authenticated(userId: "user-1", accessToken: "token")), ServerAnalysisClientError.missingConfiguration)

        let configured = SupabaseClientConfiguration(url: URL(string: "https://example.supabase.co"), publishableKey: "publishable", syncEnabled: true)
        let unauthenticated = ServerAnalysisClient(configuration: configured, httpClient: MockAnalysisHTTPClient(status: 200))
        await XCTAssertAsyncThrows(try await unauthenticated.invoke(.dataQualityScan, authState: .unauthenticated), ServerAnalysisClientError.unauthenticated)

        let unauthorized = ServerAnalysisClient(configuration: configured, httpClient: MockAnalysisHTTPClient(status: 401))
        await XCTAssertAsyncThrows(try await unauthorized.invoke(.dataQualityScan, authState: .authenticated(userId: "user-1", accessToken: "token")), ServerAnalysisClientError.unauthenticated)

        let response = try await ServerAnalysisClient(configuration: configured, httpClient: MockAnalysisHTTPClient(status: 200)).invoke(.dataQualityScan, authState: .authenticated(userId: "user-1", accessToken: "token"))
        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.rowsProcessed, 3)
    }

    func testInvalidationMigrationUsesLightweightTriggersOnly() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let sql = try String(contentsOf: root.appendingPathComponent("supabase/migrations/000009_analysis_invalidation_queue.sql"))

        XCTAssertTrue(AnalysisInvalidationRuleInspector().migrationCreatesLightweightTriggers(sql))
    }

    func testEdgeFunctionScaffoldsExistAndCheckAuthorization() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        for function in ["analysis-health", "data-quality-scan", "recompute-user-analytics", "audit-recommendations", "label-recommendation-outcomes"] {
            XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("supabase/functions/\(function)/index.ts").path))
            XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("supabase/functions/\(function)/deno.json").path))
        }
        let dataQuality = try String(contentsOf: root.appendingPathComponent("supabase/functions/data-quality-scan/index.ts"))
        XCTAssertTrue(dataQuality.contains("Authorization bearer token required"))
        XCTAssertTrue(dataQuality.contains("supabase.auth.getUser()"))
        XCTAssertFalse(dataQuality.contains("SERVICE_ROLE"))
    }

    private func shell(_ command: String, at root: URL) throws -> String {
        let process = Process()
        process.currentDirectoryURL = root
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", command]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
}

private struct MockAnalysisHTTPClient: ServerAnalysisHTTPClient {
    var status: Int

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let body = ServerAnalysisFunctionResponse(status: "ok", analysisRunId: "analysis-1", rowsProcessed: 3, issuesFound: 0, durationMs: 12, warnings: [])
        let data = try JSONEncoder().encode(body)
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        return (data, response)
    }
}

private func XCTAssertAsyncThrows<E: Error & Equatable>(
    _ expression: @autoclosure () async throws -> Any,
    _ expectedError: E,
    file: StaticString = #filePath,
    line: UInt = #line
) async {
    do {
        _ = try await expression()
        XCTFail("Expected error \(expectedError)", file: file, line: line)
    } catch let error as E {
        XCTAssertEqual(error, expectedError, file: file, line: line)
    } catch {
        XCTFail("Unexpected error \(error)", file: file, line: line)
    }
}
