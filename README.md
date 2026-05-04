# PT 3.0

PT 3.0 is an Apple-native iOS/watchOS bodybuilding-first training app for advanced natural lifters. It combines workout logging, muscle analytics, exercise biomechanics, HealthKit recovery signals, Apple Watch set logging, cardio support and adaptive programming.

PPL x2 is the bootstrap template for early data collection. The long-term product goal is a daily adaptive training OS that chooses the highest-value bodybuilding stimulus against acceptable recovery cost.

## Core Principles

- Apple-native first: SwiftUI, SwiftData where appropriate, HealthKit, WatchConnectivity and system UX patterns.
- Bodybuilding-first: cardio supports hypertrophy, recovery, health and work capacity.
- Privacy-first and offline-first: HealthKit data is local by default and cloud sync is explicit opt-in.
- Explainable recommendations: no black-box coaching, no medical claims and no pseudo-precise biomechanics.
- Business logic belongs in services and domain modules, not SwiftUI views.

## Tech Stack

- Swift Package Manager
- Swift 6+ target code where supported
- SwiftUI and SwiftData for app-facing layers
- HealthKit integration
- WatchConnectivity and watchOS UI
- Swift Charts planned for dashboards
- External sync behind abstract protocols

## Repository Structure

- `Sources/PT3Core`: core domain models, workout logging, analytics, sync contracts and seed data.
- `Sources/HypertrophyScienceKit`: evidence-informed hypertrophy scoring and recommendations.
- `Sources/ExerciseBiomechanicsSeedKit`: exercise, biomechanics and stimulus seed database.
- `Sources/AdaptiveTrainingOS`: daily adaptive training, cardio, interference and response modeling.
- `Sources/PT3HealthKitIntegration`: privacy-first HealthKit adapters.
- `Sources/PT3WatchApp`: compact watch logging and connectivity.
- `Sources/PT3AppUI`: SwiftUI app shell and screens.
- `Tests`: unit tests for logic modules.
- `docs`: product, architecture, science, development, agent and ADR documentation.

## Quick Start

```sh
swift build
swift test --filter AdaptiveTrainingOSTests
```

Full package validation:

```sh
swift test
```

Run the current SwiftUI app shell on macOS for local preview:

```sh
scripts/run-mac-preview.sh
```

Xcode iOS/watchOS app schemes are pending until the Xcode project is initialized. Do not invent iOS/watchOS scheme names in CI or docs.

## Build and Test Commands

- SwiftPM build: `swift build`
- Focused Adaptive Training OS tests: `swift test --filter AdaptiveTrainingOSTests`
- Full package test run: `swift test`
- macOS app shell preview: `scripts/run-mac-preview.sh`

## Documentation Index

- Agent instructions: [AGENTS.md](AGENTS.md)
- Product docs: [docs/project](docs/project)
- Architecture docs: [docs/architecture](docs/architecture)
- Science docs: [docs/science](docs/science)
- Development workflow: [docs/development](docs/development)
- Agent workflow and logs: [docs/agents](docs/agents)
- Decision records: [docs/adr](docs/adr)

## Git Workflow

Use feature branches and small coherent commits. Do not commit or rewrite history unless explicitly instructed. Branch prefixes include `feature/`, `fix/`, `docs/`, `science/`, `refactor/` and `chore/`. Commit prefixes follow Conventional Commits plus `science:` and `security:`.

## Privacy and Security Notes

No secrets, API keys, direct database credentials or HealthKit exports belong in the repository. Health data is sensitive and should be local-only unless the user explicitly enables sync. Backend communication must go through a secure API and token storage should use Keychain.

## Project Status

This is an early engineering repository with SwiftPM modules for core logic, hypertrophy science, exercise seed data, HealthKit integration, watchOS scaffolding and adaptive training decisions. Governance and documentation are now being formalized for long-term development.
