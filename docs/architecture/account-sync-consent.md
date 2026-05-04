# Account Sync Consent

PT 3.0 keeps account sync explicit and privacy-first. The app remains fully usable without a Supabase account.

## User Flow

The Settings screen exposes `Account en workout sync`:

- account status
- email/password sign-in for existing Supabase Auth users
- sign-out
- workout sync consent
- separate HealthKit-derived cloud sync consent
- separate personalization cloud sync consent
- safe sync status counts

No auth prompt appears on launch. No HealthKit permission prompt appears in this flow.

## Runtime Boundary

`PT3AccountSyncManager` coordinates the user-facing flow:

- loads restored session state from `SupabaseSessionStore`
- loads persisted consent from `SyncConsentStateStore`
- signs in through `SupabaseAuthService`
- signs out without deleting local workout data
- updates consent flags
- notifies `PT3SyncLifecycleHandling` so blocked queue items can be reclassified

SwiftUI views talk to `AccountSyncViewModel`, not directly to Supabase clients or queue repositories.

## Auth

Email/password sign-in uses Supabase Auth's client REST endpoint with the configured publishable key. The app stores the resulting session through the existing session store. Keychain storage is used where available.

The flow currently supports sign-in and sign-out only. Account creation, password reset, email confirmation UX and account deletion/export are future work.

## Consent Defaults

`SyncConsentState` remains privacy-first:

- workout sync: off
- profile sync: off
- HealthKit-derived sync: off
- personalization cloud sync: off
- analytics snapshot sync: off
- recommendation sync: off

Turning on workout sync does not turn on HealthKit-derived sync or personalization cloud sync. Those flags require separate explicit toggles.

## Safe Status

The account screen uses `SyncStatusProvider` snapshots. It shows counts and safe error codes only:

- pending
- in-flight
- failed
- blocked by account
- blocked by consent
- last error code

It does not expose tokens, keys, raw queue payload JSON, workout notes, HealthKit samples or personalization state.

## Limitations

- Signup and password reset are not built yet.
- Supabase test credentials remain local-only and ignored.
- Background sync is still best effort; launch/resume recovery remains the dependable path.
- HealthKit-derived and personalization consent toggles only control sync permission. They do not create HealthKit import, profile setup or personalization cloud workflows.
