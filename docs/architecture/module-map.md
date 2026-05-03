# Module Map

| Module | Responsibility | Should Not Own |
|--------|----------------|----------------|
| `PT3Core` | Core models, workout logging, sync contracts | UI presentation |
| `PT3AppUI` | SwiftUI screens and app shell | Domain formulas |
| `PT3HealthKitIntegration` | HealthKit read/write adapters | Coaching decisions |
| `PT3WatchApp` | Watch logging and connectivity | Long-form analytics |
| `HypertrophyScienceKit` | Hypertrophy science engines | UI, persistence |
| `ExerciseBiomechanicsSeedKit` | Seed data import, validation, quality reports | User-specific response |
| `AdaptiveTrainingOS` | Daily scheduling, cardio and response decisions | View layout |
| `PT3TestingSupport` | Fixtures and mocks | Production logic |

Business logic should live in services, repositories and domain models. SwiftUI views should compose state and actions only.

