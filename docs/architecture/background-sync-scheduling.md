# Background Sync Scheduling

Background sync is a convenience layer, not a real-time guarantee. PT 3.0 must always recover pending sync work on foreground launch and resume because iOS may delay, throttle or skip background tasks.

## Scheduler Boundary

`BackgroundSyncScheduling` defines the app-facing scheduler contract. Implementations include:

- `NoOpBackgroundSyncScheduler` for tests, macOS preview, watchOS and unsupported platforms.
- `IOSBackgroundSyncScheduler` behind `#if os(iOS)` and `canImport(BackgroundTasks)`.

The scheduler uses the same sync gates as foreground sync:

- sync config must be enabled
- user must be authenticated
- eligible pending work must exist
- consent must allow the entity type

Scheduling must not enable HealthKit-derived sync, personalization cloud sync or any other consent flag.

## Task Identifiers

Reserved identifiers:

- `com.pt3.sync.refresh`
- `com.pt3.sync.processing`

The iOS app Info.plist includes both permitted identifiers. The current committed config enables the app refresh background mode; processing remains reserved for future production capability review.

## Expected Behavior

The iOS scheduler may submit a lightweight app refresh task when pending sync work exists. The task has an expiration handler and should reschedule if work remains.

Large sync drains should remain bounded by configuration. Backend analysis jobs should not run in app background; Supabase Edge Functions and server-side queues own heavier recompute work.

## Unsupported Platforms

macOS preview and watchOS use the no-op scheduler. They can still enqueue durable sync work and rely on foreground orchestrator calls, but they do not claim background execution.

## Testing

Unit tests should verify:

- no scheduling when sync is disabled
- no scheduling when unauthenticated
- no scheduling when no pending work exists
- expiration marks work retryable where applicable
- no-op platforms return explicit skipped statuses

Live Supabase tests prove the remote batch path. They do not prove iOS background execution because that is controlled by the operating system scheduler.

Static tests verify that the iOS target references `Apps/PT3iOSApp/Info.plist` and that the permitted identifiers are present without local config or secrets in the Xcode project.
