# Testing Strategy

Unit tests are mandatory for business logic.

## Required Coverage

- Formulas
- Scoring
- Recommendation logic
- Sync conflict handling
- HealthKit parsing wrappers
- Exercise substitution
- Adaptive daily decisions
- Rest timer rules
- Plateau detection
- Muscle analytics

## No Test Requirement

- Pure documentation changes
- Static text
- Simple SwiftUI layout with no logic

## Commands

```sh
swift build
swift test --filter AdaptiveTrainingOSTests
swift test
```

If the full test suite is red for known existing failures, report the exact failing tests and run the focused tests for the area changed.

