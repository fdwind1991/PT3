# Change Log

Use this log for implementation-level notes that are too detailed for `CHANGELOG.md`.

| Date | Area | Change | Tests | Notes |
|------|------|--------|-------|-------|
| 2026-05-04 | Strong import UI | Added Settings > Data Strong CSV workflow with automatic exercise mapping preview and explicit local import apply. | `swift test --filter StrongImportKitTests`; `swift test --filter StrongImportSettingsViewModelTests`; `swift test`; `xcodebuild ... PT3iOSApp ... build`; simulator install/launch/screenshot | Applies only new imported sessions to local app state, skips duplicate session IDs and keeps ambiguous exercise mappings review-required. |
| 2026-05-04 | Strong import | Added `StrongImportKit` for reviewable Strong CSV migration previews into imported workout sessions. | `swift build`; `swift test --filter StrongImportKitTests`; `swift test` | Importer does not persist, sync, overwrite data or infer unavailable RIR/rest/tempo fields. |
