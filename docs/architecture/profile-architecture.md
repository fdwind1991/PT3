# Profile Architecture

The profile layer lives across:

- `PT3Core/Profile`
- `PT3HealthKitIntegration/Profile`
- `PT3AppUI/ProfileSetup`
- `PersonalizedLearningKit/Integration`
- `AdaptiveTrainingOS/Integration`

## Core Services

- `ProfileValidationService`: computes profile completeness.
- `BodyMetricsService`: creates body metric snapshots, applies confirmed imports and protects bodyweight auto-sync.
- `HealthKitProfileImporting`: core protocol used by UI and runtime injection so unsupported platforms can use a safe unavailable importer.
- `StrengthLevelService`: converts optional strength baselines into movement strength profiles.
- `HeuristicStrengthStandardsProvider`: first-pass provider with low/moderate confidence.
- `UpperLowerStrengthBalanceService`: calculates upper/lower, press/pull and squat/hinge balance signals.
- `TrainingNormProfileService`: creates weak profile priors.
- `ProfileContextBuilder`: creates learning/adaptive profile contexts.

## HealthKit Profile Import

`HealthKitProfileImportService` stages available HealthKit profile fields in `HealthKitImportedProfile`.

The flow is:

1. User explicitly requests import.
2. App requests only profile read permissions.
3. Available fields are fetched.
4. Missing fields are listed.
5. User confirms, edits or ignores each field.
6. Confirmed fields update `UserProfile`.

Bodyweight auto-sync remains off until the user opts in.

## UI

`ProfileSetupViewModel` owns setup state and maps profile/import state into SwiftUI. Views are presentation-only and contain no normalization logic.

Profile Settings reuses `ProfileSetupFlowView` with an initial profile and injected importer. This keeps first setup and later edits on the same privacy and validation path.

## Integration

`ProfileLearningContext` is attached to learning feature snapshots. `AdaptiveProfileContext` exposes strength balance and bodyweight context to adaptive scoring. Both are optional and low-confidence when profile data is sparse.
