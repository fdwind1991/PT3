# Changelog

All notable changes to this project will be documented in this file.

The format is based on Keep a Changelog and this project uses semantic versioning once releases begin.

## [Unreleased]

### Added

- Repository governance documentation.
- AGENTS.md project instructions.
- Architecture documentation skeleton.
- Science documentation skeleton.
- ADR templates.
- Git workflow documentation.
- CI skeleton.
- PersonalizedLearningKit module with interpretable feature snapshots, outcome labels, response models, guardrails, bandit scoring, Core ML fallback and privacy settings.
- PersonalizedLearningKit unit tests for learning, guardrails, confidence, privacy and Core ML fallback.
- Personalized learning science, architecture and ML testing documentation.
- Native Xcode project with shared iOS and watchOS simulator schemes.
- Minimal iOS and watchOS app entry points that reuse existing SwiftPM modules.
- User profile setup models, body metrics, HealthKit profile import adapters and strength normalization services.
- Profile setup SwiftUI flow and profile settings surface.
- Profile context adapters for PersonalizedLearningKit and AdaptiveTrainingOS.
- Unit tests for profile completeness, HealthKit import safety, strength levels, upper/lower balance, profile setup UI state and profile-context integration.
- SupabaseSyncKit with async queue models, consent gates, retry scheduling, injectable Supabase client factory, workout batch sync and conflict resolution.
- Supabase migrations for user-data tables, RLS policies, indexes, updated-at triggers, sync receipts and Edge Function scaffolds.
- Supabase environment/config examples with secret-safe `.gitignore` rules.
- Supabase sync tests for config safety, consent, queue behavior, batch sync, conflict resolution, migrations and payload mapping.
- Workout persistence event protocol and Supabase queue observer for non-blocking workout write sync integration.
- Opt-in Supabase live smoke test services for Auth, RLS and workout batch sync validation.
- Observer-aware workout logging write-path helpers for session/exercise/set/finish queue events.
- ServerAnalysisKit with data quality validation, recommendation audit, outcome labeling, feature snapshot privacy checks and Edge Function client wrappers.
- Supabase analysis migrations 000005-000009 for analysis runs, data quality reports, recommendation audits, outcomes, feature snapshots and invalidation queue.
- Server analysis Edge Functions for health, data quality scan, user analytics recompute, recommendation audit and outcome labeling.
- Live server analysis smoke tests for deployed Edge Functions.
- Production workout batch sync migration/RPC with batch runs, entity mappings, sync error logs, batch entities and analytics invalidation.
- Real `sync-workout-batch` Edge Function backed by authenticated JWT and transactional RPC processing.
- Live production workout batch smoke tests for transaction-backed sync, remote mappings, mutation receipts, analytics invalidation and duplicate-batch idempotency.
- SwiftData-backed sync queue, remote entity mapping, sync batch run and sync error log stores.
- Sync recovery and orchestration services for app launch/resume queue recovery, retry draining, auth/consent/config gates and foreground/background scheduling.
- App-shell sync lifecycle hook that forwards launch/resume events to an injectable sync recovery handler without calling Supabase from SwiftUI views.
- iOS-guarded background sync scheduler boundary with a no-op implementation for unsupported platforms and tests.
- Durable sync persistence and background scheduling architecture documentation.
- Concrete PT3 runtime environment wiring for Supabase config, Keychain-backed session state, sync queue stores, orchestrator, lifecycle recovery, workout persistence observer and safe sync status snapshots.
- iOS Info.plist BackgroundTasks identifiers for `com.pt3.sync.refresh` and `com.pt3.sync.processing`.
- Auth sync runtime and sync observability architecture documentation.
- Privacy-first account and sync-consent settings flow for Supabase email/password sign-in, sign-out, explicit workout sync consent and separate HealthKit/personalization sync toggles.
- Persisted `SyncConsentStateStore` storage so workout sync consent survives app restart without enabling sensitive data sharing.
- Account sync ViewModel tests covering missing config, sign-in state, workout consent and separate HealthKit/personalization consent.
- Core-owned profile import permission models and a HealthKit profile importer protocol so UI/profile setup can request profile data only after explicit user action.
- Strength baseline movement options covering upper and lower movement patterns for bodyweight-relative strength setup.
- Profile setup tests proving HealthKit imports stay in review until confirmed and unavailable/denied HealthKit access keeps manual profile setup usable.

### Changed

- Supabase sync enablement parsing now trims whitespace, handles surrounding quotes and accepts only `true`/`false`.
- Supabase local project config now matches the linked remote Postgres major version 17.
- Supabase remote migration status is documented as local/remote matched for migrations 000001-000004.
- `PPLABTemplateGenerator` now uses an explicit `@Sendable` default exercise-ID closure to avoid Swift concurrency warnings without changing template behavior.
- CI now runs full SwiftPM validation by default and keeps live Supabase smoke tests manual-only through GitHub Secrets.
- CI now keeps live server analysis smoke tests manual-only through GitHub Secrets.
- Workout batch sync now prefers the production Edge Function/RPC path, with direct RLS upsert retained as a development fallback.
- CI now keeps live production workout batch smoke tests manual-only through GitHub Secrets.
- Retryable queue failures now move into `waitingForRetry` with persisted `nextAttemptAt`, while non-retryable validation failures remain failed.
- The iOS app entry now constructs the concrete sync runtime when available while previews and missing-config launches remain no-op/disabled.
- `SupabaseAuthService` now supports user-initiated email/password sign-in through the Supabase Auth REST endpoint and stores sessions through the existing session store.
- Settings profile editing now reuses the profile setup flow and injected HealthKit importer instead of a read-only profile view.
- `PT3AppUI` receives the profile HealthKit importer through the app environment while macOS previews and missing HealthKit platforms use a safe unavailable importer.

### Fixed

- Local `.env.local` sync flag was corrected to a parseable enabled value without committing local config.
- Ignored `.env.local` was rewritten into shell-safe `KEY='value'` assignments so live tests can source it without parse errors.
- Remote `SupabaseLiveSmokeTests` now pass for Auth, RLS and workout batch sync/idempotency.
- Production `sync-workout-batch` now returns structured validation failures instead of scaffold-only not-implemented responses.

### Removed
