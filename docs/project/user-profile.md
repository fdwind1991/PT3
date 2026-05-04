# User Profile

PT 3.0 uses profile data to interpret training context, not to stereotype programming.

## Optional Fields

- Display name / preferred name
- Gender identity
- Biological sex for training context
- Training-norm sex
- Birth year / age band
- Body mass
- Height
- Body fat and lean mass
- Training experience
- Goal
- Equipment and injury constraints
- Optional strength baseline

Incomplete profiles are valid. Missing fields reduce confidence and keep defaults conservative.

## Terminology

- `genderIdentity`: optional display/profile value. It is not used for strength standards.
- `biologicalSexForTraining`: optional physiology/training context. It can come from manual entry, HealthKit or user confirmation.
- `trainingNormSex`: `male`, `female` or `unspecified`. It is used only for strength-normalization heuristics when the user chooses to provide it.

## Rules

- Profile data never creates an automatic man/woman split.
- Profile data never decides how hard someone is allowed to train.
- Raw load, reps and e1RM remain unchanged by training-norm context.
- Training-norm context may change normalized strength score.
- User training history supersedes broad profile priors over time.

## Current App Flow

- Settings exposes `Profiel en trainingsnormen`.
- Profile Settings can reopen the setup flow for later edits.
- HealthKit profile import is a button action, not an app-launch prompt.
- Imported fields remain staged until the user confirms them.
- Saving a profile keeps `healthKitProfileSyncEnabled` and `bodyMassAutoSyncEnabled` off by default.
