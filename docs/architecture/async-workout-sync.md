# Async Workout Sync

Workout logging is local-first.

When a user logs a set:

1. Local persistence writes the set immediately.
2. The UI continues without waiting for network.
3. A `SyncQueueItem` is created with entity type, payload JSON and idempotency key.
4. `SyncQueueService` applies consent and priority.
5. `SupabaseSyncService` later flushes pending items when auth, config, consent and connectivity allow it.
6. Production sync sends a workout batch to the `sync-workout-batch` Edge Function.
7. The Edge Function calls `pt3_sync_workout_batch(payload)` with the user's JWT.
8. Supabase processes the session, exercises and sets transactionally by `auth.uid()` plus `client_generated_id`.
9. Remote IDs and timestamps are mapped back locally.
10. Failures leave queue items waiting for retry or failed according to retryability.

Network failure, unauthenticated state, app kill, airplane mode or Supabase downtime must not block set logging, timers or workout completion.

## Queue Priorities

- High: workout sessions, workout exercises, workout sets.
- Normal: profile, body metrics, recovery metrics, recommendations, daily decisions, cardio prescriptions.
- Low: analytics snapshots and personalization model state.

## Consent Gates

All sync defaults are privacy-first and disabled. Workout sync is separate from profile sync. HealthKit-derived data and personalization state require their own explicit consent flags.

## Conflict Rules

- Client-generated IDs identify records across devices.
- Newer `updated_at` wins simple scalar conflicts.
- Newer `deleted_at` wins for soft deletes.
- Child sets merge by client-generated ID.
- Missing remote child rows never delete completed local sets.
- Unclear equal-timestamp conflicts keep local data and should surface a warning for later user review.

## Current Implementation

`SupabaseSyncKit` provides protocol-driven queueing, in-memory, file-backed and SwiftData-backed queue repositories, durable remote mapping and batch run stores, mappers, retry scheduling, consent checks, conflict resolution, a disabled-client fallback, a REST client factory and a production workout batch client. It is intentionally not called directly from SwiftUI views.

The preferred production route is:

1. `WorkoutBatchSyncService` builds a versioned batch payload from one local workout session and its pending exercise/set items.
2. `RemoteSyncRepository` invokes the `sync-workout-batch` Edge Function with the authenticated user token.
3. The Edge Function validates auth, avoids logging raw payloads and calls the transactional RPC.
4. The RPC writes `sync_batch_runs`, `sync_batch_entities`, `sync_entity_mappings`, `sync_mutation_receipts` and `analytics_invalidation_queue`.
5. The app stores returned remote mappings and marks queue items succeeded, duplicate/idempotent or failed.

Direct RLS upsert remains a development/debug fallback. It is no longer the preferred production path for finished workout batches.

## Durable Queue State

The app-facing sync queue can be backed by SwiftData through `SwiftDataLocalSyncQueueRepository`. It persists queue item identity, payload JSON, batch/session IDs, priority, status, consent requirements, retry metadata and completion timestamps. This lets pending, blocked and retryable work survive app restart or crash.

Retryable failures use `waitingForRetry` with `nextAttemptAt`. Stale `inFlight` items are reset during launch/resume recovery. Succeeded items can be retained for audit windows and cleaned up later by age.

Remote entity mappings and sync batch runs are also SwiftData-backed so returned remote IDs and batch status are not lost when the app exits.

## Launch and Resume Recovery

`SyncRecoveryService` runs on launch/resume boundaries:

- stale `inFlight` items are reset to `pending` or retry state
- duplicate queue items are coalesced by idempotency/entity identity
- config, auth and consent gates are evaluated before remote work is attempted
- foreground sync is recommended only when pending work is eligible
- background sync is scheduled only when work remains and the platform supports it

No recovery step deletes local workout sessions, exercises or sets.

The SwiftUI app shell forwards launch and active-resume events to `PT3AppEnvironment` through an injectable sync lifecycle handler. The default handler is no-op, which preserves preview/offline behavior until the concrete app runtime injects a Supabase-backed recovery service.

The iOS app entry now builds that concrete runtime through `PT3RuntimeEnvironment`. Missing config still produces disabled sync mode. Missing auth marks eligible queue work behind auth gates without deleting local workout data.

## Sync Orchestration

`SyncOrchestrator` coordinates queue draining:

- batchable workout queue items are grouped by `sessionClientId`
- items are marked in-flight before remote calls
- successful and duplicate responses persist remote mappings and mark items succeeded
- 401/auth failures mark items `blockedByAuth`
- missing config marks items `blockedByConfig`
- missing consent marks health/personalization items `blockedByConsent`
- retryable network/server failures mark items `waitingForRetry`
- non-retryable validation failures mark items failed

The orchestrator is service-only. SwiftUI views do not call Supabase directly.

## Workout Persistence Observer

`PT3Core` defines `WorkoutPersistenceEvent` and `WorkoutPersistenceObserver` so local persistence can announce workout writes without knowing about Supabase. `SupabaseSyncKit.SyncQueueWorkoutObserver` implements that protocol and creates queue items for:

- workout session create/update/finish
- workout exercise create/update
- workout set create/update

`WorkoutLoggingService` now accepts optional observers and provides async write-path helpers for session create/update, exercise create/update, set create/update and session finish. The existing synchronous set/finish helpers remain available for pure local calculations.

The observer catches queueing errors as warnings. It does not block the local workout write path, and `finishWorkoutSession` marks the session as batch-ready for later sync. When an auth-state provider is supplied, unauthenticated or expired-token queue items are marked `blockedByAuth`; consent-blocked items remain `blockedByConsent`.

## Live Validation Status

As of 2026-05-04, the remote schema is migrated through 000011. `SupabaseLiveSmokeTests` passes against the linked database, and `ProductionWorkoutSyncLiveTests` passes against the deployed `sync-workout-batch` function. The live proof covers authenticated transaction-backed workout batch sync, remote ID mapping, mutation receipts, analytics invalidation and duplicate-batch idempotency while preserving the local-first contract.

## Analytics Invalidation

Migrations 000005-000009 add `analytics_invalidation_queue` and lightweight triggers for synced workout, set, recovery, body metric and recommendation changes. These triggers enqueue analysis work only. They do not recompute analytics inline, and they do not change the workout logging path.

Server analysis Edge Functions can later process invalidations asynchronously and write versioned analysis runs, data quality reports, recommendation audits, outcome labels and feature snapshots.
