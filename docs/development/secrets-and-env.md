# Secrets and Environment Files

PT 3.0 must not commit secrets.

## Allowed in Git

- `.env.example`
- `supabase/.env.example`
- `Config/Supabase.xcconfig.example`
- Documentation that explains variable names without real values.

## Ignored Locally

- `.env`
- `.env.*`
- `supabase/.env`
- `supabase/.env.*`
- `Config/Local.xcconfig`
- `Config/Supabase.local.xcconfig`
- `*.secrets.xcconfig`

The `.env.example` and `supabase/.env.example` files are explicitly unignored so templates remain versioned.

## Supabase Keys

The Supabase URL and publishable/anon key can be used by the app for authenticated client requests. They are not service secrets. RLS and Auth protect user data.

Service-role keys are secrets. They must never be placed in app code, SwiftPM files, Xcode config, watchOS targets, tests, screenshots or logs.

## Logging

Logs may state that Supabase config is present or missing. Logs must not print key values, auth tokens, HealthKit-derived values, body metrics, workout notes or raw payloads.

Runtime sync status snapshots may show counts, timestamps, safe auth state and error codes only. They must not show access tokens, publishable keys, payload JSON, raw HealthKit samples or test credentials.

The account settings flow may accept email/password input for Supabase Auth, but those values must remain in UI state only for the sign-in request. They must not be logged, stored in docs, committed, added to screenshots or surfaced in sync status.

## Live Test Credentials

The following variables are allowed only in ignored local files or shell environment:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `SUPABASE_ENABLE_SYNC`
- `PT3_ENABLE_LIVE_SUPABASE_TESTS`
- `PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS`
- `PT3_TEST_SUPABASE_EMAIL`
- `PT3_TEST_SUPABASE_PASSWORD`
- `PT3_TEST_SUPABASE_EMAIL_2`
- `PT3_TEST_SUPABASE_PASSWORD_2`

These values must not be committed, printed in logs or added to Xcode project files.

`SUPABASE_ENABLE_SYNC` is not a secret, but it is still local configuration. The app accepts only trimmed/quoted `true` or `false`; invalid values disable sync safely. Diagnostic output must say only whether sync parsed as enabled, disabled/missing or invalid.

Use shell-safe local env formatting for live tests:

```sh
KEY='value'
```

Do not add spaces around `=`, multiline values, unclosed quotes or inline comments after secret values. If a live Auth smoke test reports `invalid_credentials`, report only the error class and fix the ignored local test-user setup without printing emails, passwords, tokens or keys.

## GitHub Actions Secrets

Default CI must not require secrets. Manual live backend smoke tests require these GitHub Secrets:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `SUPABASE_ENABLE_SYNC`
- `PT3_ENABLE_LIVE_SUPABASE_TESTS`
- `PT3_TEST_SUPABASE_EMAIL`
- `PT3_TEST_SUPABASE_PASSWORD`

Manual live server analysis smoke tests also require:

- `PT3_ENABLE_LIVE_ANALYSIS_TESTS`

Manual live production workout batch smoke tests also require:

- `PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS`

Optional cross-user RLS checks use:

- `PT3_TEST_SUPABASE_EMAIL_2`
- `PT3_TEST_SUPABASE_PASSWORD_2`

Do not add `SUPABASE_SERVICE_ROLE_KEY` to client package CI. A service role may only be considered in a future server-only deploy workflow with explicit review.
