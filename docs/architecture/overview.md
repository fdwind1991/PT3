# Architecture Overview

PT 3.0 is organized as testable Swift modules with UI kept separate from business logic.

## Modules

- `AppShell`: app entry, navigation, Today/Train/Insights shell and dependency wiring.
- `WorkoutLogging`: sessions, exercises, sets, rest timers and logging services.
- `ExerciseLibrary`: exercise browsing, seed data and substitutions.
- `HypertrophyScienceKit`: effective stimulus, volume, recovery, plateau and recommendation rules.
- `ExerciseBiomechanicsSeedKit`: evidence-informed exercise biomechanics seed database.
- `AdaptiveTrainingOS`: daily training, cardio, split and response decisions.
- `PersonalizedLearningKit`: local-first personalization layer for feature snapshots, outcome labels, response models, guarded bandit action scoring, confidence, model versioning and Core ML fallback.
- `MuscleAnalytics`: weekly muscle volume, balance and recovery debt.
- `RecoveryEngine`: subjective and HealthKit recovery context.
- `HealthKitIntegration`: HealthKit permissions and local data adapters.
- `Profile`: profile setup, HealthKit profile import review, body metrics, strength normalization and profile context adapters.
- `WatchApp`: compact watch logging, timers, heart rate and quick feedback.
- `SyncEngine`: offline-first queueing, conflict resolution and backend API boundary.
- `SupabaseSyncKit`: optional Supabase implementation of async sync, consent gates, DTO mapping, retry/backoff and conflict resolution.
- `ServerAnalysisKit`: backend analysis client and rule-based validators for data quality, recommendation audit, outcome labeling and feature snapshot consent.
- `StrongImportKit`: review-first Strong CSV migration parser that converts exported workout rows into imported `WorkoutSession` previews without persistence side effects.
- `Dashboard`: legacy and detail dashboard surfaces that are being superseded by the Today-first shell.
- `Settings`: privacy, export/delete, sync and preferences.

## UI Shell

`PT3AppUI` now uses a three-tab Apple-native shell:

1. `Today`: the primary daily coaching surface.
2. `Train`: workout start, set logging, rest timer and completion flow.
3. `Insights`: calm summaries for muscle analytics, recovery, cardio, progress and learning confidence.

Secondary surfaces are presented through native sheets or NavigationStack routes: exercise library, recommendation detail, cardio prescription, onboarding and settings.

SwiftUI views map ViewModel UI state to components only. Business rules remain in `PT3Core`, `HypertrophyScienceKit`, `AdaptiveTrainingOS` and `PersonalizedLearningKit`.

## Local Preview Runner

`PT3MacPreviewApp` is a SwiftPM macOS preview executable that hosts `PT3AppUI.PT3AppContainerView` for local smoke testing before a full iOS/watchOS Xcode project exists. It must remain a thin app shell and must not contain product logic.

## Native App Targets

`PT3.xcodeproj` provides thin native simulator hosts without duplicating the SwiftPM source tree:

- `PT3iOSApp` is the iOS app target and shared scheme. It hosts `PT3AppUI.PT3AppContainerView` through `Apps/PT3iOSApp/PT3iOSApp.swift` and uses placeholder bundle id `com.pt3.preview`.
- `PT3WatchApp` is the shared watchOS scheme. The native target is named `PT3WatchAppHost` so Xcode can import the SwiftPM module named `PT3WatchApp` without build-product collisions. It uses placeholder bundle id `com.pt3.preview.watchkitapp` and companion id `com.pt3.preview`.

These app entry points are wiring only. They inject demo/mock UI state where real persistence, HealthKit authorization and backend sync are not yet connected. They must not contain business logic.

## Data Flow

HealthKit + user input + workout logs
-> analytics engines
-> daily decision service
-> recommendation engine
-> user accepts/dismisses
-> updated plan
-> logging
-> self-learning response model

SwiftData/local persistence is the immediate source of truth. Sync is asynchronous and must not block logging.

## Import Flow

Historical app imports must be reviewable before they touch local persistence. `StrongImportKit` currently supports Strong CSV exports with columns for workout date, workout name, duration, exercise name, set order, weight, reps, distance, seconds and RPE.

The importer produces a `StrongImportPreview` containing imported `WorkoutSession` values, exercise mapping previews, warnings and a summary. It marks sessions as `source: .imported`, uses stable client-generated IDs, maps known Strong exercise names to PT3 seed exercise IDs where deterministic, and preserves unmatched names as review-required custom exercise IDs. The Settings > Data workflow lets the user pick a Strong CSV, review automatic mappings and warnings, then explicitly add only new imported sessions to local app state. It does not silently overwrite existing workout data, enqueue sync, infer RIR/rest/tempo, or delete user data.

## Supabase Sync Flow

Supabase is an optional backend, not a runtime dependency for workout logging:

1. Local persistence stores workout sessions, exercises and sets immediately.
2. `SyncQueueItem` records are created with client-generated IDs and idempotency keys.
3. `SyncConsentService` blocks profile, HealthKit-derived and personalization payloads unless the matching consent flag is enabled.
4. `SupabaseSyncService` flushes pending queue items only when config, auth and consent allow it.
5. Finished workout batches use the `sync-workout-batch` Edge Function and `pt3_sync_workout_batch` RPC for transaction-backed session/exercise/set writes.
6. `SupabaseRemoteSyncRepository` keeps direct authenticated RLS upsert as a development fallback for non-production batch paths.
7. `SupabaseSyncConflictResolver` keeps completed local workout data when remote state is incomplete or ambiguous.

If Supabase config is missing, the client factory returns disabled sync and the app remains offline-capable.

Remote status as of 2026-05-04: the linked Supabase project has migrations 000001-000011 applied. Auth, unauthenticated RLS denial, authenticated own-row RLS, production workout batch sync/idempotency, remote mappings, analytics invalidation and server analysis Edge Function smoke tests are live-proven.

## Server Analysis Flow

Synced rows can trigger lightweight invalidation queue entries in Supabase. Edge Functions process those rows under the authenticated user's RLS context and write versioned analysis runs, data quality reports, recommendation audits, outcome labels and feature snapshots.

This flow is asynchronous. It must not block set logging, rest timers, workout completion or local recommendations.

## Personalized Learning Flow

Rule-based engines remain the safety authority. `PersonalizedLearningKit` calibrates those decisions per user:

1. Workout, muscle analytics, recovery, neuromuscular fatigue and cardio status are converted into `LearningFeatureSnapshot`.
2. Later performance, soreness, pain, adherence and cardio-interference proxies become `TrainingOutcomeLabel`.
3. Interpretable models update muscle, exercise, recovery and cardio response states.
4. `TrainingActionBanditService` scores only rule-generated safe actions.
5. `SafePolicyGuardrailService` blocks or downgrades unsafe personalization before any recommendation reaches the user.
6. `LearningExplanationService` records why the app is confident, uncertain, blocked or downgraded.

Core ML is optional and on-device only. If no model exists, or schema/consent/data thresholds fail, the app must keep working through interpretable fallback models.

## Profile Context Flow

Profile setup is an input adapter, not a programming authority:

1. The user can enter profile fields manually or import selected HealthKit profile fields.
2. Imported fields are reviewed and confirmed before updating `UserProfile`.
3. `StrengthLevelService` converts optional strength baselines into bodyweight-relative movement profiles.
4. `UpperLowerStrengthBalanceService` creates a confidence-scored balance signal.
5. `TrainingNormProfileService` creates weak profile-priors for early personalization.
6. `ProfileLearningContext` and `AdaptiveProfileContext` pass that context to learning/adaptive engines.

Settings links to profile editing through the same setup flow. The app environment injects the profile HealthKit importer so iOS can request profile fields after a user action while previews and unsupported platforms stay no-op/manual.

Gender identity is not used for strength standards. Training-norm sex is optional and affects only normalized scores, never raw performance or hard-coded split decisions.
