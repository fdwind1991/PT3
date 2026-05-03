# ADR-003: HealthKit Privacy First

## Status

Accepted

## Context

HealthKit data is sensitive and permission-dependent.

## Decision

Use HealthKit data locally unless the user explicitly enables sync. Request only necessary permissions. Support export/delete. Avoid medical claims.

## Alternatives considered

- Sync health data by default.
- Request broad permissions at onboarding.

## Consequences

Privacy-first behavior reduces data risk and builds trust, but requires careful local fallbacks when data is unavailable.

## Impact on:

- App architecture: HealthKit adapters remain separate from coaching logic.
- Data model: health data sync flags required.
- Privacy: explicit consent required.
- Testing: unavailable/denied/empty data states.
- Documentation: permission changes must be documented.

