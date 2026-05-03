# ADR-002: Offline First Sync

## Status

Accepted

## Context

Workout logging must work in the gym and on Apple Watch without reliable network access.

## Decision

Use local data first and sync through an abstract `SyncService`. Do not include direct database credentials in the app. Use client-generated IDs, timestamps, soft deletes and conflict strategies.

## Alternatives considered

- Cloud-first writes.
- Direct database access from the client.

## Consequences

Offline-first increases sync complexity but reduces data loss risk and improves workout reliability.

## Impact on:

- App architecture: repositories and sync engine boundaries.
- Data model: sync metadata required.
- Privacy: cloud sync must be explicit.
- Testing: conflict resolution tests mandatory.
- Documentation: sync behavior and risks tracked in docs.

