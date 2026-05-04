import Foundation
import PT3Core

public struct RecoverySyncMapper: Sendable {
    public init() {}

    public func dto(from metric: RecoveryMetric, healthKitDerived: Bool, cloudSyncAllowed: Bool, source: String = "local") -> SupabaseRecoveryMetricDTO {
        SupabaseRecoveryMetricDTO(
            userId: metric.userId,
            clientGeneratedId: metric.id,
            metricDate: metric.date,
            hrvSDNN: metric.hrvSDNN,
            restingHeartRate: metric.restingHeartRate,
            sleepDurationMinutes: metric.sleepDurationHours.map { Int($0 * 60) },
            sleepQuality: metric.sleepQuality,
            sorenessScore: metric.sorenessScore,
            stressScore: metric.stressScore,
            subjectiveReadiness: metric.subjectiveReadiness,
            calculatedReadiness: metric.calculatedReadiness,
            source: source,
            healthKitDerived: healthKitDerived,
            cloudSyncAllowed: cloudSyncAllowed,
            notes: metric.notes
        )
    }
}
