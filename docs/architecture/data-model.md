# Data Model

Core data families:

- User profile and preferences
- Exercise identity and biomechanics seed data
- Exercise stimulus profiles
- Workout plans and template days
- Workout sessions, exercises and sets
- Recovery metrics
- Muscle analytics snapshots
- Plateau events
- Coach recommendations
- Adaptive training decisions
- Cardio prescriptions
- Learning feature snapshots
- Training outcome labels
- Personalized muscle, exercise, recovery and cardio model state
- Contextual bandit state
- Prediction audit records
- Personalization model versions
- Privacy consent settings
- Sync metadata
- Profile setup and training-norm context
- Body metrics snapshots
- Strength baseline entries
- Movement strength profiles
- Upper/lower strength balance
- Profile learning/adaptive context
- Server analysis runs, data quality reports, recommendation audits, outcome labels, feature snapshots and invalidation queue entries
- Strong import preview records and warnings
- Supabase sync queue items, consent state and remote DTOs

Data model changes require tests, DTO review and documentation updates. Privacy-sensitive fields must be marked and evaluated before sync.

## Server Analysis Models

Supabase migrations 000005-000009 introduce backend analysis models:

- `analysis_runs` and `analysis_run_items` tie outputs to engine, science-rule and seed versions.
- `server_muscle_analytics_snapshots` stores recomputed backend analytics with confidence and input/output hashes.
- `data_quality_reports` and `data_quality_issues` record validation problems without blocking local logging.
- `recommendation_audits`, `recommendation_signals` and `recommendation_guardrails` make recommendations auditable.
- `recommendation_outcomes` labels next-session and future outcome windows from rule-based proxies.
- `feature_snapshots` stores versioned features with HealthKit/personalization consent constraints.
- `analytics_invalidation_queue` records data changes that require asynchronous recomputation.

## Import Preview Models

`StrongImportKit` introduces preview-only migration models:

- `StrongImportPreview`: generated sessions plus warnings and import summary.
- `StrongImportSummary`: source row count, imported session/exercise/set counts, skipped rows and unmatched exercise names.
- `StrongExerciseMappingPreview`: deterministic source-to-PT3 exercise mapping, set/session counts and review requirement.
- `StrongImportWarning`: row-level or exercise-level issues that must be shown before applying an import.
- `StrongImportConfiguration`: local parsing assumptions such as timezone, source weight unit and explicit model-compatibility defaults for required non-optional workout fields.

Generated `WorkoutSession` values use `source: .imported` and stable client-generated IDs. Strong CSV does not include per-set rest, tempo or RIR, so those fields are not inferred; any required non-optional compatibility values must come from `StrongImportConfiguration`. Unmatched exercises are imported as review-required custom IDs rather than silently treated as PT3 seed exercises. The current Settings workflow applies previews only after explicit user action and skips duplicate session IDs.

## Supabase Sync Models

`SupabaseSyncKit` maps local domain records to backend DTOs without making Supabase a source of truth for active logging.

- `SyncQueueItem`: local mutation envelope with entity type, operation, payload JSON, idempotency key, retry state and consent requirements.
- `SyncConsentState`: separate opt-in flags for workout, profile, HealthKit-derived, analytics, recommendation and personalization sync.
- `WorkoutSyncBatch`: session, exercises and sets grouped for async workout upload.
- `Supabase*DTO`: snake_case payloads matching Supabase migrations.
- `SupabaseRemoteIDMapping`: optional remote ID/server timestamp mapping after successful upsert.
- `SyncConflictRecord` and `SyncConflictResolution`: merge helpers for scalar fields and workout child rows.

HealthKit-derived DTOs must include explicit sync permission context. Personalization model state must include `cloud_sync_allowed`.

## User Profile and Strength Normalization Models

`UserProfile` separates identity display from training normalization:

- `genderIdentity`: optional profile/display context only.
- `biologicalSexForTraining`: optional physiology/training-prior context with explicit source.
- `trainingNormSex`: optional `male`/`female`/`unspecified` value used only by heuristic strength-normalization providers.

Profile data supports interpretation, not hard programming decisions. Incomplete profiles are valid.

Supporting models:

- `BodyMetricsSnapshot`: confirmed or imported body metrics with source and confidence.
- `BodyMetricReviewField`: UI-safe review metadata for optional imported body metric fields.
- `HealthKitImportedProfile`: temporary import review payload; it must be confirmed before applying to `UserProfile`.
- `StrengthBaselineEntry`: optional movement-pattern baseline with load, reps, RIR and e1RM estimate.
- `StrengthBaselineMovementOption`: profile setup movement options spanning horizontal/vertical press and pull, squat, hinge, hip thrust, knee flexion/extension and optional calf raise.
- `MovementStrengthProfile`: bodyweight-relative movement strength and heuristic strength level.
- `UpperLowerStrengthBalance`: press/pull/squat/hinge balance signal with confidence.
- `TrainingNormProfile`: weak profile-derived priors for early personalization.
- `ProfileLearningContext` and `AdaptiveProfileContext`: adapters passed into learning and adaptive engines.

## Personalized Learning Models

`PersonalizedLearningKit` stores model state as calibration data, not as a source of unchecked training decisions.

- `LearningFeatureSnapshot`: derived features for a daily, rolling or mesocycle context. It can include `ProfileLearningContext`; it must not include raw HealthKit samples.
- `TrainingOutcomeLabel`: proxy outcome labels for performance, fatigue, soreness, pain, adherence and cardio interference.
- `PersonalizedMuscleModelState`: MEV/MAV/MRV estimates, frequency, failure tolerance, soreness sensitivity and recovery-time estimate.
- `PersonalizedExerciseModelState`: keep/rotate/remove, personalized stimulus, fatigue, joint-stress risk and reward posterior.
- `PersonalizedRecoveryModelState`: per-user reliability of HRV, sleep, stress, soreness, deloads, light days and recovery walks.
- `PersonalizedCardioModelState`: cardio modality response and interference sensitivity.
- `ContextualBanditState`: bounded reward estimates for safe action options generated by rule-based engines.
- `PredictionAuditRecord`: explanation and guardrail trace for ML-assisted recommendations.
- `PersonalizationModelVersion`: feature schema, science rule and guardrail version linkage.
