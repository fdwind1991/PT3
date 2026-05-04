# Getting Started

1. Read `AGENTS.md`.
2. Read `docs/project/product-vision.md`.
3. Run `git status`.
4. Build the Swift package:

```sh
swift build
```

5. Run focused tests for the area you are changing.

For Supabase sync work:

```sh
swift test --filter SupabaseSyncKitTests
```

This includes durable SwiftData sync persistence tests for queue items, remote mappings, batch runs, retry state, recovery and orchestrator behavior.

Live Supabase smoke tests are skipped by default. To run them, source ignored local env values first:

```sh
set -a
source .env.local
set +a
swift test --filter SupabaseLiveSmokeTests
```

Live smoke tests require `SUPABASE_ENABLE_SYNC=true`, `PT3_ENABLE_LIVE_SUPABASE_TESTS=true`, Supabase URL/key config and test-user credentials. A `404` from a PT3 table means migrations are not yet applied to the configured remote project and must not be counted as RLS success. `invalid_credentials` means the configured test users cannot sign in yet; authenticated RLS and workout sync remain unproven until valid confirmed test users are available.

Production workout batch smoke tests are separate and require the deployed `sync-workout-batch` function:

```sh
set -a
source .env.local
set +a
PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true swift test --filter ProductionWorkoutSyncLiveTests
```

6. Run the current SwiftUI app shell on macOS for local preview:

```sh
scripts/run-mac-preview.sh
```

The preview runner opens the Today-first PT 3.0 shell with the floating capsule navigation. It is the current way to visually inspect the UI until a real iOS app target exists.

7. Build the native iOS simulator app:

```sh
xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -destination 'platform=iOS Simulator,name=iPhone 17' build
```

8. Build the native watchOS simulator app:

```sh
xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build
```

Use `xcrun simctl list devices available` and substitute simulator names when those exact devices are not installed.

The iOS app uses bundle id `com.pt3.preview`. The watchOS scheme builds a native host target named `PT3WatchAppHost` with bundle id `com.pt3.preview.watchkitapp`; the host wraps the existing SwiftPM module `PT3WatchApp` to avoid duplicate source trees and Xcode build-product name collisions.

## Optional Supabase Backend

Supabase is optional for local development. Copy `Config/Supabase.xcconfig.example` to an ignored local config only when testing remote sync. The package and app must build and run without Supabase config.

Backend setup is documented in `docs/development/supabase-setup.md`; secret handling is documented in `docs/development/secrets-and-env.md`.

Durable sync persistence is documented in `docs/architecture/sync-persistence.md`. Runtime wiring is documented in `docs/architecture/auth-sync-runtime.md`; safe status snapshots are documented in `docs/architecture/sync-observability.md`. Background scheduling is documented in `docs/architecture/background-sync-scheduling.md`; iOS background tasks are best effort and foreground launch/resume recovery remains required.

## Remote Git

Before pushing, confirm the remote URL is the intended private repository and does not contain tokens:

```sh
git remote -v
```

If no remote exists, add one explicitly:

```sh
git remote add origin <private-repo-url>
git push -u origin main
```
