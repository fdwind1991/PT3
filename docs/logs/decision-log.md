# Decision Log

## DEC-0002 — Personalized learning is calibration, not authority

- Date: 2026-05-03
- Status: Accepted
- Context: PT 3.0 needs user-specific learning for volume, frequency, exercise response, recovery and cardio without becoming a black-box program generator.
- Decision: Add `PersonalizedLearningKit` as an interpretable local-first layer above evidence rules. Rule engines define safe action candidates; ML calibrates and ranks them; guardrails can block or downgrade any learned action.
- Alternatives: Use only static evidence rules; introduce unrestricted ML-generated programming.
- Consequences: Recommendations remain explainable, reversible and user-reviewable. More model state and tests are required, but unsafe personalization has a clear control point.
- Follow-up: Persist model state through SwiftData once app persistence boundaries are finalized.

## DEC-0001 — Repository governance baseline

- Date: 2026-05-03
- Status: Accepted
- Context: The project needed permanent guidance for Codex behavior, documentation, Git workflow, science assumptions and CI safety.
- Decision: Add root governance files, documentation tree, ADRs, templates, GitHub templates and a safe CI skeleton. Initialize Git because `.git` was missing.
- Alternatives: Keep informal prompt-only governance; postpone docs until app features mature.
- Consequences: Future changes have clearer review, documentation and testing expectations. Initial setup adds many untracked files because this is a newly initialized repository.
- Follow-up: Replace CODEOWNERS placeholder and enable stricter CI tests after baseline tests are green.

## DEC-0001 — Title

- Date:
- Status:
- Context:
- Decision:
- Alternatives:
- Consequences:
- Follow-up:
