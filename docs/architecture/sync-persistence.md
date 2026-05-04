# Sync Persistence

PT 3.0 keeps workout logging local-first. Durable sync persistence exists so the sync engine can recover after app restart, crash, airplane mode or auth changes without losing local workout data.

## Scope

SwiftData-backed sync state covers:

- queue items waiting for remote sync
- remote entity mappings returned by Supabase
- sync batch run status
- structured sync error logs
- retry/backoff state

It does not replace workout persistence, profile persistence or HealthKit storage. It stores sync coordination state only.

## SwiftData Models

`PersistentSyncQueueItem` stores entity type, client ID, operation, payload JSON, idempotency key, batch/session IDs, priority, status, consent flags, timestamps, retry metadata and completion timestamp.

`PersistentRemoteEntityMapping` stores the mapping from user, entity type and client-generated ID to remote ID, plus first/last seen batch IDs.

`PersistentSyncBatchRun` stores local batch status, entity counts, duration and request/response hashes.

`PersistentSyncErrorLog` stores structured error class, entity context and retryability.

None of these models may store tokens, passwords, service-role keys, raw HealthKit samples or unconsented HealthKit-derived payloads.

## Queue Repository

`SwiftDataLocalSyncQueueRepository` implements the `LocalSyncQueueRepository` contract:

- enqueue and upsert queue items
- return pending and due retry items
- mark items in-flight, succeeded, failed, blocked or waiting for retry
- reset stale in-flight items on launch
- coalesce duplicate idempotency/entity updates
- clean up succeeded items by age
- count queue items by status

Retryable errors move items to `waitingForRetry` with a durable `nextAttemptAt`. Non-retryable validation failures move items to `failed`.

## Mapping and Batch Stores

`SwiftDataRemoteEntityMappingStore` persists remote IDs returned by `sync-workout-batch`. Mappings are keyed by user, entity type and client-generated ID so retries and duplicate batches can resolve to the same remote rows.

`SwiftDataSyncBatchRunStore` persists local batch run state. `SwiftDataSyncErrorLogStore` preserves structured error summaries without raw payload logging.

## Launch Recovery

`SyncRecoveryService` is intended to run on app launch and resume:

1. Reset stale `inFlight` items to pending/retry state.
2. Coalesce duplicate queue items.
3. Check Supabase config.
4. Check auth state.
5. Check sync consent.
6. Recommend foreground sync only when eligible pending work exists.
7. Schedule background sync if supported and useful.

Recovery never deletes local workout sessions, exercises or sets.

`PT3AppEnvironment` exposes launch/resume recovery hooks through an injectable `PT3SyncLifecycleHandling` boundary. The default app shell uses a no-op handler unless a concrete sync runtime is injected, so previews and offline app launches remain safe.

The iOS app now injects a concrete `PT3RuntimeEnvironment` at launch. That runtime wires SwiftData-backed sync stores, session state, consent state, the queue observer and the orchestrator into the app environment. Missing Supabase config still creates disabled sync mode rather than a crash.

## Sync Orchestration

`SyncOrchestrator` drains the durable queue through service protocols:

- config missing: mark work `blockedByConfig`
- auth missing/expired: mark work `blockedByAuth`
- consent missing: mark protected work `blockedByConsent`
- network/server failure: mark work `waitingForRetry`
- validation failure: mark work `failed`
- duplicate remote batch: mark work `succeeded`
- successful batch: persist mappings and mark work `succeeded`

Workout logging remains non-blocking because the orchestrator runs after local writes.

The app environment records workout starts, set completions and finished sessions locally first, then emits persistence events asynchronously through `WorkoutLoggingService`. If auth, config or consent gates block sync, local workout state remains intact and queue state records the reason.

## Limitations

- The current production batch path covers workout sessions, exercises and sets.
- Other entity types still use existing queue/repository paths.
- SwiftData model migration policy is minimal because this is the first durable sync-state schema.
- Account deletion/export flows for sync persistence are future work.
