# Testing Strategy

Unit tests are mandatory for business logic.

## Required Coverage

- Formulas
- Scoring
- Recommendation logic
- Sync conflict handling
- HealthKit parsing wrappers
- Exercise substitution
- Adaptive daily decisions
- Rest timer rules
- Plateau detection
- Muscle analytics

## No Test Requirement

- Pure documentation changes
- Static text
- Simple SwiftUI layout with no logic

## Commands

```sh
swift build
swift test --filter AdaptiveTrainingOSTests
swift test
```

For Supabase sync work, run the static/default suite:

```sh
swift test --filter SupabaseSyncKitTests
```

This suite includes queue/retry tests, production batch sync unit tests and SwiftData-backed sync persistence tests. Durable persistence coverage should prove queue items, remote mappings and batch runs survive repository recreation.

Auth sync runtime tests also live in `SupabaseSyncKitTests`. They cover disabled/missing config, session restore, email/password sign-in session persistence, token expiry, sign-out preserving local queue state, persisted consent defaults and secret-free sync status snapshots.

Account and sync consent UI state tests live in `PT3AppUITests`:

```sh
swift test --filter PT3AppUITests
```

These tests verify that missing config keeps the app local, workout sync consent does not enable HealthKit-derived or personalization cloud sync, and sensitive sync consent requires a separate explicit action.

For server analysis work, run:

```sh
swift test --filter ServerAnalysisKitTests
```

Live Supabase smoke tests are opt-in and must not run by default in CI:

```sh
set -a
source .env.local
set +a
swift test --filter SupabaseLiveSmokeTests
```

Live server analysis smoke tests are opt-in and require deployed Edge Functions:

```sh
set -a
source .env.local
set +a
PT3_ENABLE_LIVE_ANALYSIS_TESTS=true swift test --filter ServerAnalysisLiveSmokeTests
```

Live production workout batch smoke tests are opt-in and require the deployed `sync-workout-batch` Edge Function:

```sh
set -a
source .env.local
set +a
PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true swift test --filter ProductionWorkoutSyncLiveTests
```

If the full test suite is red for known existing failures, report the exact failing tests and run the focused tests for the area changed.

## CI Policy

Default CI runs `swift build`, `swift test`, committed-whitespace checks, static secret checks and Supabase migration/RLS static validation. Live Supabase, live server analysis and live production workout batch smoke tests run only through manual workflow dispatch with GitHub Secrets, never on normal push or pull request events.
