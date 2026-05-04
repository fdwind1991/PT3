# PT 3.0

PT 3.0 is an Apple-native iOS/watchOS bodybuilding-first training app for advanced natural lifters. It combines workout logging, muscle analytics, exercise biomechanics, HealthKit recovery signals, Apple Watch set logging, cardio support and adaptive programming.

PPL x2 is the bootstrap template for early data collection. The long-term product goal is a daily adaptive training OS that chooses the highest-value bodybuilding stimulus against acceptable recovery cost.

## Core Principles

- Apple-native first: SwiftUI, SwiftData where appropriate, HealthKit, WatchConnectivity and system UX patterns.
- Bodybuilding-first: cardio supports hypertrophy, recovery, health and work capacity.
- Privacy-first and offline-first: HealthKit data is local by default and cloud sync is explicit opt-in.
- Explainable recommendations: no black-box coaching, no medical claims and no pseudo-precise biomechanics.
- Business logic belongs in services and domain modules, not SwiftUI views.

## Tech Stack

- Swift Package Manager
- Swift 6+ target code where supported
- SwiftUI and SwiftData for app-facing layers
- HealthKit integration
- WatchConnectivity and watchOS UI
- Swift Charts planned for dashboards
- External sync behind abstract protocols

## Repository Structure

- `Sources/PT3Core`: core domain models, workout logging, analytics, sync contracts and seed data.
- `Sources/HypertrophyScienceKit`: evidence-informed hypertrophy scoring and recommendations.
- `Sources/ExerciseBiomechanicsSeedKit`: exercise, biomechanics and stimulus seed database.
- `Sources/AdaptiveTrainingOS`: daily adaptive training, cardio, interference and response modeling.
- `Sources/PersonalizedLearningKit`: local-first personalization and guarded learning models.
- `Sources/SupabaseSyncKit`: optional async Supabase sync queue, Keychain-backed session state, safe sync status snapshots, durable SwiftData sync-state persistence, production workout batch sync, consent gates, DTO mappers, retry/backoff, background scheduling boundaries and conflict resolution.
- `Sources/ServerAnalysisKit`: Swift wrappers and rule-based validators for backend analysis, audit and Edge Function calls.
- `Sources/PT3HealthKitIntegration`: privacy-first HealthKit adapters.
- `Sources/PT3WatchApp`: compact watch logging and connectivity.
- `Sources/PT3AppUI`: SwiftUI app shell and screens.
- `Apps/PT3iOSApp`: minimal iOS app entry point that hosts the existing SwiftUI shell.
- `Apps/PT3WatchApp`: minimal watchOS app entry point that hosts the existing watch views.
- `PT3.xcodeproj`: shared iOS/watchOS simulator project wired to the SwiftPM modules.
- `Tests`: unit tests for logic modules.
- `docs`: product, architecture, science, development, agent and ADR documentation.
- `supabase`: SQL migrations, RLS policies and Edge Functions for the optional backend.

## Quick Start

```sh
swift build
swift test --filter AdaptiveTrainingOSTests
```

Full package validation:

```sh
swift test
```

Run the current SwiftUI app shell on macOS for local preview:

```sh
scripts/run-mac-preview.sh
```

Build the native simulator apps through Xcode:

```sh
xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build
```

Use `xcrun simctl list devices available` first and replace simulator names with devices installed on the machine.

## Build and Test Commands

- SwiftPM build: `swift build`
- Focused Adaptive Training OS tests: `swift test --filter AdaptiveTrainingOSTests`
- Focused Supabase sync tests: `swift test --filter SupabaseSyncKitTests`
- Opt-in live Supabase smoke tests: source ignored Supabase env first, ensure `SUPABASE_ENABLE_SYNC=true`, then run `swift test --filter SupabaseLiveSmokeTests`
- Opt-in live server analysis smoke tests: source ignored Supabase env first, ensure analysis functions are deployed, then run `PT3_ENABLE_LIVE_ANALYSIS_TESTS=true swift test --filter ServerAnalysisLiveSmokeTests`
- Opt-in live production workout batch tests: source ignored Supabase env first, ensure `PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true`, then run `swift test --filter ProductionWorkoutSyncLiveTests`
- Full package test run: `swift test`
- macOS app shell preview: `scripts/run-mac-preview.sh`
- iOS simulator build: `xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -destination 'platform=iOS Simulator,name=<available iPhone>' build`
- watchOS simulator build: `xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -destination 'platform=watchOS Simulator,name=<available watch>' build`

## CI

The default GitHub Actions workflow runs governance checks, committed-whitespace checks, static secret checks, Supabase migration/RLS static validation, `swift build` and `swift test`. Live Supabase, live server analysis and live production workout batch smoke tests do not run on push or pull request events. They are available only through manual `workflow_dispatch` with GitHub Secrets configured.

## Documentation Index

- Agent instructions: [AGENTS.md](AGENTS.md)
- Product docs: [docs/project](docs/project)
- Architecture docs: [docs/architecture](docs/architecture)
- Production workout batch sync: [docs/architecture/production-workout-batch-sync.md](docs/architecture/production-workout-batch-sync.md)
- Durable sync persistence: [docs/architecture/sync-persistence.md](docs/architecture/sync-persistence.md)
- Background sync scheduling: [docs/architecture/background-sync-scheduling.md](docs/architecture/background-sync-scheduling.md)
- Auth sync runtime: [docs/architecture/auth-sync-runtime.md](docs/architecture/auth-sync-runtime.md)
- Account sync consent: [docs/architecture/account-sync-consent.md](docs/architecture/account-sync-consent.md)
- Sync observability: [docs/architecture/sync-observability.md](docs/architecture/sync-observability.md)
- User profile: [docs/project/user-profile.md](docs/project/user-profile.md)
- Profile architecture: [docs/architecture/profile-architecture.md](docs/architecture/profile-architecture.md)
- Strength normalization: [docs/science/strength-normalization.md](docs/science/strength-normalization.md)
- Science docs: [docs/science](docs/science)
- Development workflow: [docs/development](docs/development)
- Agent workflow and logs: [docs/agents](docs/agents)
- Decision records: [docs/adr](docs/adr)

## Git Workflow

Use feature branches and small coherent commits. Do not commit or rewrite history unless explicitly instructed. Branch prefixes include `feature/`, `fix/`, `docs/`, `science/`, `refactor/` and `chore/`. Commit prefixes follow Conventional Commits plus `science:` and `security:`.

## Privacy and Security Notes

No secrets, API keys, direct database credentials or HealthKit exports belong in the repository. Health data is sensitive and should be local-only unless the user explicitly enables sync. Backend communication must go through a secure API and token storage should use Keychain.

Supabase sync is optional and disabled when config is missing. The app uses only Supabase URL plus publishable/anon key for authenticated client requests. Service-role keys must never be placed in the app, Xcode config, SwiftPM package or Git. See [docs/development/secrets-and-env.md](docs/development/secrets-and-env.md) and [docs/architecture/supabase-backend.md](docs/architecture/supabase-backend.md).

Live Supabase smoke tests require local ignored environment values for `PT3_TEST_SUPABASE_EMAIL` and `PT3_TEST_SUPABASE_PASSWORD`. A second test user can be added through `PT3_TEST_SUPABASE_EMAIL_2` and `PT3_TEST_SUPABASE_PASSWORD_2` for cross-user RLS validation.

As of 2026-05-04, the linked Supabase project has migrations 000001-000011 applied on both local and remote. `SupabaseLiveSmokeTests` passes against the remote database, covering Auth sign-in, unauthenticated RLS denial, own-row RLS, optional cross-user RLS when both users are configured, workout batch sync and duplicate-batch idempotency. `ProductionWorkoutSyncLiveTests` passes against the deployed `sync-workout-batch` Edge Function, proving transaction-backed batch processing, remote ID mappings, sync batch logs, mutation receipts, analytics invalidation and duplicate-batch idempotency. `ServerAnalysisLiveSmokeTests` passes against deployed analysis Edge Functions for data quality scanning, server recompute, recommendation audit and outcome labeling. Local sync state now has SwiftData-backed queue, remote mapping, batch run and error log stores so pending sync can survive app restarts while workout logging remains local-first. The iOS app runtime constructs the concrete Supabase sync stack when config is present, restores session state through a Keychain-backed store, registers safe BackgroundTasks identifiers and exposes secret-free sync status snapshots. Settings now includes an explicit account and workout sync consent flow: workout sync can be enabled only by the user, and HealthKit-derived plus personalization cloud sync remain separate and off by default. Profile setup is local-first and optional; HealthKit profile import is user-initiated, staged for review, and never enables profile/HealthKit cloud sync by itself.

## Project Status

This is an early engineering repository with SwiftPM modules for core logic, hypertrophy science, exercise seed data, HealthKit integration, watchOS scaffolding and adaptive training decisions. A minimal Xcode project now runs the existing iOS and watchOS shells in simulator using placeholder bundle identifiers.
