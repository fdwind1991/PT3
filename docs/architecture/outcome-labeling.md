# Outcome Labeling

Outcome labeling uses rule-based proxies to evaluate what happened after a recommendation. It is not a hypertrophy measurement and it is not an ML model.

## Windows

MVP support:

- `next_session`
- `next_7d`

Schema supports:

- `next_48h`
- `next_microcycle`
- `next_mesocycle`

## Proxies

Performance:

- e1RM trend.
- Load/reps changes.
- Ability to maintain prior performance.

Fatigue:

- Session RPE.
- Recovery metrics when cloud consent allows them.

Pain:

- Set-level pain scores.
- Severe pain strongly lowers composite reward.

Adherence:

- Accepted/completed/modified/skipped status when available.

## Reward

Composite reward remains rule-based. Short-term progress with severe pain or excessive fatigue is not treated as a high-quality outcome.
