# Architecture Overview

PT 3.0 is organized as testable Swift modules with UI kept separate from business logic.

## Modules

- `AppShell`: app entry, navigation and dependency wiring.
- `WorkoutLogging`: sessions, exercises, sets, rest timers and logging services.
- `ExerciseLibrary`: exercise browsing, seed data and substitutions.
- `HypertrophyScienceKit`: effective stimulus, volume, recovery, plateau and recommendation rules.
- `ExerciseBiomechanicsSeedKit`: evidence-informed exercise biomechanics seed database.
- `AdaptiveTrainingOS`: daily training, cardio, split and response decisions.
- `PersonalizedLearningKit`: local-first personalization layer for feature snapshots, outcome labels, response models, guarded bandit action scoring, confidence, model versioning and Core ML fallback.
- `MuscleAnalytics`: weekly muscle volume, balance and recovery debt.
- `RecoveryEngine`: subjective and HealthKit recovery context.
- `HealthKitIntegration`: HealthKit permissions and local data adapters.
- `WatchApp`: compact watch logging, timers, heart rate and quick feedback.
- `SyncEngine`: offline-first queueing, conflict resolution and backend API boundary.
- `Dashboard`: progress, recovery, muscle analytics and today views.
- `Settings`: privacy, export/delete, sync and preferences.

## Data Flow

HealthKit + user input + workout logs
-> analytics engines
-> daily decision service
-> recommendation engine
-> user accepts/dismisses
-> updated plan
-> logging
-> self-learning response model

SwiftData/local persistence is the immediate source of truth. Sync is asynchronous and must not block logging.

## Personalized Learning Flow

Rule-based engines remain the safety authority. `PersonalizedLearningKit` calibrates those decisions per user:

1. Workout, muscle analytics, recovery, neuromuscular fatigue and cardio status are converted into `LearningFeatureSnapshot`.
2. Later performance, soreness, pain, adherence and cardio-interference proxies become `TrainingOutcomeLabel`.
3. Interpretable models update muscle, exercise, recovery and cardio response states.
4. `TrainingActionBanditService` scores only rule-generated safe actions.
5. `SafePolicyGuardrailService` blocks or downgrades unsafe personalization before any recommendation reaches the user.
6. `LearningExplanationService` records why the app is confident, uncertain, blocked or downgraded.

Core ML is optional and on-device only. If no model exists, or schema/consent/data thresholds fail, the app must keep working through interpretable fallback models.
