# Screen Map

## Primary Tabs

- `Today`: daily decision, readiness path, primary action, signals, priority muscles, cardio and learning confidence.
- `Train`: recommended workout, alternatives, set logging, rest timer and completion summary.
- `Insights`: weekly overview, muscle analytics, recovery, cardio, progress and personalized learning summaries.

## Secondary Screens

- Exercise Library
- Exercise Detail
- Recommendation Detail
- Cardio Prescription
- Onboarding
- Profile Setup
- Profile Settings
- Settings
- Settings > Data > Strong Import
- Settings > Profile > Edit Profile Setup

## Watch Screens

- Today summary
- Workout logging
- Rest timer
- Cardio prescription
- Post-session prompts

## Profile Setup Flow

- Intro
- Basics
- Gender identity / training-norm sex
- Body metrics
- HealthKit profile import review
- Training experience and goal
- Optional strength baseline
- Review

The same flow is reused from Profile Settings so users can revise training-norm context, body metrics and strength baselines later without creating a separate decision path.

## Current Runtime Status

The SwiftUI shell runs through `PT3MacPreviewApp` for local preview and through thin `PT3iOSApp` / `PT3WatchApp` simulator schemes. Production signing, HealthKit capabilities and watch embedding remain pending.
