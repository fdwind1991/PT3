# Security and Privacy

HealthKit and training data are sensitive.

- Use local-first storage.
- Do not commit secrets, tokens, API keys, local databases or HealthKit exports.
- Do not store direct database credentials in the app.
- Store auth tokens in Keychain.
- Sync backend access only through HTTPS APIs.
- Health data cloud sync requires explicit user consent.
- Provide export/delete flows.
- Keep the design GDPR-aware.
- Logs must not leak health data, tokens, raw identifiers or private notes.
- Privacy behavior changes require documentation and review.

The app must avoid medical, diagnostic or treatment claims.

## Personalized Learning Privacy

- Personalization is local-first by default.
- `PersonalizationPrivacySettings.cloudSyncPersonalizationEnabled` defaults to false.
- Anonymous pattern sharing and HealthKit-derived sharing require explicit opt-in.
- Raw HealthKit samples must not be written into model logs, prediction audits or debug output.
- On-device Core ML updates require local learning consent and separate model-update consent.
- LLM explanation personalization, if enabled later, may rewrite language only; it must not choose training actions.
- Personalization reset must remove model state, audit records and pending personalization sync queue entries.
- Population priors may use only aggregated or anonymized model updates and must never require direct identifiers or raw HealthKit data.

## Profile Privacy

- Gender identity is optional and for display/profile context only.
- Training-norm sex is optional and used only for strength normalization.
- Biological sex imported from HealthKit must be reviewed by the user before storage.
- Body mass, height, body fat and lean mass imports must be field-by-field confirmable.
- Bodyweight auto-sync is off by default.
- Profile-derived priors are weak; personal workout history supersedes them as data accumulates.
- Profile values must not be written into debug logs, crash logs, analytics or backend sync without explicit consent.
- Profile setup and profile settings remain local-first. HealthKit profile import is user initiated, reviewed before apply and does not enable profile sync, HealthKit-derived cloud sync or personalization cloud sync.

## Supabase Sync Privacy

- Supabase sync is optional and disabled without local config plus user/account enablement.
- Workout sync, profile sync, HealthKit-derived sync, analytics sync, recommendation sync and personalization cloud sync are separate consent flags.
- HealthKit-derived recovery rows may sync only when `healthkit_derived = true` and `cloud_sync_allowed = true`.
- Personalization model state may sync only when personalization cloud sync is explicitly enabled.
- Supabase client config may log only whether config is present or missing, never URL/key/token values.
- Service-role keys are forbidden in app code, Xcode config, SwiftPM manifests, tests and Git.
- RLS policies must remain enabled on every user-data table.
- Client hard deletes are not exposed; use soft delete with `deleted_at`.
- Live smoke tests must use normal Supabase Auth test users, never service-role keys.
- Live test rows are marked with `pt3_sync_smoke_test` and cleaned up through soft delete.
- Live Auth diagnostics may report only status/error classes such as `invalid_credentials`; they must not print emails, passwords, keys or tokens.
- Production workout batch sync logs only batch status, entity counts, duration, retryability and structured error classes. It must not print bearer tokens, publishable keys, full raw workout payloads, HealthKit samples or private workout notes.
- SwiftData sync persistence stores queue items, remote mappings, batch runs and error summaries only. It must not store tokens, passwords, service-role keys, raw HealthKit samples or unconsented HealthKit-derived payloads.
- Background sync is gated by the same config, auth and consent checks as foreground sync. Scheduling a background task must not turn on HealthKit-derived sync or personalization cloud sync.
- Runtime Auth session storage uses Keychain when available. Sync status snapshots expose safe auth state, counts, timestamps and error codes only; they must not expose tokens, keys, raw payload JSON, workout notes or raw HealthKit samples.
- Account sync activation is explicit in Settings. Email/password sign-in is user initiated, workout sync consent is off until toggled, and HealthKit-derived plus personalization cloud sync remain separate consent flags that are not enabled by workout sync.

## Server Analysis Privacy

- Server analysis uses authenticated user JWTs and RLS.
- Analysis Edge Functions must derive the user from verified Auth context, not payload `user_id`.
- HealthKit-derived feature snapshots require `cloud_sync_allowed = true`.
- Personalization feature snapshots require `cloud_sync_allowed = true`.
- Analysis logs may include counts, status and durations, but not raw HealthKit samples, tokens, passwords or private workout notes.
- Service-role keys remain forbidden in app code, SwiftPM targets, Xcode config, tests and Git.
