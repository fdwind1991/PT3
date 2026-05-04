# Feature Store

`feature_snapshots` is a versioned backend feature store for synced, consent-allowed analysis features.

## Scope

- `user`
- `muscle`
- `exercise`
- `recovery`
- `cardio`
- `profile`
- `recommendation`

## Versioning

MVP schema version:

- `pt3-feature-schema-v1`

Every feature row stores:

- `feature_schema_version`
- source
- confidence
- analysis run reference

## Privacy

Feature snapshots with `contains_healthkit_derived_data = true` require `cloud_sync_allowed = true`.

Feature snapshots with `contains_personalization_data = true` require `cloud_sync_allowed = true`.

The default server-generated workout summary contains no HealthKit-derived data and no personalization state.
