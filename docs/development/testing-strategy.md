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

Live Supabase smoke tests are opt-in and must not run by default in CI:

```sh
set -a
source .env.local
set +a
swift test --filter SupabaseLiveSmokeTests
```

If the full test suite is red for known existing failures, report the exact failing tests and run the focused tests for the area changed.

## CI Policy

Default CI runs `swift build`, `swift test`, committed-whitespace checks, static secret checks and Supabase migration/RLS static validation. Live Supabase smoke tests run only through manual workflow dispatch with GitHub Secrets, never on normal push or pull request events.
