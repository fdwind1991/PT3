import Foundation

public struct AnalysisInvalidationRuleInspector: Sendable {
    public init() {}

    public func migrationCreatesLightweightTriggers(_ sql: String) -> Bool {
        sql.contains("analytics_invalidation_queue")
            && sql.contains("pt3_enqueue_analysis_invalidation")
            && sql.contains("after insert or update on public.workout_sets")
            && !sql.lowercased().contains("recompute-user-analytics")
    }
}
