# Async Workout Sync

Workout logging is local-first.

When a user logs a set:

1. Local persistence writes the set immediately.
2. The UI continues without waiting for network.
3. A `SyncQueueItem` is created with entity type, payload JSON and idempotency key.
4. `SyncQueueService` applies consent and priority.
5. `SupabaseSyncService` later flushes pending items when auth, config, consent and connectivity allow it.
6. Supabase upserts by `user_id` plus `client_generated_id`.
7. Remote IDs and timestamps can be mapped back locally when available.
8. Failures leave queue items pending with exponential backoff.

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

`SupabaseSyncKit` provides protocol-driven queueing, in-memory and file-backed queue repositories, mappers, retry scheduling, consent checks, conflict resolution, a disabled-client fallback and a REST client factory. It is intentionally not called directly from SwiftUI views.

## Workout Persistence Observer

`PT3Core` defines `WorkoutPersistenceEvent` and `WorkoutPersistenceObserver` so local persistence can announce workout writes without knowing about Supabase. `SupabaseSyncKit.SyncQueueWorkoutObserver` implements that protocol and creates queue items for:

- workout session create/update/finish
- workout exercise create/update
- workout set create/update

`WorkoutLoggingService` now accepts optional observers and provides async write-path helpers for session create/update, exercise create/update, set create/update and session finish. The existing synchronous set/finish helpers remain available for pure local calculations.

The observer catches queueing errors as warnings. It does not block the local workout write path, and `finishWorkoutSession` marks the session as batch-ready for later sync. When an auth-state provider is supplied, unauthenticated or expired-token queue items are marked `blockedByAuth`; consent-blocked items remain `blockedByConsent`.

## Live Validation Status

As of 2026-05-04, the remote schema is migrated and `SupabaseLiveSmokeTests` passes against the linked database. The live proof covers authenticated workout batch sync and duplicate-batch idempotency while preserving the local-first contract.

## Analytics Invalidation

Migrations 000005-000009 add `analytics_invalidation_queue` and lightweight triggers for synced workout, set, recovery, body metric and recommendation changes. These triggers enqueue analysis work only. They do not recompute analytics inline, and they do not change the workout logging path.

Server analysis Edge Functions can later process invalidations asynchronously and write versioned analysis runs, data quality reports, recommendation audits, outcome labels and feature snapshots.
