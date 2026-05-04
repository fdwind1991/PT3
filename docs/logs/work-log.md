# Work Log

## 2026-05-03

### Summary

- Built the PT 3.0 SwiftUI UI/UX layer around a Today-first premium app shell.
- Added design tokens, reusable components, Today/Train/Insights screens, onboarding, exercise library, recommendation/cardio details and compact watch UI views.
- Added UI state/ViewModel tests and SwiftUI preview fixtures.

### Files changed

- `Sources/PT3AppUI/**`
- `Sources/PT3WatchApp/WatchApp/**`
- `Tests/PT3AppUITests/PT3AppUITests.swift`
- `Package.swift`
- `docs/design/**`
- `docs/architecture/overview.md`
- `docs/architecture/module-map.md`
- `docs/development/getting-started.md`
- `docs/project/product-principles.md`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`

### Tests run

- `swift build`
- `swift test`

### Decisions made

- Kept the real iOS target/scheme pending because the repository is still SwiftPM-first and no Xcode app project exists.
- Used the macOS preview runner for visual smoke testing.
- Kept UI logic as mapping/presentation only; no science, ML or training rules were changed.

### Risks / follow-up

- True iOS/watchOS simulator installation still requires a real Xcode app target and scheme.
- Visual QA is currently via macOS preview runner, not a physical device or iOS simulator.
- No commit was made.

## 2026-05-03

### Summary

- Added a minimal macOS preview runner so the existing SwiftUI shell can be launched locally before the iOS/watchOS Xcode project exists.
- Booted an iPhone 17 simulator, but did not install there because no iOS app bundle/scheme exists yet.

### Files changed

- `Package.swift`
- `Sources/PT3MacPreviewApp/PT3MacPreviewApp.swift`
- `scripts/run-mac-preview.sh`
- `README.md`
- `docs/development/getting-started.md`
- `docs/architecture/overview.md`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`

### Tests run

- `swift build`
- `swift test`
- `xcodebuild -list -json`
- `xcrun simctl list devices available`
- `xcrun simctl boot 77E19D35-A890-4208-862E-0026274AB464`
- `scripts/run-mac-preview.sh`

### Decisions made

- Added only a thin app-shell preview target that hosts `PT3AppContainerView`.
- Kept iOS/watchOS simulator launch blocked until a real Xcode app target/scheme exists.

### Risks / follow-up

- Create a proper iOS/watchOS Xcode project and schemes for true simulator install/run.
- No commit was made.

## 2026-05-03

### Summary

- Stabilized the full SwiftPM repository after PersonalizedLearningKit integration.
- `swift build` and the full `swift test` suite now pass without temporary cache or `TMPDIR` workarounds.

### Files changed

- `Sources/PT3Core/SyncEngine/SyncEngine.swift`
- `Sources/PT3Core/WorkoutLogging/RestTimerService.swift`
- `Sources/HypertrophyScienceKit/MockData/HypertrophyScienceMockData.swift`
- `docs/logs/work-log.md`
- `docs/agents/agent-session-log.md`
- `docs/logs/risk-log.md`

### Tests run

- `swift build`
- `swift test`
- `swift test --filter PT3CoreTests`
- `swift test --filter HypertrophyScienceKitTests`
- `swift test --filter ExerciseBiomechanicsSeedKitTests`
- `swift test --filter AdaptiveTrainingOSTests`
- `swift test --filter PersonalizedLearningKitTests`
- `swift test --filter NeuromuscularFatigueServiceTests`
- Targeted failing-test reruns for rest timer, hypertrophy science fixture cases and sync conflict resolution.

### Decisions made

- Fixed mock fixture intensity/volume so named recovery-limited cases match the current muscle-specific effective stimulus model.
- Kept science thresholds and test expectations unchanged.
- Treated low-fatigue single-primary shoulder work as isolation for rest timer classification.
- Made sync conflict resolution merge workout exercises by stable child id or by same exercise/order when offline clients create different child ids.

### Risks / follow-up

- Existing Swift Sendable warning remains in `PPLABTemplateGenerator`.
- No commit was made.

## 2026-05-03

### Summary

- Built the PersonalizedLearningKit module as local-first, interpretable personalization above evidence guardrails.

### Files changed

- `Package.swift`
- `Sources/PersonalizedLearningKit/**`
- `Tests/PersonalizedLearningKitTests/**`
- Personalized learning architecture/science/development docs

### Tests run

- `swift build`
- `swift test --filter PersonalizedLearningKitTests`

### Decisions made

- ML calibrates safe options but cannot override guardrails.
- Core ML stays optional with interpretable fallback.
- Raw HealthKit samples are excluded from learning logs.

### Risks / follow-up

- Persist model state through SwiftData repositories later.
- Full suite still has pre-existing failures outside this task.
- Local Swift commands need external temp/cache while system disk is full.

## 2026-05-03

### Summary

- Initialized repository governance, documentation skeleton, GitHub templates and CI skeleton.
- Initialized Git because `.git` was missing.

### Files changed

- Root docs/config: `AGENTS.md`, `README.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `CODEOWNERS`, `.gitignore`, `.gitattributes`, `.editorconfig`.
- Documentation: `docs/project`, `docs/architecture`, `docs/science`, `docs/development`, `docs/agents`, `docs/logs`, `docs/adr`, `docs/templates`.
- GitHub: issue templates, PR template and CI skeleton.

### Tests run

- Required governance file existence check.
- `AGENTS.md` length check.
- CI safety check for missing Xcode/scheme references.
- Obvious secret-pattern scan.
- `swift build`.
- No app logic changed.

### Decisions made

- CI uses docs checks and SwiftPM build only; no Xcode scheme is referenced because no Xcode project exists.
- CODEOWNERS uses `@OWNER_PLACEHOLDER` until a real owner/team is known.

### Risks / follow-up

- Full test suite has known pre-existing failures outside this governance task.
- Replace CODEOWNERS placeholder before opening repository collaboration.
- Add Xcode scheme build/test once Xcode project is initialized.

## YYYY-MM-DD

### Summary

-

### Files changed

-

### Tests run

-

### Decisions made

-

### Risks / follow-up

-
