# watchOS Architecture

The Watch app is a compact logging companion.

Primary responsibilities:

- Start recommended sessions
- Log sets quickly
- Adjust reps/load/RIR
- Run rest timers
- Show live heart rate when available
- Start cardio prescriptions
- Give haptic zone/timer feedback
- Capture post-session RPE, soreness and pain prompts

The Watch should support offline logging and sync to iPhone when connectivity returns.

## Current Xcode Setup

The shared scheme `PT3WatchApp` builds the native target `PT3WatchAppHost`. The host exists only to launch the existing SwiftPM module `PT3WatchApp` in the Apple Watch Simulator without duplicating source files.

- Bundle id placeholder: `com.pt3.preview.watchkitapp`
- Companion bundle id placeholder: `com.pt3.preview`
- Entry point: `Apps/PT3WatchApp/PT3WatchAppEntry.swift`
- Build command: `xcodebuild -project PT3.xcodeproj -scheme PT3WatchApp -destination 'platform=watchOS Simulator,name=<available watch>' build`

HealthKit workout capabilities, production signing and real WatchConnectivity flows are intentionally not forced in this scaffold.
