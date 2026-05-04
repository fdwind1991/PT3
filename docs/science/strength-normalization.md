# Strength Normalization

Strength normalization helps PT 3.0 interpret baseline strength before enough personal workout history exists.

## Current Method

The first implementation uses a heuristic provider:

- e1RM is estimated from load and reps.
- Bodyweight-relative strength is calculated as `e1RM / bodyMassKg`.
- Movement-pattern bands classify strength as unknown, novice, beginner, intermediate, advanced or elite.
- Training-norm sex can adjust normalized score bands when the user opts in.
- Confidence is low/moderate because no external validated norm dataset is bundled yet.

This does not produce exact percentiles.

## Guardrails

- Missing bodyweight returns `unknown`.
- Training-norm sex affects normalized score, not raw e1RM.
- Gender identity is not used for standards.
- The app must not say men/women should train differently based on profile alone.
- Personal workout history receives higher confidence than manual estimates.
- Personal training data supersedes general priors once enough data exists.

## Upper/Lower Balance

The balance service uses normalized movement scores:

- Upper index: horizontal press, vertical press, vertical pull and horizontal pull.
- Lower index: squat, hinge, hip thrust and knee flexion/extension where available.
- Pressing and pulling are compared separately.
- Squat and hinge/posterior-chain are compared separately.

If press/pull or squat/hinge data is missing, status becomes unknown or confidence is reduced.

## Setup Baseline Options

The profile setup baseline asks for movement patterns rather than a fixed powerlifting total:

- Horizontal press / vertical press
- Vertical pull / horizontal pull
- Squat pattern / hip hinge
- Hip thrust
- Knee flexion / knee extension
- Optional calf raise

The user can skip any lift. Missing baselines reduce confidence rather than blocking setup.
