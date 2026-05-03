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
