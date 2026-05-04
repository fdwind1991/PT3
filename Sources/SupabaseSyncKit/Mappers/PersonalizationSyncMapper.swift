import Foundation
import PT3Core

public struct PersonalizationSyncMapper: Sendable {
    private let encoder: JSONEncoder

    public init() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
    }

    public func dto<State: Encodable & Sendable>(
        userId: EntityID,
        modelType: String,
        modelVersion: String,
        state: State,
        featureSchemaVersion: String?,
        scienceRuleVersion: String?,
        guardrailVersion: String?,
        cloudSyncAllowed: Bool
    ) throws -> SupabasePersonalizationStateDTO {
        let data = try encoder.encode(state)
        let json = String(data: data, encoding: .utf8) ?? "{}"
        return SupabasePersonalizationStateDTO(
            userId: userId,
            modelType: modelType,
            modelVersion: modelVersion,
            stateJSON: json,
            featureSchemaVersion: featureSchemaVersion,
            scienceRuleVersion: scienceRuleVersion,
            guardrailVersion: guardrailVersion,
            cloudSyncAllowed: cloudSyncAllowed
        )
    }
}
