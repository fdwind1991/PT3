# Recommendation Audit

Recommendation audit is a server-side consistency check. It does not create new recommendations and it does not run AI.

## Checks

- Title is present.
- Explanation is present.
- Action is present.
- Confidence exists and is within 0...1.
- Evidence grade exists.
- No HRV-only deload.
- No volume increase when recovery-limited signals exist.
- No failure recommendation on high-risk hinges/squats.
- No HIIT near heavy legs when fatigue context is high.
- No high confidence when minimum-data language says data is insufficient.
- Stale recommendations are marked when old and not accepted/completed.

## Audit Trail

The backend stores:

- `recommendation_audits`
- `recommendation_signals`
- `recommendation_guardrails`

This gives every synced recommendation an auditable trail of signals, guardrails and engine/science versions.
