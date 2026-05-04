# Auth Sync Runtime

PT 3.0 wires Supabase sync through an app runtime boundary instead of calling backend services from SwiftUI views.

## Runtime Builder

`PT3RuntimeEnvironment` constructs the concrete sync stack:

- `SupabaseConfigProvider`
- `SupabaseSessionStore`
- `SyncConsentStateStore`
- SwiftData-backed sync queue, remote mapping, batch run and error log stores
- `SupabaseRemoteSyncRepository`
- `SupabaseSyncService`
- `WorkoutBatchSyncService`
- `SyncOrchestrator`
- `SyncRecoveryService`
- platform-appropriate `BackgroundSyncScheduling`
- `SyncStatusProvider`
- `SyncQueueWorkoutObserver`

The iOS app entry uses this runtime builder. macOS previews and missing-config launches remain safe because missing Supabase config produces disabled sync mode and no remote calls.

## Session State

`SupabaseSessionStore` owns runtime Auth state:

- `syncDisabled`
- `restoring`
- `unauthenticated`
- `authenticated`
- `tokenExpired`
- `error`

When Security framework is available, stored Supabase sessions use Keychain via `KeychainSupabaseSessionStorage`. Tests and previews can use `InMemorySupabaseSessionStorage`.

No auth UI exists in this step. The app can launch without a session; pending queue items remain local and are marked or kept behind auth gates. Sign-out clears the session but does not delete local workout data.

## Lifecycle

`PT3RuntimeSyncLifecycleHandler` connects app lifecycle events to sync services:

- launch: restore session, recover queue, classify blocked work, drain only if eligible
- resume: restore session, process due retries, recover queue, drain only if eligible
- background: schedule best-effort background work if pending sync exists
- auth/consent change hooks: re-evaluate blocked items and drain if allowed

Workout logging remains local-first. `PT3AppEnvironment` writes workout state locally, then asynchronously emits persistence events through `WorkoutLoggingService` observers.

## Privacy Gates

Runtime defaults remain privacy-first:

- workout sync disabled until explicit account/sync consent
- profile sync disabled
- HealthKit-derived sync disabled
- personalization cloud sync disabled
- analytics/recommendation sync disabled

Enabling workout sync later must not enable HealthKit-derived or personalization cloud sync.

## Account Consent Flow

The runtime now exposes `PT3AccountSyncManager` for the Settings account flow. It supports:

- restoring account state
- email/password sign-in for existing Supabase Auth users
- sign-out without deleting local workout data
- persisted workout sync consent
- separate HealthKit-derived and personalization cloud consent flags
- sync lifecycle reclassification after auth or consent changes

SwiftUI uses `AccountSyncViewModel` and does not call Supabase clients directly.

## Limits

- Account creation, password reset and account deletion/export are not built yet.
- Session refresh with Supabase refresh tokens is not implemented in this wiring step.
- BackgroundTasks are best effort; foreground launch/resume recovery remains the reliable path.
