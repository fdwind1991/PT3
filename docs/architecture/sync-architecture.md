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

