# AGENTS.md

## Project

PT 3.0 is an Apple-native iOS/watchOS bodybuilding-first training application.

The product goal is to become an adaptive personal trainer for advanced natural bodybuilders. It combines workout logging, muscle analytics, exercise biomechanics, recovery readiness, HealthKit data, Apple Watch logging, cardio conditioning, adaptive programming, plateau detection and evidence-informed recommendations.

## Non-negotiable principles

- Apple-native first.
- SwiftUI for UI.
- SwiftData for local persistence where appropriate.
- HealthKit privacy-first.
- Offline-first.
- No business logic in SwiftUI views.
- No black-box recommendations without explanation.
- No medical claims.
- No anabolic-enhanced assumptions.
- Bodybuilding-first; cardio supports hypertrophy, recovery and health.
- Evidence-informed, not pseudo-precise.
- Every recommendation must be explainable.
- Every automatic change must be user-reviewable.
- User data must not be overwritten or deleted without explicit instruction.

## Agent behavior

Before making changes:

1. Read this file.
2. Read `/docs/project/product-vision.md`.
3. Read `/docs/architecture/overview.md`.
4. Read relevant files in `/docs/science`.
5. Run `git status`.
6. Identify existing conventions.
7. Make the smallest coherent change.
8. Update documentation when behavior, architecture, models or assumptions change.
9. Add or update tests for business logic.
10. Summarize changed files and reasoning.

## Forbidden behavior

Do not:

- Rewrite Git history.
- Delete user data.
- Replace architecture without an ADR.
- Add dependencies without justification.
- Put domain logic inside Views.
- Treat HRV as a single-source decision maker.
- Treat tonnage as the main hypertrophy metric.
- Use random "AI" logic without deterministic rules and explainability.
- Make medical, diagnostic or treatment claims.
- Claim biomechanics coefficients are exact.
- Make silent changes to privacy behavior.
- Commit secrets, tokens, API keys or health data.
- Generate placeholder business logic unless clearly marked as temporary.

## Coding standards

- Use Swift 6+.
- Prefer clear domain models.
- Prefer protocols for services and repositories.
- Use dependency injection.
- Use async/await where appropriate.
- Keep modules testable.
- Keep formulas centralized in configuration objects.
- Avoid magic numbers.
- Write unit tests for scoring, recommendations, sync logic and HealthKit parsing.
- Use mock data for previews and tests.

## Documentation rules

Update documentation when changing:

- Data models
- Domain logic
- Scoring formulas
- Exercise biomechanics
- Recovery/readiness rules
- Cardio rules
- Sync behavior
- Privacy behavior
- HealthKit permissions
- Architecture
- Public API contracts
- Build/test commands

Use `/docs/adr` for architecture decisions, `/docs/logs` for progress and risks, `/docs/science/evidence-register.md` for science assumptions, and `/docs/agents/agent-session-log.md` for Codex session summaries.

## Git workflow

- Work on feature branches.
- Do not commit unless instructed.
- Before final response, report changed files, tests run, tests not run, assumptions, risks and a suggested next step.

Branch names: `feature/<short-name>`, `fix/<short-name>`, `docs/<short-name>`, `science/<short-name>`, `refactor/<short-name>`.

Commit prefixes: `feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`, `science:`, `security:`.

## Testing expectations

Business logic requires tests. Mandatory coverage includes muscle stimulus scoring, effective set calculation, recovery readiness, neuromuscular fatigue, plateau detection, exercise substitution, cardio prescription, interference risk, adaptive split decisions and sync conflict resolution.

If tests cannot be run, state why.

## Extended instructions

Read these when relevant:

- `/docs/agents/codex-workflow.md`
- `/docs/agents/task-execution-rules.md`
- `/docs/agents/planning-rules.md`
- `/docs/agents/review-rules.md`
- `/docs/development/testing-strategy.md`
- `/docs/science/evidence-framework.md`
- `/docs/architecture/overview.md`

