# Environment Setup

Recommended:

- macOS with current Xcode
- Swift toolchain compatible with the package
- iOS and watchOS simulators when app targets are initialized

Current repository state:

- Swift Package Manager package exists.
- `PT3.xcodeproj` exists with shared schemes `PT3iOSApp` and `PT3WatchApp`.
- `PT3iOSApp` builds the iOS simulator app with placeholder bundle id `com.pt3.preview`.
- `PT3WatchApp` builds the watchOS simulator host target `PT3WatchAppHost` with placeholder bundle id `com.pt3.preview.watchkitapp`.
- The watch host imports the existing SwiftPM `PT3WatchApp` module; do not duplicate watch source files into the Xcode project.

Do not commit machine-specific settings, certificates, provisioning profiles or `.env` files.

## Supabase Local Config

Use examples only as templates:

- `.env.example`
- `supabase/.env.example`
- `Config/Supabase.xcconfig.example`

Local values belong in ignored files such as `.env.local`, `Config/Supabase.local.xcconfig` or `supabase/.env.local`. The app reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` or `SUPABASE_ANON_KEY`, and `SUPABASE_ENABLE_SYNC`. If any required value is missing, sync remains disabled and local workout logging still works.

`SUPABASE_ENABLE_SYNC` must be `true` or `false`; quotes and surrounding whitespace are tolerated. The committed Xcode project still compiles without `Config/Supabase.local.xcconfig`, and local config values must not be copied into `project.pbxproj`.

Live backend smoke tests are opt-in. `PT3_ENABLE_LIVE_SUPABASE_TESTS=true` enables Auth/RLS sync smoke, `PT3_ENABLE_LIVE_ANALYSIS_TESTS=true` enables server analysis smoke, and `PT3_ENABLE_LIVE_WORKOUT_BATCH_TESTS=true` enables the production `sync-workout-batch` smoke. These flags belong only in ignored local files, shell environment or GitHub Secrets for manual workflows.

For shell-based live tests, keep `.env.local` in shell-safe assignment form such as `KEY='value'`. Do not use spaces around `=`, multiline values, unclosed quotes or inline comments after secret values.

Never place a service-role key in app config.

For Xcode, copy `Config/Supabase.xcconfig.example` to ignored `Config/Supabase.local.xcconfig` and include it in local build settings only after real signing/configuration is ready. The committed project must continue to compile when that local file is absent.

## Simulator Commands

List installed simulator devices:

```sh
xcrun simctl list devices available
```

Build iOS:

```sh
xcodebuild -project PT3.xcodeproj -scheme PT3iOSApp -destination 'platform=iOS Simulator,name=<available iPhone>' build
```

Install and launch iOS after build:

```sh
xcrun simctl install <iphone-udid> ~/Library/Developer/Xcode/DerivedData/PT3-*/Build/Products/Debug-iphonesimulator/PT3iOSApp.app
xcrun simctl launch <iphone-udid> com.pt3.preview
```

Build watchOS:

```sh
xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -destination 'platform=watchOS Simulator,name=<available watch>' build
```

Install and launch watchOS after build:

```sh
xcrun simctl install <watch-udid> ~/Library/Developer/Xcode/DerivedData/PT3-*/Build/Products/Debug-watchsimulator/PT3WatchAppHost.app
xcrun simctl launch <watch-udid> com.pt3.preview.watchkitapp
```

## Capabilities

HealthKit and WatchConnectivity code paths are present in modules, but production capabilities, Apple team id, provisioning, app groups and workout-processing entitlements are not configured in this placeholder simulator setup. Enable them manually in Xcode when real bundle identifiers and signing are available.

Background sync scheduling code is platform guarded. The iOS target Info.plist contains the permitted task identifiers:

- `com.pt3.sync.refresh`
- `com.pt3.sync.processing`

The current committed target enables app refresh background mode only. Treat `com.pt3.sync.processing` as reserved until production signing/capability review. BackgroundTasks are best effort. The app must still run sync recovery on foreground launch/resume because iOS may delay or skip background execution.
