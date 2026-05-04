# Supabase Backend

PT 3.0 uses Supabase as an optional authenticated backend for cloud sync. The app remains local-first: workout logging, set completion, rest timers and workout completion must never depend on network availability.

## Security Model

The app uses Supabase URL plus publishable/anon key only for client-authenticated requests. This is not treated as a secret. User data is protected by Supabase Auth and Row Level Security.

Service-role and secret keys must never be stored in the app, Xcode config, SwiftPM package or Git. If a service role is ever needed, it may only exist in Supabase Edge Function secrets or trusted server-side jobs, and those functions must validate the user JWT before touching user rows.

## Tables

- `profiles`
- `body_metric_snapshots`
- `workout_sessions`
- `workout_exercises`
- `workout_sets`
- `recovery_metrics`
- `muscle_analytics_snapshots`
- `coach_recommendations`
- `daily_training_decisions`
- `cardio_prescriptions`
- `personalization_model_states`
- `sync_mutation_receipts`
- `analysis_runs`
- `analysis_run_items`
- `server_muscle_analytics_snapshots`
- `data_quality_reports`
- `data_quality_issues`
- `recommendation_audits`
- `recommendation_signals`
- `recommendation_guardrails`
- `recommendation_outcomes`
- `feature_snapshots`
- `analytics_invalidation_queue`
- `analysis_job_logs`

Every user-data table has a user-bound key. Most tables use `user_id`; `profiles.id` equals `auth.uid()`.

## RLS

All user-data tables enable RLS. Policies allow a user to select, insert and update only rows where `auth.uid()` matches the row owner. Client hard-delete policies are intentionally omitted; client deletes are represented by `deleted_at`.

HealthKit-derived rows in `recovery_metrics` require `cloud_sync_allowed = true` when `healthkit_derived = true`. Personalization model state can only be inserted when `cloud_sync_allowed = true`.

## Validation

Static validation is covered by `SupabaseSyncKitTests`: migrations must exist, RLS statements must contain `auth.uid()`, workout tables must keep `user_id`, synced tables must have `unique(user_id, client_generated_id)` where applicable, soft-delete columns must exist, indexes must exist and the sync receipt RPC must exist.

Live validation is opt-in through `SupabaseLiveSmokeTests`. It signs in with ignored local test credentials, verifies unauthenticated writes are blocked, verifies an authenticated user can write/read their own rows, optionally verifies a second user cannot read/write the first user's rows, and performs a workout batch sync smoke test.

As of 2026-05-04, Supabase CLI `2.95.4` is installed and the repository is linked to project `ohchhaebwiqoxqnsvfvp`. The local Supabase config uses Postgres major version 17 to match the linked project. `supabase migration list` shows local and remote migrations matched for 000001, 000002, 000003 and 000004.

`SUPABASE_ENABLE_SYNC` parsing accepts only trimmed/quoted `true` or `false` values and disables sync safely for invalid values. The ignored local `.env.local` file has been rewritten into shell-safe assignments and sources successfully without printing values.

`SupabaseLiveSmokeTests` now passes against the linked remote database. The live proof covers Supabase Auth sign-in, unauthenticated RLS denial, authenticated own-row RLS, cross-user RLS when both ignored test users are configured, workout batch sync and duplicate-batch idempotency. No service-role key is used for these checks.

In CI, live Supabase smoke tests and live server analysis smoke tests must remain manual-only through `workflow_dispatch` and GitHub Secrets. Default push and pull request CI runs static migration/RLS validation and package tests without backend credentials.

## Server Analysis

Migrations 000005-000009 add a backend intelligence layer for auditability and recomputation:

- versioned analysis runs with engine/science/seed versions
- server muscle analytics snapshots
- data quality reports and issues
- recommendation audits, signals and guardrails
- recommendation outcomes
- versioned feature snapshots
- lightweight invalidation queue triggers

The analysis layer is RLS-protected and user-scoped. Triggers only enqueue invalidations; they do not run heavy recomputation. Edge Functions use the user's JWT and do not require service-role keys for user-initiated analysis.

## Idempotency

Client-generated IDs are authoritative for identity. Tables that sync client-created records have `unique(user_id, client_generated_id)`. Mutation receipts use `unique(user_id, idempotency_key)` so retries can be safely deduplicated.

## Edge Functions

`sync-workout-batch` is scaffolded for a future transactional batch endpoint. It currently validates that an Authorization header exists and returns a deliberate not-implemented response. MVP app sync uses direct RLS-protected REST upserts through authenticated user tokens.

`health` is a lightweight function scaffold for deployment checks.

Analysis Edge Functions are deployed for:

- `analysis-health`
- `data-quality-scan`
- `recompute-user-analytics`
- `audit-recommendations`
- `label-recommendation-outcomes`

## Limitations

- No production Supabase project URL/key is committed.
- No service-role code path is implemented in app code.
- Batch Edge Function transaction logic is intentionally deferred.
- Realtime subscriptions are out of scope for the initial sync layer.
- Authenticated live smoke tests require valid confirmed Supabase Auth test users in ignored local env.
