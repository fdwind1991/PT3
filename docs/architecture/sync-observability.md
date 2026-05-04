# Sync Observability

PT 3.0 exposes sync status through safe runtime snapshots, not through raw queue payloads.

## Status Snapshot

`SyncStatusProvider` returns `SyncStatusSnapshot`:

- pending count
- in-flight count
- failed count
- blocked-by-auth count
- blocked-by-consent count
- last successful sync timestamp
- last failed sync timestamp
- last error code
- sync enabled flag
- safe auth state
- background scheduling availability
- next retry timestamp

The snapshot intentionally excludes:

- access tokens
- publishable keys
- service-role keys
- raw payload JSON
- workout notes/details
- raw HealthKit samples
- profile/body metrics

## Intended Use

The snapshot powers the account/sync settings surface and can also support future diagnostics export. It must remain summary-only. User-facing debug UI may show counts and error codes but should not expose synced entity payloads.

## Error Logging

`SyncErrorLogStore` records structured error scope and code. Error messages should remain generic and secret-free. Backend logs should continue to record batch counts, status and duration only.

## Background Status

Background scheduling availability only means the platform/runtime boundary exists. iOS can still defer or skip tasks. The app must continue to run foreground sync recovery on launch and resume.
