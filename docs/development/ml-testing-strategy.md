# ML Testing Strategy

Personalized learning tests must prove that learning stays inside evidence and safety boundaries.

## Required Unit Tests

- Feature snapshots work without HealthKit permission.
- Logs never include raw HealthKit samples.
- Feature schema versioning is preserved.
- Outcome labeling handles performance, fatigue, pain, adherence and cardio interference.
- Muscle models adjust volume targets only when recovery and performance context support it.
- Exercise models return `keep`, `rotateSoon`, `remove` or `insufficientData`.
- Recovery models never let HRV alone trigger aggressive action.
- Cardio models require repeated sequences before interference conclusions.
- Bandit service selects only guardrail-approved actions.
- Guardrails block MRV violations, RIR 0 heavy hinges/squats/deadlifts, HRV-only deloads and unsafe intervals.
- Core ML fallback works when the model is missing.
- Schema mismatch blocks Core ML prediction/update.
- Privacy consent defaults are local-first and cloud sharing is off.

## Test Shape

Prefer deterministic tests. Avoid random exploration in unit tests. If future Thompson sampling is added, inject a seeded random source.

## Fixtures

Use mock advanced natural bodybuilding cases:

- High readiness week.
- Low readiness week.
- Upper-chest plateau.
- Cardio below target with good recovery.
- Cycling interference before legs.
- High systemic fatigue with underdosed muscle.
- Painful exercise that still improves performance.

## Acceptance

Tests should verify decisions and explanations. A model that returns the right action for the wrong, non-explainable reason is not acceptable.
