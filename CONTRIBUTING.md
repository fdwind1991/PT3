# Contributing

PT 3.0 is a privacy-first Apple-native bodybuilding app. Contributions must preserve explainability, testability and user control.

## Branch Strategy

- `main`: stable, releasable history.
- `develop`: optional integration branch when the team grows.
- `feature/*`: product or platform features.
- `fix/*`: bug fixes.
- `docs/*`: documentation-only work.
- `science/*`: science rules, evidence register or biomechanics updates.
- `refactor/*`: behavior-preserving code changes.
- `chore/*`: repo maintenance.

Do not work directly on `main` unless explicitly instructed.

## Commit Convention

Use concise Conventional Commit-style prefixes:

- `feat:`
- `fix:`
- `docs:`
- `test:`
- `refactor:`
- `chore:`
- `science:`
- `security:`

## Pull Request Rules

Every PR should include a summary, changed modules, tests run, docs updated, privacy impact, HealthKit impact, sync impact, science-rule impact and follow-up risks.

## Documentation Duty

Update docs when changing architecture, data models, formulas, recommendations, HealthKit permissions, sync behavior, science assumptions or public API contracts.

## Testing Duty

Business logic requires tests. Scoring, recommendations, sync conflict resolution, HealthKit parsing wrappers and adaptive daily decisions must be covered.

## ADR Duty

Architecture changes that affect module boundaries, persistence, sync, privacy, external dependencies or recommendation policy require an ADR in `/docs/adr`.

## Science Rule Changes

Science rules must update `/docs/science/evidence-register.md` and include evidence grade, confidence, uncertainty notes, affected logic and tests.

## Privacy and Security

Do not commit secrets, tokens, direct database credentials, HealthKit exports, local databases or personal user data. Report privacy/security concerns as `security:` work and avoid logging sensitive health data.

