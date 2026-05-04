# HealthKit Architecture

HealthKit integration is privacy-first and permission scoped.

Read permissions may include heart rate, HRV SDNN, resting heart rate, walking heart rate average, VO2max, workouts, active energy, steps, walking/running distance, sleep and heart rate recovery where available.

Write permissions are optional and should be requested only when the user enables workout writing.

HealthKit data feeds recovery readiness, cardio conditioning and work capacity. It must not be used as a single-source decision maker.

## Profile Import

Profile import is a separate, explicit user action. `HealthKitProfileImportService` can request/read:

- biological sex
- date of birth / birth year
- height
- latest body mass
- latest lean body mass
- latest body fat percentage

Imported profile data is staged in `HealthKitImportedProfile` and must be reviewed before it updates `UserProfile`. Missing fields are normal and must not crash setup. Bodyweight auto-sync is off by default and can only be enabled by explicit user consent.

The app must not request profile read authorization at launch. Permission prompts belong in onboarding/settings actions with clear copy.

The profile setup flow receives a `HealthKitProfileImporting` service from the app environment. iOS can use the concrete `HealthKitProfileImportService`; previews, non-HealthKit platforms and missing-capability builds use an unavailable importer that keeps manual setup available and avoids permission prompts.

## Current App Target Status

The iOS and watchOS simulator targets compile without prompting for HealthKit authorization at launch. HealthKit capabilities and entitlements are not enabled in the placeholder Xcode project because real bundle identifiers, team signing and consent flows are still pending.

When production signing is available, enable only the required HealthKit capabilities on the relevant app targets and keep permission prompts behind explicit onboarding/settings actions.

## Cloud Sync Boundary

HealthKit-derived data remains local unless the user explicitly enables HealthKit-derived cloud sync. `SupabaseSyncKit` marks recovery payloads with `healthkit_derived` and `cloud_sync_allowed`; consent defaults block those queue items.

Raw HealthKit samples should not be serialized into sync payloads. Only derived, user-reviewable summaries may be queued, and only after the matching consent flag is enabled.
