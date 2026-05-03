# HealthKit Architecture

HealthKit integration is privacy-first and permission scoped.

Read permissions may include heart rate, HRV SDNN, resting heart rate, walking heart rate average, VO2max, workouts, active energy, steps, walking/running distance, sleep and heart rate recovery where available.

Write permissions are optional and should be requested only when the user enables workout writing.

HealthKit data feeds recovery readiness, cardio conditioning and work capacity. It must not be used as a single-source decision maker.

