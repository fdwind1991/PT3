# ADR-001: Apple Native First

## Status

Accepted

## Context

PT 3.0 needs to feel like a premium Apple app across iPhone and Apple Watch.

## Decision

Use SwiftUI, HealthKit, WatchConnectivity, SwiftData where appropriate and native Apple UX patterns. Do not ship a webapp shell.

## Alternatives considered

- Cross-platform web or hybrid app.
- Native iOS only without watchOS integration.

## Consequences

Native implementation increases platform-specific work but improves privacy, performance, HealthKit integration and watchOS ergonomics.

## Impact on:

- App architecture: modular Swift targets.
- Data model: SwiftData-compatible local models.
- Privacy: direct HealthKit permission control.
- Testing: Swift unit tests and simulator tests.
- Documentation: Apple-native assumptions must stay current.

