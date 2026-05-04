# Data Quality Engine

The data quality engine validates synced rows after they reach Supabase. It protects analytics from malformed or suspicious inputs without blocking local workout logging.

## MVP Checks

Workout sessions:

- Missing `started_at`.
- `ended_at` before `started_at`.
- Duration over five hours.
- Session without exercises.
- Duplicate `client_generated_id`.

Workout exercises:

- Missing `exercise_id`.
- Negative `exercise_order`.
- Missing session reference.

Workout sets:

- Negative reps or load.
- Reps over 100.
- Load over 1000 kg.
- RIR/RPE outside 0...10.
- Duplicate set number within an exercise.
- Missing exercise reference.
- Extreme estimated 1RM jumps.
- Pain score over 7.

Body metrics:

- Body mass outside 30...250 kg.
- Height outside 120...230 cm.
- Body mass jump over 5 kg within 24 hours.

Recovery metrics:

- HRV/RHR outside review ranges.
- Sleep duration over 900 minutes.
- HealthKit-derived row without `cloud_sync_allowed = true`.

## Severity

- `blocking`: row should not be trusted for analytics until reviewed.
- `warning`: row can exist but should lower confidence or prompt review.
- `info`: non-blocking context.

The engine writes `data_quality_reports` and `data_quality_issues` with RLS scoped to the authenticated user.
