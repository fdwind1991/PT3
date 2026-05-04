# Work Log

## 2026-05-04

### Summary

- Tightened the local-first user profile setup and strength normalization layer.
- Moved HealthKit profile import permission/import contracts into `PT3Core` so UI can depend on a protocol and unsupported platforms can use a safe unavailable importer.
- Wired the app environment and Settings profile route to reuse `ProfileSetupFlowView` with the concrete HealthKit importer where available.
- Expanded strength baseline setup to cover upper/lower bodybuilding movement patterns beyond powerlifting-only lifts.
- Added tests for explicit HealthKit profile import review, denied import fallback, existing profile edit prefill and movement baseline coverage.

### Files changed

- `Package.swift`
- `Sources/PT3Core/Profile/**`
- `Sources/PT3HealthKitIntegration/Profile/**`
- `Sources/PT3AppUI/AppShell/**`
- `Sources/PT3AppUI/ProfileSetup/**`
- `Sources/PT3AppUI/Settings/PT3SettingsView.swift`
- `Tests/PT3AppUITests/ProfileSetupViewModelTests.swift`
- Profile, HealthKit, privacy, science, design and log docs.

### Tests run

- `swift build`
- `swift test --filter PT3AppUITests`

### Decisions made

- HealthKit profile import remains an explicit button action and review step.
- Profile editing reuses the same setup flow rather than creating a separate settings-only path.
- Strength baseline setup asks for movement patterns and allows missing data.

### Risks / follow-up

- Full SwiftPM, live backend and Xcode validation still need to run before commit.
- Durable profile persistence beyond the in-memory app environment remains a follow-up.

## 2026-05-04

### Summary

- Added a privacy-first Settings flow for Supabase account state and sync consent.
- Wired email/password sign-in through `SupabaseAuthService` using Supabase Auth's client REST endpoint.
- Added persisted `SyncConsentStateStore` storage so workout sync consent survives app restart.
- Added `PT3AccountSyncManager` and `AccountSyncViewModel` so SwiftUI does not call Supabase clients directly.
- Kept workout sync separate from HealthKit-derived and personalization cloud sync.

### Files changed

- `Sources/SupabaseSyncKit/Services/SupabaseAuthService.swift`
- `Sources/SupabaseSyncKit/Services/SyncConsentStateStore.swift`
- `Sources/PT3AppUI/AppShell/PT3AccountSyncRuntime.swift`
- `Sources/PT3AppUI/AppShell/PT3RuntimeEnvironment.swift`
- `Sources/PT3AppUI/AppShell/PT3SyncLifecycle.swift`
- `Sources/PT3AppUI/ViewModels/AccountSyncViewModel.swift`
- `Sources/PT3AppUI/Settings/AccountSyncSettingsView.swift`
- `Sources/PT3AppUI/Settings/PT3SettingsView.swift`
- Account sync, security, sync and testing docs.

### Tests run

- `swift build`
- `swift test --filter SupabaseSyncKitTests`
- `swift test --filter PT3AppUITests`

### Decisions made

- Workout sync is an explicit user toggle and does not imply HealthKit-derived or personalization cloud sync.
- The account view exposes only safe status counts and error codes.
- Signup, password reset and account deletion/export remain out of scope.

### Risks / follow-up

- Add account creation, password reset and deletion/export flows later.
- Run full SwiftPM, live Supabase and Xcode validation before commit.

## 2026-05-04

### Summary

- Wired `PT3RuntimeEnvironment` into the iOS app entry so the app can construct concrete Supabase config, session, queue, orchestrator, status and lifecycle services.
- Added Keychain-backed Supabase session storage with in-memory test storage and safe auth states.
- Added `SyncStatusProvider` for secret-free sync observability.
- Connected app launch/resume/background lifecycle to sync recovery, retry draining and background scheduling.
- Added iOS BGTask permitted identifiers in `Apps/PT3iOSApp/Info.plist`.
- Kept previews, missing-config launches and watchOS on safe no-op/disabled behavior.

### Files changed

- `Apps/PT3iOSApp/PT3iOSApp.swift`
- `Apps/PT3iOSApp/Info.plist`
- `PT3.xcodeproj/project.pbxproj`
- `Package.swift`
- `Sources/PT3AppUI/AppShell/**`
- `Sources/SupabaseSyncKit/Services/**`
- `Tests/PT3AppUITests/**`
- `Tests/SupabaseSyncKitTests/**`
- Runtime, sync, security, testing and environment docs.

### Tests run

- `swift build`
- `swift test --filter SupabaseSyncKitTests`
- `swift test --filter PT3AppUITests`

### Decisions made

- Auth session persistence uses Keychain where available and never appears in sync status snapshots.
- Runtime construction performs no network call and falls back to disabled sync when config is missing.
- BGProcessing remains reserved; app refresh mode is the only committed background mode.

### Risks / follow-up

- No auth/account UI exists yet, so login and consent enablement remain a future flow.
- BackgroundTasks are still best effort and require foreground launch/resume recovery.
- Full validation and live tests still need to run before commit.

## 2026-05-04

### Summary

- Added SwiftData-backed durable sync persistence for queue items, remote entity mappings, sync batch runs and sync error logs.
- Added launch/resume recovery to reset stale in-flight queue items, coalesce duplicates and gate foreground/background sync by config, auth and consent.
- Added an app-shell lifecycle hook so launch/resume can call an injected sync recovery handler without direct Supabase calls in SwiftUI views.
- Added a sync orchestrator for production workout batch draining, remote mapping persistence, durable retry/backoff status and non-blocking failure classification.
- Added platform-guarded background sync scheduling with a no-op scheduler for unsupported platforms.

### Files changed

- `Sources/SupabaseSyncKit/Domain/**`
- `Sources/SupabaseSyncKit/Persistence/**`
- `Sources/SupabaseSyncKit/Repositories/**`
- `Sources/SupabaseSyncKit/Services/**`
- `Sources/PT3AppUI/AppShell/**`
- `Tests/SupabaseSyncKitTests/**`
- `Tests/PT3AppUITests/**`
- Sync, security, environment, testing and architecture documentation.

### Tests run

- `swift build`
- `swift test`
- `swift test --filter SupabaseSyncKitTests`
- `swift test --filter PT3CoreTests`
- `swift test --filter PT3AppUITests`
- `set -a; source .env.local; set +a; swift test --filter SupabaseLiveSmokeTests`
- `set -a; source .env.local; set +a; PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true swift test --filter ProductionWorkoutSyncLiveTests`
- `xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/pt3-codex-derived build`
- `xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -configuration Debug -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' -derivedDataPath /tmp/pt3-codex-derived build`
- `supabase migration list`
- `supabase db push --dry-run`

### Decisions made

- Persist sync coordination state in SwiftData, not tokens or raw HealthKit samples.
- Keep background sync best-effort and secondary to foreground launch/resume recovery.
- Use `waitingForRetry` for retryable remote failures so retry windows survive app restart.
- Avoid Xcode entitlement/capability edits until real bundle identifiers and signing are ready.

### Risks / follow-up

- Production iOS BackgroundTasks still need Info.plist/capability wiring in a later signing-focused step.
- Production batch sync still covers workout sessions, exercises and sets; other entities keep existing routes.
- No remote Git push was performed.

## 2026-05-04

### Summary

- Added production workout batch sync with transactional Supabase RPC processing.
- Replaced the `sync-workout-batch` scaffold with a real authenticated Edge Function that calls `pt3_sync_workout_batch`.
- Added batch run logs, batch entity rows, remote entity mappings, sync error logs and analytics invalidation after successful workout sync.
- Added live production workout batch smoke tests for remote mappings, mutation receipts, analytics invalidation and duplicate-batch idempotency.

### Files changed

- `Sources/SupabaseSyncKit/**`
- `Tests/SupabaseSyncKitTests/**`
- `supabase/migrations/000010_production_workout_batch_sync.sql`
- `supabase/migrations/000011_workout_batch_receipt_idempotency_keys.sql`
- `supabase/functions/sync-workout-batch/**`
- Supabase sync, security, testing, CI and architecture documentation.

### Tests run

- `swift build`
- `swift test`
- `swift test --filter SupabaseSyncKitTests`
- `set -a; source .env.local; set +a; swift test --filter SupabaseLiveSmokeTests`
- `set -a; source .env.local; set +a; PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true swift test --filter ProductionWorkoutSyncLiveTests`
- `supabase db push --dry-run`
- `supabase db push`
- `supabase functions deploy sync-workout-batch --use-api`

### Decisions made

- Prefer the Edge Function/RPC path for production workout batches.
- Keep direct RLS upsert available only as a development/debug fallback.
- Keep batch sync separate from HealthKit-derived and personalization cloud sync consent.
- Use a follow-up migration to align production mutation receipt keys with the existing queue idempotency convention after 000010 had already been pushed remotely.

### Risks / follow-up

- Durable SwiftData-backed remote mapping persistence remains a follow-up.
- The production batch endpoint currently covers workout sessions, exercises and sets; other entity types continue through existing queue paths.
- No remote Git push was performed.

## 2026-05-04

### Summary

- Added a Settings > Data workflow for Strong CSV imports.
- Added explicit automatic exercise mapping rows to `StrongImportPreview`.
- Added an apply path that appends only new imported sessions to local app state and skips duplicate session IDs.
- Kept biomechanically ambiguous Strong exercise names review-required instead of forcing a risky automatic match.

### Files changed

- `Package.swift`
- `Sources/StrongImportKit/**`
- `Sources/PT3AppUI/AppShell/PT3AppEnvironment.swift`
- `Sources/PT3AppUI/Settings/**`
- `Sources/PT3AppUI/ViewModels/StrongImportSettingsViewModel.swift`
- `Tests/StrongImportKitTests/**`
- `Tests/PT3AppUITests/StrongImportSettingsViewModelTests.swift`
- Architecture, data-model, screen-map, change-log and agent-session documentation.

### Tests run

- `swift test --filter StrongImportKitTests`
- `swift test --filter StrongImportSettingsViewModelTests`
- `swift test`
- `xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -configuration Debug -destination 'platform=iOS Simulator,id=77E19D35-A890-4208-862E-0026274AB464' -derivedDataPath /tmp/pt3-codex-derived build`
- `xcrun simctl install 77E19D35-A890-4208-862E-0026274AB464 /tmp/pt3-codex-derived/Build/Products/Debug-iphonesimulator/PT3iOSApp.app`
- `xcrun simctl launch 77E19D35-A890-4208-862E-0026274AB464 com.pt3.preview`
- `xcrun simctl io 77E19D35-A890-4208-862E-0026274AB464 screenshot /tmp/pt3-ios-final-launch.png`

### Decisions made

- Show automatic mappings and review-required exercises before applying an import.
- Prefer review-required custom exercise IDs over confident-looking but biomechanically wrong mappings.
- Keep the apply action explicit and duplicate-safe; no existing sessions are overwritten.
- Keep durable SwiftData persistence as follow-up because the current app shell still uses in-memory `PT3AppEnvironment.sessions`.

### Risks / follow-up

- The visual simulator smoke confirmed launch and the Strong import screen during development, but the file picker and actual CSV selection were not automated end-to-end.
- Live Supabase/server-analysis smoke tests are opt-in and remained skipped during the default `swift test` run.
- A dedicated cardio import path is still needed for time/distance-only Strong rows.

## 2026-05-04

### Summary

- Added server analysis backend migrations 000005-000009 for versioned analysis runs, data quality, recommendation audit, outcomes, feature snapshots and invalidation queue.
- Added `ServerAnalysisKit` with rule-based data quality, recommendation audit, outcome labeling, feature snapshot consent checks and Edge Function client wrappers.
- Added and deployed analysis Edge Functions for health, data quality scanning, analytics recompute, recommendation audit and outcome labeling.
- Live analysis smoke passed against the linked Supabase project.

### Files changed

- `Package.swift`
- `Sources/ServerAnalysisKit/**`
- `Tests/ServerAnalysisKitTests/**`
- `supabase/migrations/000005_analysis_engine.sql`
- `supabase/migrations/000006_data_quality.sql`
- `supabase/migrations/000007_recommendation_audit.sql`
- `supabase/migrations/000008_feature_snapshots_and_outcomes.sql`
- `supabase/migrations/000009_analysis_invalidation_queue.sql`
- `supabase/functions/analysis-health/**`
- `supabase/functions/data-quality-scan/**`
- `supabase/functions/recompute-user-analytics/**`
- `supabase/functions/audit-recommendations/**`
- `supabase/functions/label-recommendation-outcomes/**`
- Server analysis architecture and development docs.

### Tests run

- `swift build`
- `swift test --filter ServerAnalysisKitTests`
- `set -a; source .env.local; set +a; PT3_ENABLE_LIVE_ANALYSIS_TESTS=true swift test --filter ServerAnalysisLiveSmokeTests`
- `supabase db push --dry-run`
- `supabase db push`
- `supabase migration list`
- Edge Function deploys with `supabase functions deploy <name> --use-api`

### Decisions made

- Use user JWT plus RLS for user-initiated analysis functions.
- Keep triggers lightweight: enqueue invalidations only, no heavy recompute in triggers.
- Store engine/science/seed versions on analysis runs and snapshots.
- Keep backend recompute MVP confidence modest until server-side science parity is expanded.

### Risks / follow-up

- No remote Git push was performed.
- Scheduled/admin analysis jobs remain future work.
- Existing unrelated `StrongImportKit` work is present in the working tree and should be handled separately.

## 2026-05-04

### Summary

- Added `StrongImportKit` as a SwiftPM module for Strong CSV workout migration previews.
- Parsed Strong exports into imported `WorkoutSession` values with stable IDs, deterministic exercise-name matching and review warnings.
- Kept the import side-effect free: no SwiftData writes, sync enqueueing, deletion or overwrite behavior.

### Files changed

- `Package.swift`
- `Sources/StrongImportKit/**`
- `Tests/StrongImportKitTests/**`
- Architecture, data-model, change-log and agent-session documentation.

### Tests run

- `swift test --filter StrongImportKitTests`
- `swift build`
- `swift test`
- `git diff --check`

### Decisions made

- Preserve unmatched Strong exercise names as review-required custom exercise IDs instead of forcing uncertain seed matches.
- Do not infer RIR, tempo or rest from Strong CSV because the export does not contain those fields.
- Skip time/distance-only rows for now because `WorkoutSet` requires reps; cardio migration should get a dedicated importer path.

### Risks / follow-up

- UI/import-apply persistence flow is not implemented yet.

## 2026-05-04

### Summary

- Checked git status, recent commits and remote configuration after the green checkpoint commit.
- Found no configured Git remote, so no push was performed.
- Hardened GitHub Actions CI to run governance/static checks, `swift build` and `swift test` by default.
- Kept live Supabase smoke tests manual-only through `workflow_dispatch` and GitHub Secrets.
- Updated docs for CI, remote setup and GitHub Secrets.

### Files changed

- `.github/workflows/ci.yml`
- `README.md`
- `CHANGELOG.md`
- `docs/development/getting-started.md`
- `docs/development/git-workflow.md`
- `docs/development/secrets-and-env.md`
- `docs/development/testing-strategy.md`
- `docs/architecture/supabase-backend.md`
- Work-log and agent-session documentation.

### Tests run

- `swift build`
- `swift test`
- `set -a; source .env.local; set +a; swift test --filter SupabaseLiveSmokeTests`
- `git diff --check`
- Git ignore/tracked-file checks for local Supabase config and env files.

### Decisions made

- Do not create or guess a remote without an explicit private repository URL.
- Do not run live Supabase smoke tests automatically on push or pull request events.
- Do not add service-role keys to CI.

### Risks / follow-up

- Remote push is blocked until an `origin` remote is added.
- GitHub Secrets must be configured before the manual live Supabase workflow can run in CI.

## 2026-05-04

### Summary

- Removed the final Swift concurrency warning in `PPLABTemplateGenerator` by replacing a non-Sendable default function reference with an explicit `@Sendable` closure.
- Revalidated the full Swift package and focused PT3Core/Supabase suites.
- Revalidated remote `SupabaseLiveSmokeTests`; Auth, RLS and workout sync/idempotency pass against the linked database.
- Confirmed `.env.local` remains ignored and no tracked secrets were detected.

### Files changed

- `Sources/PT3Core/ProgramBuilder/PPLABTemplateGenerator.swift`
- `CHANGELOG.md`
- Supabase status, work-log and agent-session documentation.

### Tests run

- `swift build`
- `swift test`
- `swift test --filter PT3CoreTests`
- `swift test --filter SupabaseSyncKitTests`
- `set -a; source .env.local; set +a; swift test --filter SupabaseLiveSmokeTests`
- `git diff --check`

### Decisions made

- Preserve the exact PPL A/B exercise ID lookup and template contents.
- Keep live Supabase tests opt-in through ignored local env values.

### Risks / follow-up

- No new functional risk from the warning fix.
- No commit had been made at the time of this log entry.

## 2026-05-04

### Summary

- Rewrote ignored `.env.local` into shell-safe assignments without printing values; sourcing now succeeds.
- Updated `supabase/config.toml` to Postgres major version 17 to match the linked remote project.
- Verified `supabase migration list` shows local and remote migrations matched for 000001-000004.
- Ran live Supabase smoke tests: unauthenticated RLS denial passed, authenticated Auth/RLS/workout sync is blocked by invalid test credentials.
- Reconfirmed queue write-path and privacy consent tests.

### Files changed

- `supabase/config.toml`
- Supabase setup, backend, sync, security, environment, work-log, risk-log and agent-session documentation.

### Tests run

- `swift build`
- `swift test`
- `swift test --filter PT3CoreTests`
- `set -a; source .env.local; set +a; swift test --filter SupabaseSyncKitTests`
- `set -a; source .env.local; set +a; swift test --filter SupabaseLiveSmokeTests`
- `supabase --version`
- `supabase migration list`
- `git diff --check`

### Decisions made

- Treat `invalid_credentials` as an Auth/test-user setup blocker, not a sync success or code failure.
- Do not create remote Auth users without explicit approval.
- Keep HealthKit-derived and personalization cloud sync defaults disabled.

### Risks / follow-up

- Authenticated own-row RLS, cross-user RLS, workout batch sync and duplicate-batch idempotency remain unproven until valid confirmed Supabase Auth test users are available.
- No commit was made.

## 2026-05-04

### Summary

- Hardened `SUPABASE_ENABLE_SYNC` parsing for trimmed/quoted `true` and `false`, with invalid values disabling sync safely.
- Corrected ignored local `.env.local` sync flag to a parseable enabled value without printing config values.
- Attempted live unauthenticated RLS smoke against the configured remote Supabase endpoint; the request reached the endpoint but returned `404`, so RLS is not live-proven yet.
- Added observer-aware `WorkoutLoggingService` write-path helpers and auth gating in `SyncQueueWorkoutObserver`.

### Files changed

- `Sources/PT3Core/Config/SupabaseConfigProvider.swift`
- `Sources/PT3Core/WorkoutLogging/WorkoutLoggingService.swift`
- `Sources/SupabaseSyncKit/Services/SyncQueueWorkoutObserver.swift`
- `Tests/PT3CoreTests/WorkoutPersistenceEventTests.swift`
- `Tests/SupabaseSyncKitTests/SupabaseSyncKitTests.swift`
- Supabase setup, sync, security, environment, risk and agent docs.

### Tests run

- `swift build`
- `swift test`
- `swift test --filter SupabaseSyncKitTests`
- `swift test --filter PT3CoreTests`
- `PT3_ENABLE_LIVE_SUPABASE_TESTS=true swift test --filter SupabaseLiveSmokeTests/testLiveUnauthenticatedRLSWhenEnabled`
- `supabase projects list`
- `supabase migration list`
- `git diff --check`

### Decisions made

- Treat remote `404` as migration/schema failure, not RLS success.
- Do not run `supabase link` or `db push` without `SUPABASE_PROJECT_REF` and Supabase CLI auth.
- Keep live Auth/workout sync blocked until test-user credentials are present.

### Risks / follow-up

- Remote PT3 schema still needs migration push.
- Supabase CLI lacks access token/login and project ref in this environment.
- Authenticated RLS, cross-user RLS and workout batch sync are still not live-proven.
- No commit was made.

## 2026-05-04

### Summary

- Installed Supabase CLI via Homebrew and added opt-in live smoke services/tests for Auth, RLS and workout batch sync.
- Added `WorkoutPersistenceEvent` / `WorkoutPersistenceObserver` and `SyncQueueWorkoutObserver` to connect local workout writes to queue creation without blocking.
- Added local static migration/RLS tests and optional `supabase/tests/rls_smoke_test.sql`.
- Attempted local Supabase migration validation; local database was not running and `supabase start` did not finish in this environment.

### Files changed

- `Sources/PT3Core/WorkoutLogging/WorkoutPersistenceEvents.swift`
- `Sources/SupabaseSyncKit/**`
- `Tests/PT3CoreTests/WorkoutPersistenceEventTests.swift`
- `Tests/SupabaseSyncKitTests/**`
- `supabase/tests/rls_smoke_test.sql`
- Supabase, sync, security, environment and log documentation.

### Tests run

- `swift build`
- `swift test`
- `swift test --filter SupabaseSyncKitTests`
- `swift test --filter PT3CoreTests`
- `PT3_ENABLE_LIVE_SUPABASE_TESTS=true swift test --filter SupabaseLiveSmokeTests` with `.env.local` sourced; skipped/blocked because sync was not enabled and auth test credentials were absent.
- `git diff --check`

### Decisions made

- Keep live Supabase tests opt-in through ignored env vars.
- Use normal Supabase Auth users for live RLS checks; no service-role key path.
- Keep Xcode local config documented, not hard-wired to a missing ignored xcconfig.

### Risks / follow-up

- Remote Supabase project is not linked through CLI.
- Live Auth/RLS/workout sync was not completed because local `SUPABASE_ENABLE_SYNC` parsed false and auth test credentials were absent.
- Local Supabase/Docker stack did not complete startup during this run.
- No commit was made.

## 2026-05-04

### Summary

- Added optional Supabase backend scaffolding and offline-first async sync layer.
- Added local sync queue models, consent gates, retry/backoff, workout batch sync, DTO mappers and conflict resolution.
- Added Supabase migrations for tables, RLS, indexes, updated-at triggers and mutation receipts.
- Added Edge Function scaffolds for health checks and future workout batch sync.

### Files changed

- `Sources/SupabaseSyncKit/**`
- `Sources/PT3Core/Config/**`
- `Tests/SupabaseSyncKitTests/**`
- `supabase/**`
- `.env.example`
- `supabase/.env.example`
- `Config/**`
- `.gitignore`
- Supabase, sync, security, environment and log documentation.

### Tests run

- `swift build`
- `swift test --filter SupabaseSyncKitTests`

### Decisions made

- Keep workout logging local-first and never dependent on Supabase availability.
- Use direct authenticated Supabase REST upserts with RLS for MVP.
- Scaffold `sync-workout-batch` Edge Function without claiming transactional batch behavior yet.
- Keep all sync consent flags false by default.
- Block HealthKit-derived and personalization sync without explicit separate consent.

### Risks / follow-up

- Full `swift test` still needs final validation after documentation updates.
- Edge Function batch transaction logic is intentionally not implemented yet.
- Supabase CLI/database linting depends on local tool availability and linked project state.
- No commit was made.

## 2026-05-04

### Summary

- Added User Profile Setup and Strength Normalization layer.
- Added optional HealthKit profile import adapters with review/confirm semantics.
- Added bodyweight-relative strength normalization, upper/lower balance and weak profile-priors.
- Added profile context adapters for PersonalizedLearningKit and AdaptiveTrainingOS.
- Added Profile Setup SwiftUI flow and profile settings surface.

### Files changed

- `Sources/PT3Core/Profile/**`
- `Sources/PT3Core/Domain/CoreModels.swift`
- `Sources/PT3HealthKitIntegration/Profile/**`
- `Sources/PT3AppUI/ProfileSetup/**`
- `Sources/PT3AppUI/Settings/PT3SettingsView.swift`
- `Sources/PersonalizedLearningKit/**`
- `Sources/AdaptiveTrainingOS/**`
- `Tests/PT3CoreTests/**`
- `Tests/PT3AppUITests/ProfileSetupViewModelTests.swift`
- `Tests/PersonalizedLearningKitTests/ProfileContextIntegrationTests.swift`
- `Tests/AdaptiveTrainingOSTests/ProfileContextIntegrationTests.swift`
- `Package.swift`
- Profile, architecture, science, design and log documentation.

### Tests run

- `swift build`
- `swift test`

### Decisions made

- Separated `genderIdentity`, `biologicalSexForTraining` and `trainingNormSex`.
- Kept training-norm sex optional and limited to strength-normalization scoring.
- Used heuristic bodyweight-relative strength standards with low/moderate confidence.
- Kept HealthKit profile import staged until user confirmation; bodyweight auto-sync defaults off.
- Passed profile context to learning/adaptive engines as optional low-authority context.

### Risks / follow-up

- Heuristic strength standards are not validated external percentile tables.
- Profile setup is not yet backed by SwiftData persistence.
- HealthKit profile import requires real entitlements/signing before device validation.
- No commit was made.

## 2026-05-04

### Summary

- Added a real Xcode project for simulator builds while keeping SwiftPM as the source of truth.
- Added thin iOS and watchOS app entry points that host existing PT3 UI/watch modules.
- Built, installed and launched PT 3.0 in iPhone Simulator and Apple Watch Simulator.

### Files changed

- `PT3.xcodeproj/**`
- `Apps/PT3iOSApp/PT3iOSApp.swift`
- `Apps/PT3WatchApp/PT3WatchAppEntry.swift`
- `README.md`
- `CHANGELOG.md`
- `docs/development/getting-started.md`
- `docs/development/environment-setup.md`
- `docs/architecture/overview.md`
- `docs/architecture/watchos-architecture.md`
- `docs/architecture/healthkit-architecture.md`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`

### Tests run

- `swift build`
- `swift test`
- `xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -destination 'platform=iOS Simulator,name=iPhone 17' build`
- `xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build`
- `xcrun simctl install` and `xcrun simctl launch` for iOS and watchOS simulator apps.
- `scripts/run-mac-preview.sh`

### Decisions made

- Kept iOS and watchOS entry points as app-shell wiring only.
- Named the native watch target `PT3WatchAppHost` while keeping the shared scheme `PT3WatchApp`, so Xcode can import the SwiftPM module named `PT3WatchApp` without build-product collisions.
- Added a placeholder watch companion bundle identifier for `com.pt3.preview`.
- Left HealthKit capabilities and production signing for a later step with real bundle identifiers/team configuration.

### Risks / follow-up

- The current project uses placeholder bundle identifiers and local simulator signing only.
- HealthKit capabilities, WatchConnectivity pairing/embedding and production signing are not yet configured.
- The watch target builds/runs as a simulator companion shell but is not embedded inside the iOS app bundle yet.
- No commit was made.

## 2026-05-03

### Summary

- Built the PT 3.0 SwiftUI UI/UX layer around a Today-first premium app shell.
- Added design tokens, reusable components, Today/Train/Insights screens, onboarding, exercise library, recommendation/cardio details and compact watch UI views.
- Added UI state/ViewModel tests and SwiftUI preview fixtures.

### Files changed

- `Sources/PT3AppUI/**`
- `Sources/PT3WatchApp/WatchApp/**`
- `Tests/PT3AppUITests/PT3AppUITests.swift`
- `Package.swift`
- `docs/design/**`
- `docs/architecture/overview.md`
- `docs/architecture/module-map.md`
- `docs/development/getting-started.md`
- `docs/project/product-principles.md`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`

### Tests run

- `swift build`
- `swift test`

### Decisions made

- Kept the real iOS target/scheme pending because the repository is still SwiftPM-first and no Xcode app project exists.
- Used the macOS preview runner for visual smoke testing.
- Kept UI logic as mapping/presentation only; no science, ML or training rules were changed.

### Risks / follow-up

- True iOS/watchOS simulator installation still requires a real Xcode app target and scheme.
- Visual QA is currently via macOS preview runner, not a physical device or iOS simulator.
- No commit was made.

## 2026-05-03

### Summary

- Added a minimal macOS preview runner so the existing SwiftUI shell can be launched locally before the iOS/watchOS Xcode project exists.
- Booted an iPhone 17 simulator, but did not install there because no iOS app bundle/scheme exists yet.

### Files changed

- `Package.swift`
- `Sources/PT3MacPreviewApp/PT3MacPreviewApp.swift`
- `scripts/run-mac-preview.sh`
- `README.md`
- `docs/development/getting-started.md`
- `docs/architecture/overview.md`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`

### Tests run

- `swift build`
- `swift test`
- `xcodebuild -list -json`
- `xcrun simctl list devices available`
- `xcrun simctl boot 77E19D35-A890-4208-862E-0026274AB464`
- `scripts/run-mac-preview.sh`

### Decisions made

- Added only a thin app-shell preview target that hosts `PT3AppContainerView`.
- Kept iOS/watchOS simulator launch blocked until a real Xcode app target/scheme exists.

### Risks / follow-up

- Create a proper iOS/watchOS Xcode project and schemes for true simulator install/run.
- No commit was made.

## 2026-05-03

### Summary

- Stabilized the full SwiftPM repository after PersonalizedLearningKit integration.
- `swift build` and the full `swift test` suite now pass without temporary cache or `TMPDIR` workarounds.

### Files changed

- `Sources/PT3Core/SyncEngine/SyncEngine.swift`
- `Sources/PT3Core/WorkoutLogging/RestTimerService.swift`
- `Sources/HypertrophyScienceKit/MockData/HypertrophyScienceMockData.swift`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`
- `docs/logs/risk-log.md`

### Tests run

- `swift build`
- `swift test`
- `swift test --filter PT3CoreTests`
- `swift test --filter HypertrophyScienceKitTests`
- `swift test --filter ExerciseBiomechanicsSeedKitTests`
- `swift test --filter AdaptiveTrainingOSTests`
- `swift test --filter PersonalizedLearningKitTests`
- `swift test --filter NeuromuscularFatigueServiceTests`
- Targeted failing-test reruns for rest timer, hypertrophy science fixture cases and sync conflict resolution.

### Decisions made

- Fixed mock fixture intensity/volume so named recovery-limited cases match the current muscle-specific effective stimulus model.
- Kept science thresholds and test expectations unchanged.
- Treated low-fatigue single-primary shoulder work as isolation for rest timer classification.
- Made sync conflict resolution merge workout exercises by stable child id or by same exercise/order when offline clients create different child ids.

### Risks / follow-up

- Existing Swift Sendable warning remains in `PPLABTemplateGenerator`.
- No commit was made.

## 2026-05-03

### Summary

- Built the PersonalizedLearningKit module as local-first, interpretable personalization above evidence guardrails.

### Files changed

- `Package.swift`
- `Sources/PersonalizedLearningKit/**`
- `Tests/PersonalizedLearningKitTests/**`
- Personalized learning architecture/science/development docs

### Tests run

- `swift build`
- `swift test --filter PersonalizedLearningKitTests`

### Decisions made

- ML calibrates safe options but cannot override guardrails.
- Core ML stays optional with interpretable fallback.
- Raw HealthKit samples are excluded from learning logs.

### Risks / follow-up

- Persist model state through SwiftData repositories later.
- Full suite still has pre-existing failures outside this task.
- Local Swift commands need external temp/cache while system disk is full.

## 2026-05-03

### Summary

- Initialized repository governance, documentation skeleton, GitHub templates and CI skeleton.
- Initialized Git because `.git` was missing.

### Files changed

- Root docs/config: `AGENTS.md`, `README.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `CODEOWNERS`, `.gitignore`, `.gitattributes`, `.editorconfig`.
- Documentation: `docs/project`, `docs/architecture`, `docs/science`, `docs/development`, `docs/agents`, `docs/logs`, `docs/adr`, `docs/templates`.
- GitHub: issue templates, PR template and CI skeleton.

### Tests run

- Required governance file existence check.
- `AGENTS.md` length check.
- CI safety check for missing Xcode/scheme references.
- Obvious secret-pattern scan.
- `swift build`.
- No app logic changed.

### Decisions made

- CI uses docs checks and SwiftPM build only; no Xcode scheme is referenced because no Xcode project exists.
- CODEOWNERS uses `@OWNER_PLACEHOLDER` until a real owner/team is known.

### Risks / follow-up

- Full test suite has known pre-existing failures outside this governance task.
- Replace CODEOWNERS placeholder before opening repository collaboration.
- Add Xcode scheme build/test once Xcode project is initialized.

## YYYY-MM-DD

### Summary

-

### Files changed

-

### Tests run

-

### Decisions made

-

### Risks / follow-up

-
