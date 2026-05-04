# Production Workout Batch Sync

PT 3.0 keeps workout logging local-first. Production batch sync is the reliable remote write path that runs after local workout data has already been saved.

## Flow

1. Local workout writes create queue items for the session, exercises and sets.
2. Finishing a workout marks the session batch-ready.
3. `WorkoutBatchSyncService` builds one batch payload from pending workout queue items.
4. `RemoteSyncRepository` invokes the `sync-workout-batch` Edge Function with the authenticated user's JWT.
5. The Edge Function verifies auth and calls `pt3_sync_workout_batch(payload)`.
6. The RPC processes the session, exercises and sets in one transaction.
7. The response returns remote mappings and structured warnings/errors.
8. Queue items are marked succeeded, duplicate/idempotent, retryable or non-retryable without deleting local workout data.

## Payload

The batch payload contains:

- `batchId`
- `idempotencyKey`
- `deviceId`
- `sentAt`
- `session`
- `exercises`
- `sets`

Payload `userId` is never trusted. The server uses `auth.uid()` for ownership.

## Response

The response contains:

- `status`: `succeeded`, `duplicate` or `failed`
- `batchId`
- `remoteMappings`
- `invalidationsCreated`
- `warnings`
- `errors`

Remote mappings include `entityType`, `clientGeneratedId`, `remoteId` and `updatedAt`.

## Database Support

Migrations 000010-000011 add:

- `sync_batch_runs`
- `sync_entity_mappings`
- `sync_error_logs`
- `sync_batch_entities`
- `pt3_sync_workout_batch(payload jsonb)`

The RPC writes mutation receipts using the existing queue idempotency key convention so legacy direct-upsert smoke tests and production batch sync can share receipt validation.

## Idempotency

Batch idempotency uses `unique(user_id, idempotency_key)` on `sync_batch_runs`.

Entity idempotency uses:

- `unique(user_id, client_generated_id)` on workout tables
- `unique(user_id, entity_type, client_generated_id)` on `sync_entity_mappings`
- `unique(user_id, idempotency_key)` on `sync_mutation_receipts`

Sending the same batch twice must not create duplicate workout rows, set rows, mappings or receipts.

## Validation

The RPC blocks:

- missing auth
- missing batch ID or idempotency key
- missing session
- missing session/exercise/set client IDs
- missing set parent exercise client ID
- negative reps
- negative load
- payload `userId` that differs from `auth.uid()`

The RPC warns, but does not necessarily block, suspicious values such as unusually high reps, load, session duration, pain score or RIR/RPE.

## Analytics Invalidation

Successful workout batch sync inserts an `analytics_invalidation_queue` row. This only schedules analysis; it does not run heavy recomputation in the workout transaction.

## Retry Behavior

- Missing config: queue items are blocked by config.
- Missing auth: queue items are blocked by auth.
- Network/5xx errors: durable `waitingForRetry` state.
- Validation errors: non-retryable failed state.
- Duplicate batch response: mark queue items succeeded/idempotent.

Local workout data is never deleted because the remote response omits a child row.

## Privacy

The Edge Function and RPC log counts, status, duration and structured error classes. They must not log tokens, keys, raw workout payloads, HealthKit samples or private notes.

Workout sync consent does not enable HealthKit-derived sync or personalization cloud sync.

## Local Durable State

Returned remote mappings are persisted locally through `RemoteEntityMappingStore`; the app-facing implementation is `SwiftDataRemoteEntityMappingStore`. Batch status is persisted through `SwiftDataSyncBatchRunStore`, and retry/error classes can be retained in `SwiftDataSyncErrorLogStore`.

This local state is separate from workout history. Losing remote connectivity or receiving a retryable server failure keeps local workout data intact and leaves queue items eligible for later retry.

## App Runtime Wiring

The iOS app runtime constructs the production batch-sync path through `PT3RuntimeEnvironment`. Workout start, set completion and finish events are emitted asynchronously after local state changes. `SyncOrchestrator` groups finished workout queue items by session client ID and classifies missing config, missing auth and missing consent locally without blocking workout logging.

## Live Status

On 2026-05-04, migrations 000010-000011 were pushed to the linked Supabase project and `sync-workout-batch` was deployed with `--use-api`. `ProductionWorkoutSyncLiveTests` passed against the remote project, proving transaction-backed sync, remote mappings, mutation receipts, analytics invalidation and duplicate-batch idempotency.

## Limitations

- The production batch endpoint covers workout sessions, exercises and sets. Other entity types continue through their existing queue/repository paths.
- Background execution is best effort; the iOS target now has permitted task identifiers, but foreground launch/resume recovery remains required.
- Realtime sync and cross-device conflict UI are out of scope for this layer.
