# Supabase Setup

This repository contains Supabase schema, RLS policy and Edge Function scaffolding, but no real project secrets.

## Local Files

- `supabase/config.toml`: local Supabase project config.
- `supabase/migrations`: schema, RLS, indexes and sync helper SQL.
- `supabase/functions`: Edge Function scaffolds.
- `supabase/.env.example`: example variables only.

Do not commit `.env`, `.env.local`, service-role keys or project-specific secrets.

## Create a Project

1. Create a Supabase project.
2. Enable Supabase Auth.
3. Apply migrations through Supabase CLI or dashboard SQL tools.
4. Copy the project URL and publishable/anon key into local Xcode config.
5. Keep service-role keys only in Supabase dashboard secrets or trusted server environments.

## CLI

If the Supabase CLI is installed:

```sh
supabase --version
supabase link --project-ref <project-ref>
supabase db push
supabase functions deploy health
supabase functions deploy sync-workout-batch --use-api
supabase functions deploy analysis-health --use-api
supabase functions deploy data-quality-scan --use-api
supabase functions deploy recompute-user-analytics --use-api
supabase functions deploy audit-recommendations --use-api
supabase functions deploy label-recommendation-outcomes --use-api
```

For local Edge Function secrets, use a local file that is ignored by Git:

```sh
supabase secrets set --env-file supabase/.env.local
```

## App Configuration

The app reads:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` or `SUPABASE_ANON_KEY`
- `SUPABASE_ENABLE_SYNC`

If any required value is missing, sync stays disabled and the app keeps working offline.

`SUPABASE_ENABLE_SYNC` must be `true` or `false`. Whitespace and surrounding single/double quotes are accepted, but values such as `yes`, `1` or `enabled` are treated as invalid and leave sync disabled.

## Validation

Run:

```sh
swift build
swift test --filter SupabaseSyncKitTests
git diff --check
```

If Supabase CLI is available, run `supabase --version`. Database linting can be added once a linked local project exists.

## Live Smoke Tests

Add these only to ignored local environment files:

```sh
SUPABASE_ENABLE_SYNC=true
PT3_ENABLE_LIVE_SUPABASE_TESTS=true
PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=false
PT3_TEST_SUPABASE_EMAIL=<test-user-email>
PT3_TEST_SUPABASE_PASSWORD=<test-user-password>
```

Optional second user for cross-user RLS:

```sh
PT3_TEST_SUPABASE_EMAIL_2=<second-test-user-email>
PT3_TEST_SUPABASE_PASSWORD_2=<second-test-user-password>
```

Run without printing values:

```sh
set -a
source .env.local
set +a
swift test --filter SupabaseLiveSmokeTests
```

The live test signs in via Supabase Auth, verifies RLS behavior, performs a direct RLS-protected workout batch upsert, verifies idempotency by repeating the batch, then soft-deletes smoke rows.

Production workout batch sync uses the deployed `sync-workout-batch` Edge Function and transactional `pt3_sync_workout_batch` RPC. Enable its separate live smoke only when the function is deployed:

```sh
set -a
source .env.local
set +a
PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true swift test --filter ProductionWorkoutSyncLiveTests
```

This test signs in, sends one workout batch with one session, two exercises and four sets, verifies remote mappings, batch run logs, mutation receipts and analytics invalidation, repeats the same batch to prove idempotency, then soft-deletes smoke rows.

If Auth returns `invalid_credentials`, treat authenticated RLS and workout sync as blocked. Confirm that the test users exist, email/password Auth is enabled, the users are confirmed when email confirmation is required, and the ignored local credentials match those users. Do not print the credentials while diagnosing.

## Current CLI Status

On 2026-05-04, Supabase CLI `2.95.4` is available and the repository is linked to project `ohchhaebwiqoxqnsvfvp`. `supabase db push` has been run outside Git, and `supabase migration list` shows local and remote migrations matched for 000001-000011. The linked project uses Postgres major version 17, so `supabase/config.toml` is set to `major_version = 17`.

The ignored `.env.local` file now sources without shell parse errors. `SupabaseLiveSmokeTests` passes against the linked remote database, covering Auth, RLS and workout batch sync/idempotency without service-role keys.

Migrations 000005-000009 add server analysis tables and are applied to the linked remote project. Migrations 000010-000011 add production workout batch logging, mapping and idempotency support and are also applied remotely. Analysis Edge Functions and `sync-workout-batch` have been deployed with `--use-api`; `ServerAnalysisLiveSmokeTests` and `ProductionWorkoutSyncLiveTests` pass when their live flags are supplied locally.
