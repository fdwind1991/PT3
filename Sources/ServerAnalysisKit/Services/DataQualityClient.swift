import Foundation

public struct ServerDataQualityEngine: Sendable {
    public init() {}

    public func scan(_ input: DataQualityInput) -> DataQualityReport {
        var issues: [DataQualityIssue] = []
        let sessionGroups = Dictionary(grouping: input.sessions, by: \.clientGeneratedId)
        let exerciseGroups = Dictionary(grouping: input.exercises, by: \.clientGeneratedId)
        let sessionsByClientId = sessionGroups.compactMapValues(\.first)
        let exercisesByClientId = exerciseGroups.compactMapValues(\.first)
        let exerciseCounts = Dictionary(grouping: input.exercises, by: \.sessionClientId).mapValues(\.count)

        for (clientId, duplicates) in sessionGroups where duplicates.count > 1 {
            issues.append(issue("workout_session", clientId, "duplicate_client_generated_id", .blocking, "client_generated_id", "Duplicate workout session client_generated_id."))
        }
        for (clientId, duplicates) in exerciseGroups where duplicates.count > 1 {
            issues.append(issue("workout_exercise", clientId, "duplicate_client_generated_id", .blocking, "client_generated_id", "Duplicate workout exercise client_generated_id."))
        }
        for (clientId, duplicates) in Dictionary(grouping: input.sets, by: \.clientGeneratedId) where duplicates.count > 1 {
            issues.append(issue("workout_set", clientId, "duplicate_client_generated_id", .blocking, "client_generated_id", "Duplicate workout set client_generated_id."))
        }

        for session in input.sessions {
            if session.startedAt == nil {
                issues.append(issue("workout_session", session.clientGeneratedId, "missing_started_at", .blocking, "started_at", "Workout session is missing started_at."))
            }
            if let started = session.startedAt, let ended = session.endedAt, ended < started {
                issues.append(issue("workout_session", session.clientGeneratedId, "session_ended_before_started", .blocking, "ended_at", "Workout session ended before it started."))
            }
            if let started = session.startedAt, let ended = session.endedAt, ended.timeIntervalSince(started) > 5 * 60 * 60 {
                issues.append(issue("workout_session", session.clientGeneratedId, "session_duration_extreme", .warning, "ended_at", "Workout session duration is over five hours."))
            }
            if exerciseCounts[session.clientGeneratedId, default: 0] == 0 {
                issues.append(issue("workout_session", session.clientGeneratedId, "session_without_exercises", .warning, nil, "Workout session has no synced exercises."))
            }
        }

        for exercise in input.exercises {
            if exercise.exerciseId?.isEmpty != false {
                issues.append(issue("workout_exercise", exercise.clientGeneratedId, "missing_exercise_id", .blocking, "exercise_id", "Workout exercise is missing exercise_id."))
            }
            if exercise.exerciseOrder < 0 {
                issues.append(issue("workout_exercise", exercise.clientGeneratedId, "negative_exercise_order", .warning, "exercise_order", "Workout exercise order is negative."))
            }
            if sessionsByClientId[exercise.sessionClientId] == nil {
                issues.append(issue("workout_exercise", exercise.clientGeneratedId, "missing_session_reference", .blocking, "session_client_id", "Workout exercise references a missing session."))
            }
        }

        var setNumbers = Set<String>()
        var previousE1RMByExercise = [String: Double]()
        for set in input.sets {
            if let reps = set.reps, reps < 0 {
                issues.append(issue("workout_set", set.clientGeneratedId, "negative_reps", .blocking, "reps", "Workout set has negative reps."))
            }
            if let reps = set.reps, reps > 100 {
                issues.append(issue("workout_set", set.clientGeneratedId, "reps_extreme", .warning, "reps", "Workout set reps are unusually high."))
            }
            if let loadKg = set.loadKg, loadKg < 0 {
                issues.append(issue("workout_set", set.clientGeneratedId, "negative_load", .blocking, "load_kg", "Workout set has negative load."))
            }
            if let loadKg = set.loadKg, loadKg > 1_000 {
                issues.append(issue("workout_set", set.clientGeneratedId, "load_extreme", .warning, "load_kg", "Workout set load is unusually high."))
            }
            if let rir = set.rir, rir < 0 || rir > 10 {
                issues.append(issue("workout_set", set.clientGeneratedId, "rir_out_of_range", .warning, "rir", "RIR is outside 0...10."))
            }
            if let rpe = set.rpe, rpe < 0 || rpe > 10 {
                issues.append(issue("workout_set", set.clientGeneratedId, "rpe_out_of_range", .warning, "rpe", "RPE is outside 0...10."))
            }
            if let pain = set.painScore, pain > 7 {
                issues.append(issue("workout_set", set.clientGeneratedId, "high_pain", .warning, "pain_score", "Pain score is high and should be reviewed."))
            }
            if exercisesByClientId[set.workoutExerciseClientId] == nil {
                issues.append(issue("workout_set", set.clientGeneratedId, "missing_exercise_reference", .blocking, "workout_exercise_client_id", "Workout set references a missing exercise."))
            }
            let duplicateKey = "\(set.workoutExerciseClientId):\(set.setNumber)"
            if setNumbers.contains(duplicateKey) {
                issues.append(issue("workout_set", set.clientGeneratedId, "duplicate_set_number", .warning, "set_number", "Duplicate set number for the same exercise."))
            }
            setNumbers.insert(duplicateKey)

            if let e1RM = set.estimatedOneRepMax {
                let previous = previousE1RMByExercise[set.workoutExerciseClientId]
                if let previous, previous > 0, e1RM / previous > 1.35 {
                    issues.append(issue("workout_set", set.clientGeneratedId, "estimated_one_rep_max_jump", .warning, "estimated_one_rep_max", "Estimated 1RM jumped by more than 35 percent from the previous exposure."))
                }
                previousE1RMByExercise[set.workoutExerciseClientId] = e1RM
            }
        }

        let sortedBodyMetrics = input.bodyMetrics.sorted { $0.measuredAt < $1.measuredAt }
        var previousBodyMetric: ServerBodyMetricRecord?
        for metric in sortedBodyMetrics {
            if let mass = metric.bodyMassKg, mass < 30 || mass > 250 {
                issues.append(issue("body_metric_snapshot", metric.clientGeneratedId, "body_mass_out_of_range", .warning, "body_mass_kg", "Body mass is outside expected human review range."))
            }
            if let height = metric.heightCm, height < 120 || height > 230 {
                issues.append(issue("body_metric_snapshot", metric.clientGeneratedId, "height_out_of_range", .warning, "height_cm", "Height is outside expected human review range."))
            }
            if let previous = previousBodyMetric,
               let previousMass = previous.bodyMassKg,
               let mass = metric.bodyMassKg,
               abs(mass - previousMass) > 5,
               metric.measuredAt.timeIntervalSince(previous.measuredAt) <= 24 * 60 * 60 {
                issues.append(issue("body_metric_snapshot", metric.clientGeneratedId, "body_mass_jump", .warning, "body_mass_kg", "Body mass changed by more than 5 kg within 24 hours."))
            }
            previousBodyMetric = metric
        }

        for metric in input.recoveryMetrics {
            if metric.healthKitDerived && !metric.cloudSyncAllowed {
                issues.append(issue("recovery_metric", metric.clientGeneratedId, "healthkit_without_cloud_consent", .blocking, "cloud_sync_allowed", "HealthKit-derived recovery metric is not allowed for cloud analysis."))
            }
            if let hrv = metric.hrvSDNN, hrv < 5 || hrv > 250 {
                issues.append(issue("recovery_metric", metric.clientGeneratedId, "hrv_unrealistic", .warning, "hrv_sdnn", "HRV value is outside review range."))
            }
            if let rhr = metric.restingHeartRate, rhr < 35 || rhr > 120 {
                issues.append(issue("recovery_metric", metric.clientGeneratedId, "rhr_unrealistic", .warning, "resting_heart_rate", "Resting heart rate is outside review range."))
            }
            if let sleep = metric.sleepDurationMinutes, sleep > 900 {
                issues.append(issue("recovery_metric", metric.clientGeneratedId, "sleep_duration_extreme", .warning, "sleep_duration_minutes", "Sleep duration is over 15 hours."))
            }
        }

        let blocking = issues.filter { $0.severity == .blocking }.count
        let warnings = issues.filter { $0.severity == .warning }.count
        let infos = issues.filter { $0.severity == .info }.count
        let score = max(0, 100 - Double(blocking * 25 + warnings * 8 + infos * 2))
        let status: DataQualityStatus = blocking > 0 ? .blockingIssues : warnings > 0 ? .warnings : .clean
        return DataQualityReport(issues: issues, score: score, status: status)
    }

    private func issue(
        _ entityType: String,
        _ clientId: String?,
        _ type: String,
        _ severity: DataQualitySeverity,
        _ field: String?,
        _ message: String
    ) -> DataQualityIssue {
        DataQualityIssue(entityType: entityType, entityClientId: clientId, issueType: type, severity: severity, fieldName: field, message: message)
    }
}
