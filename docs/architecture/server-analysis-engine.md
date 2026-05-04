# Server Analysis Engine

PT 3.0 now has a server-side analysis layer for reliability, auditability and recomputation of synced data. It is not a new training method and it does not replace the app's local-first engines.

## Purpose

- Recompute synced workout analytics on the backend.
- Record analysis runs with engine, science-rule and exercise-seed versions.
- Detect data quality issues after sync.
- Audit recommendations for explainability and guardrail violations.
- Label outcomes from subsequent performance, fatigue, pain and adherence proxies.
- Store versioned feature snapshots for future personalization.
- Queue invalidations when workouts, sets, recovery metrics, body metrics or recommendations change.

## Boundaries

- Workout logging remains local-first and never waits for backend analysis.
- HealthKit-derived data is excluded unless `cloud_sync_allowed = true`.
- Personalization data is excluded unless personalization cloud sync is explicitly enabled.
- Edge Functions use the user's Auth token and RLS; no service-role key is used by the app.
- Backend analysis audits existing data and writes snapshots; it does not generate new recommendations.

## Tables

- `analysis_engine_versions`
- `analysis_runs`
- `analysis_run_items`
- `analysis_job_logs`
- `server_muscle_analytics_snapshots`
- `data_quality_reports`
- `data_quality_issues`
- `recommendation_audits`
- `recommendation_signals`
- `recommendation_guardrails`
- `recommendation_outcomes`
- `feature_snapshots`
- `analytics_invalidation_queue`

## Edge Functions

- `analysis-health`
- `data-quality-scan`
- `recompute-user-analytics`
- `audit-recommendations`
- `label-recommendation-outcomes`

All user-facing analysis functions require a valid Supabase Auth JWT and derive the user from `supabase.auth.getUser()`. Payload `user_id` is not trusted.

## Current Status

Migrations 000005-000009 have been pushed to the linked remote project. All five analysis Edge Functions are deployed and live smoke tested through `ServerAnalysisLiveSmokeTests`.
