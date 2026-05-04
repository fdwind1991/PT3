# Personalized Learning

Personalized learning calibrates training rules to the individual user. It is not a black-box coach and it is not a safety authority.

## Principle

Evidence rules define the safe action space. Personalized models estimate which safe option is most likely to work for this user.

The app may learn:

- Productive volume ranges per muscle.
- Best frequency ranges per muscle.
- Exercise stimulus-to-fatigue response.
- Exercise pain and adherence risk.
- Recovery-marker reliability.
- Failure exposure tolerance.
- Cardio dose and modality response.
- Cardio interference patterns.
- Bodyweight-relative strength trends and profile-context confidence.

The app must not learn unrestricted training programs, medical claims or anabolic-enhanced assumptions.

## Data Thresholds

- Exercise response: 4 exposures minimum; stronger confidence after 8-16 exposures.
- Muscle response: 4 weeks minimum; adaptive changes after 8+ weeks.
- Frequency response: 6+ weeks.
- HRV baseline: 14 days minimum, 28 days preferred.
- Sleep trend: 7-14 days.
- Deload/light-day response: at least 2 events.
- Cardio trend: 2-4 weeks.
- Cardio interference: at least 3 relevant cardio plus lower-body training sequences.

Below threshold, the app uses evidence-informed defaults and explains that personal data is insufficient.

## Profile Context

`ProfileLearningContext` may improve early confidence and normalization when the user provides body mass, height, training experience, training-norm sex or strength baselines.

Rules:

- Profile priors are weak.
- Missing profile data is valid and lowers confidence instead of blocking the app.
- Bodyweight-relative e1RM trends can be used when body mass is known.
- Training-norm sex may affect normalized strength score only, not raw load/reps/e1RM.
- Personal training history overrides profile priors once data thresholds are met.
- Profile context cannot override safety guardrails.
- Optional movement-pattern baselines span press, pull, squat, hinge, hip thrust and knee flexion/extension so early bodyweight-relative features are not limited to powerlifting lifts.

## Learning Methods

- Rolling averages and EWMA for trends.
- Bayesian-style posterior mean/variance for volume, exercise reward and fatigue sensitivity.
- Contextual bandit for choosing between safe rule-generated actions.
- Optional Core ML for on-device prediction once consent, data and schema requirements are met.
- Population priors only with explicit opt-in and aggregate/anonymized updates.

## Reward Rules

Composite reward includes performance, adherence, recovery and hypertrophy-need fulfillment. It penalizes excessive fatigue, pain, cardio interference and rule violations.

Short-term progress with high pain or excessive fatigue is not a high-quality reward.

## Guardrails

`SafePolicyGuardrailService` blocks or downgrades learned actions when:

- Proposed volume exceeds MRV.
- Pain is high.
- A deload is based on HRV alone.
- RIR 0 is proposed for heavy deadlift/squat/hinge patterns.
- Intervals are close to heavy leg training or lower-body fatigue is high.
- The user is in an aggressive deficit and strength is declining.
- Systemic or local recovery debt is high.
- Model confidence is too low.
- Data thresholds are not met.

## Explainability

Every learned recommendation must state:

- What personal pattern was observed.
- Which confidence level applies.
- Which guardrails were applied.
- Why defaults were retained or changed.
- What the fallback action is.

User-facing copy should say, for example:

> Op basis van je laatste 8 chest-sessies lijkt meer volume minder op te leveren dan betere oefenkeuze.

It should not say:

> AI says you should train less.
