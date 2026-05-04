# Personalized Learning Architecture

`PersonalizedLearningKit` sits above rule-based engines and below user-facing recommendations.

## Dependencies

- `PT3Core` for IDs and workout domain primitives.
- `HypertrophyScienceKit` for muscle volume, recovery, neuromuscular fatigue and evidence rules.
- `AdaptiveTrainingOS` for daily decisions, cardio status and exercise response primitives.
- `ExerciseBiomechanicsSeedKit` for future exercise profile enrichment.
- `PT3Core/Profile` for optional profile context, bodyweight-relative strength and weak priors.

## Services

- `LearningDataPipelineService`: generates sanitized feature snapshots and warnings.
- `FeatureExtractionService`: maps volume, recovery, neuromuscular and cardio context into feature vectors.
- `PersonalizedProfileContextAdapter`: applies profile-context confidence modifiers and bodyweight-relative trend helpers.
- `OutcomeLabelingService`: labels proxy outcomes from future performance, soreness, pain, adherence and cardio sequences.
- `PersonalizationStateService`: stores local model state and supports reset.
- `MuscleResponseModelService`: learns MEV/MAV/MRV, frequency, failure tolerance and recovery time.
- `ExerciseResponseModelService`: learns keep/rotate/remove, stimulus, fatigue, pain risk and reward.
- `RecoveryResponseModelService`: learns recovery-marker reliability and response to light days/deloads/recovery walks.
- `CardioResponseModelService`: learns cardio modality response and interference.
- `FatigueSensitivityModelService`: combines muscle, recovery and neuromuscular fatigue sensitivity.
- `TrainingActionBanditService`: scores only safe candidate actions.
- `SafePolicyGuardrailService`: blocks or downgrades unsafe ML output.
- `ModelConfidenceService`: computes confidence from datapoints, consistency, missingness, RIR reliability and measurement quality.
- `ModelVersioningService`: binds model state to feature schema, science rule and guardrail versions.
- `OnDeviceModelTrainingService`: optional Core ML wrapper with interpretable fallback.
- `RecommendationPersonalizationService`: applies model state and guardrails to rule-based recommendations.
- `LearningExplanationService`: produces audit-friendly explanations.
- `PrivacyConsentService`: owns local/cloud/share/Core ML consent defaults.

Optional later services:

- `FederatedPriorSyncService`
- `PopulationPriorModelService`
- `LLMExplanationService`

`LLMExplanationService` may rewrite or summarize explanations only. It must not choose training actions.

## Control Flow

1. Rule engines produce safe candidate actions.
2. Feature pipeline builds `LearningFeatureSnapshot`.
3. Response models and bandit state score the candidates.
4. Guardrails evaluate the proposed action.
5. A recommendation is emitted only if it is explainable and user-reviewable.
6. Later outcomes update model state and prediction audit records.

## Fallback

## Profile Context

`LearningFeatureSnapshot` can carry `ProfileLearningContext` when available. This supports:

- bodyweight-relative progression
- strength-normalized feature interpretation
- confidence adjustment when profile data is sparse
- weak fallback priors before enough personal training data exists

Profile context is optional. Missing data lowers confidence and keeps defaults conservative. Training-norm sex must never become a hard gendered programming rule.

## Fallback

The app must work without Core ML, cloud priors, profile data or HealthKit permission. Missing data lowers confidence and keeps defaults conservative.
