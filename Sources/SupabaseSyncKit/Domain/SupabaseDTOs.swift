import Foundation
import PT3Core

public struct SupabaseProfileDTO: Codable, Equatable, Sendable {
    public var id: EntityID
    public var displayName: String?
    public var preferredName: String?
    public var genderIdentity: String?
    public var biologicalSexForTraining: String?
    public var trainingNormSex: String?
    public var birthYear: Int?
    public var heightCm: Double?
    public var currentBodyMassKg: Double?
    public var preferredUnits: String?
    public var trainingExperience: String?
    public var primaryGoal: String?
    public var naturalBodybuildingAssumption: Bool
    public var profileCompletenessScore: Double
    public var healthKitProfileSyncEnabled: Bool
    public var bodyMassAutoSyncEnabled: Bool
    public var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case preferredName = "preferred_name"
        case genderIdentity = "gender_identity"
        case biologicalSexForTraining = "biological_sex_for_training"
        case trainingNormSex = "training_norm_sex"
        case birthYear = "birth_year"
        case heightCm = "height_cm"
        case currentBodyMassKg = "current_body_mass_kg"
        case preferredUnits = "preferred_units"
        case trainingExperience = "training_experience"
        case primaryGoal = "primary_goal"
        case naturalBodybuildingAssumption = "natural_bodybuilding_assumption"
        case profileCompletenessScore = "profile_completeness_score"
        case healthKitProfileSyncEnabled = "healthkit_profile_sync_enabled"
        case bodyMassAutoSyncEnabled = "body_mass_auto_sync_enabled"
        case deletedAt = "deleted_at"
    }
}

public struct SupabaseBodyMetricSnapshotDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var measuredAt: Date
    public var bodyMassKg: Double?
    public var heightCm: Double?
    public var bodyFatPercentage: Double?
    public var leanBodyMassKg: Double?
    public var source: String
    public var confidence: Double
    public var userConfirmed: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case measuredAt = "measured_at"
        case bodyMassKg = "body_mass_kg"
        case heightCm = "height_cm"
        case bodyFatPercentage = "body_fat_percentage"
        case leanBodyMassKg = "lean_body_mass_kg"
        case source
        case confidence
        case userConfirmed = "user_confirmed"
    }
}

public struct SupabaseWorkoutSessionDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var planId: EntityID?
    public var dayType: String
    public var trainingType: String?
    public var startedAt: Date
    public var endedAt: Date?
    public var readinessScore: Double?
    public var recoveryScore: Double?
    public var neuromuscularFatigueScore: Double?
    public var source: String
    public var sessionRPE: Double?
    public var notes: String
    public var syncStatus: String?
    public var deviceId: String?
    public var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case planId = "plan_id"
        case dayType = "day_type"
        case trainingType = "training_type"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case readinessScore = "readiness_score"
        case recoveryScore = "recovery_score"
        case neuromuscularFatigueScore = "neuromuscular_fatigue_score"
        case source
        case sessionRPE = "session_rpe"
        case notes
        case syncStatus = "sync_status"
        case deviceId = "device_id"
        case deletedAt = "deleted_at"
    }
}

public struct SupabaseWorkoutExerciseDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var sessionClientId: EntityID
    public var exerciseId: EntityID
    public var exerciseName: String?
    public var exerciseOrder: Int
    public var targetSets: Int
    public var targetRepMin: Int
    public var targetRepMax: Int
    public var targetRIR: Double
    public var notes: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case sessionClientId = "session_client_id"
        case exerciseId = "exercise_id"
        case exerciseName = "exercise_name"
        case exerciseOrder = "exercise_order"
        case targetSets = "target_sets"
        case targetRepMin = "target_rep_min"
        case targetRepMax = "target_rep_max"
        case targetRIR = "target_rir"
        case notes
    }
}

public struct SupabaseWorkoutSetDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var workoutExerciseClientId: EntityID
    public var setNumber: Int
    public var setType: String
    public var loadKg: Double
    public var reps: Int
    public var targetReps: Int?
    public var rir: Double?
    public var rpe: Double?
    public var tempoEccentric: Int
    public var tempoPauseLengthened: Int
    public var tempoConcentric: Int
    public var tempoPauseShortened: Int
    public var restSeconds: Int
    public var completedAt: Date?
    public var isPR: Bool
    public var estimatedOneRepMax: Double
    public var volumeLoad: Double
    public var effectiveRepsEstimate: Double
    public var painScore: Double?
    public var techniqueScore: Double?
    public var romQualityScore: Double?
    public var perceivedJointStress: Double?
    public var formBreakdown: Bool
    public var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case workoutExerciseClientId = "workout_exercise_client_id"
        case setNumber = "set_number"
        case setType = "set_type"
        case loadKg = "load_kg"
        case reps
        case targetReps = "target_reps"
        case rir
        case rpe
        case tempoEccentric = "tempo_eccentric"
        case tempoPauseLengthened = "tempo_pause_lengthened"
        case tempoConcentric = "tempo_concentric"
        case tempoPauseShortened = "tempo_pause_shortened"
        case restSeconds = "rest_seconds"
        case completedAt = "completed_at"
        case isPR = "is_pr"
        case estimatedOneRepMax = "estimated_one_rep_max"
        case volumeLoad = "volume_load"
        case effectiveRepsEstimate = "effective_reps_estimate"
        case painScore = "pain_score"
        case techniqueScore = "technique_score"
        case romQualityScore = "rom_quality_score"
        case perceivedJointStress = "perceived_joint_stress"
        case formBreakdown = "form_breakdown"
        case deletedAt = "deleted_at"
    }
}

public struct SupabaseRecoveryMetricDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var metricDate: Date
    public var hrvSDNN: Double?
    public var restingHeartRate: Double?
    public var sleepDurationMinutes: Int?
    public var sleepQuality: Double?
    public var sorenessScore: Double?
    public var stressScore: Double?
    public var subjectiveReadiness: Double?
    public var calculatedReadiness: Double?
    public var source: String
    public var healthKitDerived: Bool
    public var cloudSyncAllowed: Bool
    public var notes: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case metricDate = "metric_date"
        case hrvSDNN = "hrv_sdnn"
        case restingHeartRate = "resting_heart_rate"
        case sleepDurationMinutes = "sleep_duration_minutes"
        case sleepQuality = "sleep_quality"
        case sorenessScore = "soreness_score"
        case stressScore = "stress_score"
        case subjectiveReadiness = "subjective_readiness"
        case calculatedReadiness = "calculated_readiness"
        case source
        case healthKitDerived = "healthkit_derived"
        case cloudSyncAllowed = "cloud_sync_allowed"
        case notes
    }
}

public struct SupabaseCoachRecommendationDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var recommendationType: String
    public var priority: String
    public var title: String
    public var explanation: String
    public var action: String
    public var confidence: Double?
    public var evidenceGrade: String?
    public var accepted: Bool
    public var dismissed: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case recommendationType = "recommendation_type"
        case priority
        case title
        case explanation
        case action
        case confidence
        case evidenceGrade = "evidence_grade"
        case accepted
        case dismissed
    }
}

public struct SupabaseDailyTrainingDecisionDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var decisionDate: Date
    public var selectedTrainingType: String
    public var priority: String
    public var confidence: Double
    public var readinessClassification: String
    public var expectedStimulus: Double
    public var expectedFatigueCost: Double
    public var interferenceRisk: Double
    public var explanation: String
    public var acceptedByUser: Bool
    public var completed: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case decisionDate = "decision_date"
        case selectedTrainingType = "selected_training_type"
        case priority
        case confidence
        case readinessClassification = "readiness_classification"
        case expectedStimulus = "expected_stimulus"
        case expectedFatigueCost = "expected_fatigue_cost"
        case interferenceRisk = "interference_risk"
        case explanation
        case acceptedByUser = "accepted_by_user"
        case completed
    }
}

public struct SupabaseSyncMutationReceiptDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientMutationId: EntityID
    public var idempotencyKey: String
    public var entityType: String
    public var entityClientId: EntityID
    public var operation: String
    public var appliedAt: Date?
    public var resultStatus: String
    public var resultHash: String?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientMutationId = "client_mutation_id"
        case idempotencyKey = "idempotency_key"
        case entityType = "entity_type"
        case entityClientId = "entity_client_id"
        case operation
        case appliedAt = "applied_at"
        case resultStatus = "result_status"
        case resultHash = "result_hash"
    }
}

public struct SupabaseCardioPrescriptionDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var clientGeneratedId: EntityID
    public var prescriptionDate: Date
    public var cardioType: String
    public var goal: String
    public var durationMinutes: Int
    public var targetHeartRateMin: Int?
    public var targetHeartRateMax: Int?
    public var targetZone: Int?
    public var targetRPE: Double
    public var preferredTiming: String
    public var interferenceRisk: Double
    public var lowerBodyFatigueRisk: Double
    public var explanation: String
    public var completed: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case clientGeneratedId = "client_generated_id"
        case prescriptionDate = "prescription_date"
        case cardioType = "cardio_type"
        case goal
        case durationMinutes = "duration_minutes"
        case targetHeartRateMin = "target_heart_rate_min"
        case targetHeartRateMax = "target_heart_rate_max"
        case targetZone = "target_zone"
        case targetRPE = "target_rpe"
        case preferredTiming = "preferred_timing"
        case interferenceRisk = "interference_risk"
        case lowerBodyFatigueRisk = "lower_body_fatigue_risk"
        case explanation
        case completed
    }
}

public struct SupabasePersonalizationStateDTO: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var modelType: String
    public var modelVersion: String
    public var stateJSON: String
    public var featureSchemaVersion: String?
    public var scienceRuleVersion: String?
    public var guardrailVersion: String?
    public var cloudSyncAllowed: Bool

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case modelType = "model_type"
        case modelVersion = "model_version"
        case stateJSON = "state_json"
        case featureSchemaVersion = "feature_schema_version"
        case scienceRuleVersion = "science_rule_version"
        case guardrailVersion = "guardrail_version"
        case cloudSyncAllowed = "cloud_sync_allowed"
    }
}
