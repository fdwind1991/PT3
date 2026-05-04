import Foundation
import PT3Core

public struct SupabaseRLSSmokeTestService: Sendable {
    private let client: SupabaseRESTSmokeClient

    public init(configuration: SupabaseClientConfiguration) {
        self.client = SupabaseRESTSmokeClient(configuration: configuration)
    }

    public func runUnauthenticatedInsertCheck() async throws -> SupabaseLiveSmokeResult {
        let profile = smokeProfilePayload(userId: UUID().uuidString)
        let body = try client.encodeJSON([profile])
        let (_, response) = try await client.request(
            method: "POST",
            path: "rest/v1/profiles",
            queryItems: [URLQueryItem(name: "on_conflict", value: "id")],
            body: body,
            prefer: "resolution=merge-duplicates,return=minimal"
        )
        let blocked = response.statusCode == 401 || response.statusCode == 403
        return SupabaseLiveSmokeResult(
            name: "Unauthenticated RLS insert",
            passed: blocked,
            details: ["Unauthenticated insert returned status \(response.statusCode)."]
        )
    }

    public func runAuthenticatedOwnRowCheck(session: SupabaseAuthenticatedSession) async throws -> SupabaseLiveSmokeResult {
        let profile = smokeProfilePayload(userId: session.userId)
        let profileBody = try client.encodeJSON([profile])
        let (_, profileResponse) = try await client.request(
            method: "POST",
            path: "rest/v1/profiles",
            queryItems: [URLQueryItem(name: "on_conflict", value: "id")],
            body: profileBody,
            accessToken: session.accessToken,
            prefer: "resolution=merge-duplicates,return=representation"
        )

        let sessionClientId = UUID().uuidString
        let workout = smokeWorkoutSessionPayload(userId: session.userId, clientGeneratedId: sessionClientId)
        let workoutBody = try client.encodeJSON([workout])
        let (_, workoutResponse) = try await client.request(
            method: "POST",
            path: "rest/v1/workout_sessions",
            queryItems: [URLQueryItem(name: "on_conflict", value: "user_id,client_generated_id")],
            body: workoutBody,
            accessToken: session.accessToken,
            prefer: "resolution=merge-duplicates,return=representation"
        )

        let (selectData, selectResponse) = try await client.request(
            method: "GET",
            path: "rest/v1/workout_sessions",
            queryItems: [
                URLQueryItem(name: "client_generated_id", value: "eq.\(sessionClientId)"),
                URLQueryItem(name: "select", value: "id,user_id,client_generated_id,updated_at,deleted_at")
            ],
            accessToken: session.accessToken
        )
        let rows = try decodeRows(selectData)

        let cleanupBody = try client.encodeJSON(["deleted_at": ISO8601DateFormatter().string(from: Date())])
        _ = try? await client.request(
            method: "PATCH",
            path: "rest/v1/workout_sessions",
            queryItems: [URLQueryItem(name: "client_generated_id", value: "eq.\(sessionClientId)")],
            body: cleanupBody,
            accessToken: session.accessToken
        )

        let passed = (200...299).contains(profileResponse.statusCode)
            && (200...299).contains(workoutResponse.statusCode)
            && (200...299).contains(selectResponse.statusCode)
            && rows.count == 1
            && rows.first?.userId == session.userId

        return SupabaseLiveSmokeResult(
            name: "Authenticated own-row RLS",
            passed: passed,
            details: [
                "Profile upsert status \(profileResponse.statusCode).",
                "Workout upsert status \(workoutResponse.statusCode).",
                "Own-row select count \(rows.count)."
            ]
        )
    }

    public func runCrossUserCheck(ownerSession: SupabaseAuthenticatedSession, otherSession: SupabaseAuthenticatedSession) async throws -> SupabaseLiveSmokeResult {
        let sessionClientId = UUID().uuidString
        let workout = smokeWorkoutSessionPayload(userId: ownerSession.userId, clientGeneratedId: sessionClientId)
        _ = try await client.request(
            method: "POST",
            path: "rest/v1/workout_sessions",
            queryItems: [URLQueryItem(name: "on_conflict", value: "user_id,client_generated_id")],
            body: try client.encodeJSON([workout]),
            accessToken: ownerSession.accessToken,
            prefer: "resolution=merge-duplicates,return=representation"
        )

        let (selectData, selectResponse) = try await client.request(
            method: "GET",
            path: "rest/v1/workout_sessions",
            queryItems: [
                URLQueryItem(name: "client_generated_id", value: "eq.\(sessionClientId)"),
                URLQueryItem(name: "select", value: "id,user_id,client_generated_id")
            ],
            accessToken: otherSession.accessToken
        )
        let rows = try decodeRows(selectData)

        let forbiddenInsert = smokeWorkoutSessionPayload(userId: ownerSession.userId, clientGeneratedId: UUID().uuidString)
        let (_, insertResponse) = try await client.request(
            method: "POST",
            path: "rest/v1/workout_sessions",
            queryItems: [URLQueryItem(name: "on_conflict", value: "user_id,client_generated_id")],
            body: try client.encodeJSON([forbiddenInsert]),
            accessToken: otherSession.accessToken,
            prefer: "resolution=merge-duplicates,return=minimal"
        )

        let cleanupBody = try client.encodeJSON(["deleted_at": ISO8601DateFormatter().string(from: Date())])
        _ = try? await client.request(
            method: "PATCH",
            path: "rest/v1/workout_sessions",
            queryItems: [URLQueryItem(name: "client_generated_id", value: "eq.\(sessionClientId)")],
            body: cleanupBody,
            accessToken: ownerSession.accessToken
        )

        let passed = (200...299).contains(selectResponse.statusCode)
            && rows.isEmpty
            && !(200...299).contains(insertResponse.statusCode)

        return SupabaseLiveSmokeResult(
            name: "Cross-user RLS",
            passed: passed,
            details: [
                "Other user select count \(rows.count).",
                "Other user forbidden insert status \(insertResponse.statusCode)."
            ]
        )
    }

    private func decodeRows(_ data: Data) throws -> [SupabaseRemoteRow] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([SupabaseRemoteRow].self, from: data)
    }

    private func smokeProfilePayload(userId: EntityID) -> SupabaseProfileDTO {
        SupabaseProfileDTO(
            id: userId,
            displayName: "PT3 Smoke Test",
            preferredName: "PT3",
            genderIdentity: nil,
            biologicalSexForTraining: "notSet",
            trainingNormSex: "unspecified",
            birthYear: nil,
            heightCm: nil,
            currentBodyMassKg: nil,
            preferredUnits: "metric",
            trainingExperience: "unknown",
            primaryGoal: "hypertrophy",
            naturalBodybuildingAssumption: true,
            profileCompletenessScore: 0,
            healthKitProfileSyncEnabled: false,
            bodyMassAutoSyncEnabled: false,
            deletedAt: nil
        )
    }

    private func smokeWorkoutSessionPayload(userId: EntityID, clientGeneratedId: EntityID) -> SupabaseWorkoutSessionDTO {
        SupabaseWorkoutSessionDTO(
            userId: userId,
            clientGeneratedId: clientGeneratedId,
            planId: nil,
            dayType: "pushA",
            trainingType: "pt3_sync_smoke_test",
            startedAt: Date(),
            endedAt: nil,
            readinessScore: nil,
            recoveryScore: nil,
            neuromuscularFatigueScore: nil,
            source: "pt3_sync_smoke_test",
            sessionRPE: nil,
            notes: "pt3_sync_smoke_test",
            syncStatus: "smoke",
            deviceId: "pt3-smoke",
            deletedAt: nil
        )
    }
}
