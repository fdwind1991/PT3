# Module Map

| Module | Responsibility | Should Not Own |
|--------|----------------|----------------|
| `PT3Core` | Core models, workout logging, sync contracts | UI presentation |
| `PT3AppUI` | SwiftUI design system, Today/Train/Insights shell, onboarding, exercise library, recommendation/cardio details and UI state mapping | Domain formulas |
| `PT3HealthKitIntegration` | HealthKit read/write adapters | Coaching decisions |
| `PT3WatchApp` | Compact watch summary, workout logging, rest timer, cardio prescription and connectivity | Long-form analytics |
| `HypertrophyScienceKit` | Hypertrophy science engines | UI, persistence |
| `ExerciseBiomechanicsSeedKit` | Seed data import, validation, quality reports | User-specific response |
| `AdaptiveTrainingOS` | Daily scheduling, cardio and response decisions | View layout |
| `PT3TestingSupport` | Fixtures and mocks | Production logic |

Business logic should live in services, repositories and domain models. SwiftUI views should compose state and actions only.

## UI Boundaries

- ViewModels map domain data into `DailyCoachUIState`, `WorkoutUIState`, `InsightUIState`, `RecommendationDetailUIState` and `CardioPrescriptionUIState`.
- Design tokens live in `Sources/PT3AppUI/DesignSystem`.
- The macOS preview runner hosts the same SwiftUI shell but is not a product module.
