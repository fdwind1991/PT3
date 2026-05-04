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
| `SupabaseSyncKit` | Optional Supabase sync queue, consent gates, production workout batch sync, conflict handling and live smoke helpers | SwiftUI views, science rules, service-role operations |
| `PT3TestingSupport` | Fixtures and mocks | Production logic |
| `ServerAnalysisKit` | Backend analysis DTOs, local validators, Edge Function client wrappers and live smoke helpers | UI, training prescription generation, service-role operations |
| `StrongImportKit` | Strong CSV parsing, deterministic exercise-name matching and reviewable imported workout previews | Persistence writes, sync enqueueing, analytics scoring |

Business logic should live in services, repositories and domain models. SwiftUI views should compose state and actions only.

## UI Boundaries

- ViewModels map domain data into `DailyCoachUIState`, `WorkoutUIState`, `InsightUIState`, `RecommendationDetailUIState` and `CardioPrescriptionUIState`.
- Design tokens live in `Sources/PT3AppUI/DesignSystem`.
- The macOS preview runner hosts the same SwiftUI shell but is not a product module.
