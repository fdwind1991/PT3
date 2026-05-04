# Sync Architecture

PT 3.0 is offline-first.

- Local storage is the immediate source of truth.
- External persistence happens through an abstract `SyncService`.
- No direct database credentials are allowed in the app.
- Writes should be queued when offline and retried with backoff.
- Records need client-generated IDs, timestamps and soft-delete support.
- Simple scalar conflicts can use last-write-wins.
- Sessions and sets need merge-aware conflict handling to avoid data loss.

HealthKit data must not be synced unless the user explicitly enables it.

## Supabase MVP

`SupabaseSyncKit` is the first concrete backend adapter. It keeps the same local-first contract:

- App config comes from Info.plist, xcconfig or process environment.
- Missing config returns disabled sync mode.
- Supabase URL plus publishable/anon key are allowed for client-authenticated requests.
- Service-role keys are forbidden in app code, SwiftPM, Xcode config and Git.
- Remote writes use authenticated user tokens plus RLS.
- Queue items are retried with exponential backoff.
- Workout records have high queue priority; analytics and personalization state are lower priority.
- HealthKit-derived and personalization payloads are blocked unless explicit consent flags are enabled.
- `WorkoutPersistenceEvent` in `PT3Core` lets local workout writes notify sync observers without importing Supabase.
- `SyncQueueWorkoutObserver` converts those events to queue items and never blocks the local write path.
- `WorkoutLoggingService` can be initialized with persistence observers so session, exercise, set and finish writes queue sync work from the concrete workout logging lifecycle while preserving local-first behavior.
- `SUPABASE_ENABLE_SYNC` accepts only `true` or `false` after trimming whitespace and surrounding quotes. Invalid values disable sync safely and produce only non-secret diagnostic messages.
- Finished workout batches use the production `sync-workout-batch` Edge Function and transactional `pt3_sync_workout_batch` RPC as the preferred remote path.
- SwiftData-backed queue, remote mapping, sync batch run and sync error log stores are available for durable app sync state. The file-backed repository remains useful for package-level tests and non-app contexts.
- `SyncRecoveryService` resets stale in-flight items on app launch/resume, coalesces duplicate queue items and schedules safe foreground/background sync attempts when config, auth and consent allow it.
- `SyncOrchestrator` drains batchable workout items, persists remote mappings, stores batch runs and classifies retryable, auth, config and consent states without blocking local workout writes.
- `PT3RuntimeEnvironment` now wires config, Keychain-backed session state, consent state, SwiftData sync stores, queue observation, lifecycle recovery and safe status snapshots into the iOS app environment.
- `SyncStatusProvider` exposes only counts, timestamps, safe auth state and error codes for future debug/settings visibility.
- Settings exposes an explicit account and sync-consent flow. Email/password sign-in is user-initiated, workout sync is a separate opt-in, and enabling workout sync does not enable HealthKit-derived or personalization cloud sync.

## Tables Synced

- `profiles`
- `body_metric_snapshots`
- `workout_sessions`
- `workout_exercises`
- `workout_sets`
- `recovery_metrics`
- `muscle_analytics_snapshots`
- `coach_recommendations`
- `daily_training_decisions`
- `cardio_prescriptions`
- `personalization_model_states`

## Conflict Handling

Client-generated IDs define identity. Newer `updated_at` wins for simple fields, newer `deleted_at` wins for soft deletes, and child workout sets merge by client-generated ID. A remote response that omits a local set must never delete that completed set.

See `docs/architecture/async-workout-sync.md` and `docs/architecture/supabase-backend.md`.

## Durable App Sync State

SwiftData persistence covers local sync state that must survive app restart:

- `PersistentSyncQueueItem`
- `PersistentRemoteEntityMapping`
- `PersistentSyncBatchRun`
- `PersistentSyncErrorLog`

Queue items store only consent-approved sync payloads. They do not store tokens, passwords, service-role keys or raw HealthKit samples. Retry state is durable through `attemptCount`, `nextAttemptAt`, `retryable`, `lastErrorCode` and `lastErrorMessage`.

Remote mappings are keyed by user, entity type and client-generated ID so a duplicate batch can map back to the same remote rows after restart. See `docs/architecture/sync-persistence.md`.

## Background Scheduling

Background sync is best effort. iOS may delay or skip background refresh/processing tasks, so PT 3.0 also runs foreground recovery on launch and resume. The scheduler is platform guarded: iOS can use `BGTaskScheduler`, while macOS preview, watchOS and tests can use the no-op scheduler.

See `docs/architecture/background-sync-scheduling.md`.

## Auth Runtime and Observability

The app runtime restores Supabase session state on launch/resume and keeps the app usable without config or login. Auth tokens are kept behind session storage and are never exposed through sync status snapshots. See `docs/architecture/auth-sync-runtime.md` and `docs/architecture/sync-observability.md`.

The account settings flow is documented in `docs/architecture/account-sync-consent.md`.

## Server Analysis Layer

Synced data can be recomputed server-side without changing the local-first app contract. The server analysis layer stores versioned `analysis_runs`, data quality reports, recommendation audits, outcome labels and feature snapshots. It uses Edge Functions with the authenticated user's JWT and RLS.

Workout, set, body metric, recovery metric and recommendation changes enqueue lightweight invalidation rows in `analytics_invalidation_queue`. The triggers do not recompute analytics inline; they only mark what needs analysis.

## Live Smoke Testing

`SupabaseLiveSmokeTests` are opt-in and require:

- `SUPABASE_ENABLE_SYNC=true`
- `PT3_ENABLE_LIVE_SUPABASE_TESTS=true`
- `PT3_TEST_SUPABASE_EMAIL`
- `PT3_TEST_SUPABASE_PASSWORD`

Optional cross-user RLS checks use:

- `PT3_TEST_SUPABASE_EMAIL_2`
- `PT3_TEST_SUPABASE_PASSWORD_2`

Without those values, live tests skip and the normal suite remains green.

On 2026-05-04, the linked remote project showed local/remote migration parity for 000001-000011. `SupabaseLiveSmokeTests` passed against the remote database, proving Auth sign-in, unauthenticated RLS denial, own-row RLS, cross-user RLS when both ignored test users are configured, workout batch sync and duplicate-batch idempotency. `ServerAnalysisLiveSmokeTests` passed against deployed analysis Edge Functions.

Production workout batch smoke tests additionally require:

- `PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true`

On 2026-05-04, local/remote migration parity was extended through 000011. `ProductionWorkoutSyncLiveTests` passed against the deployed `sync-workout-batch` Edge Function, proving transaction-backed session/exercise/set sync, remote mappings, batch logs, mutation receipts, analytics invalidation and duplicate-batch idempotency.
