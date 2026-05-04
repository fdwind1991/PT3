# Decision Log

## DEC-0004 — Supabase sync uses RLS-protected local-first upserts

- Date: 2026-05-04
- Status: Accepted
- Context: PT 3.0 needs cloud sync for workouts, sets, profile data, recommendations and optional personalization state, but workout logging must keep working offline and no service-role key can exist in app code.
- Decision: Add `SupabaseSyncKit` as an optional backend adapter. Local writes create queue items. MVP remote sync uses authenticated Supabase REST upserts protected by RLS. The batch Edge Function is scaffolded only until server-side transaction behavior is tested.
- Alternatives: Make workout logging depend on network; put direct database/service credentials in the app; implement the full Edge Function transaction before local queue semantics are stable.
- Consequences: Logging remains resilient offline. Backend setup is secure-by-default, but a persisted queue repository and real Auth UI still need to be wired before production sync.
- Follow-up: Persist `SyncQueueItem` locally, configure a real Supabase project outside Git and implement tested transactional batch sync only if needed.

## DEC-0003 — Profile context is normalization, not programming

- Date: 2026-05-04
- Status: Accepted
- Context: PT 3.0 needs bodyweight-relative strength, upper/lower balance and early user priors before enough training data exists.
- Decision: Separate identity and normalization fields. `genderIdentity` is display/profile only. `biologicalSexForTraining` is optional context. `trainingNormSex` is optional and used only by strength-normalization providers. Profile priors feed learning/adaptive engines as weak context and cannot hard-code sex-based programming.
- Alternatives: Ignore profile context entirely; use gender/sex as a direct programming selector.
- Consequences: Baseline interpretation improves without stereotyping. More UI and privacy review is required. Heuristic strength standards need clear confidence and documentation.
- Follow-up: Replace heuristic standards with validated datasets only if licensing, evidence quality and privacy review are complete.

## DEC-0002 — Personalized learning is calibration, not authority

- Date: 2026-05-03
- Status: Accepted
- Context: PT 3.0 needs user-specific learning for volume, frequency, exercise response, recovery and cardio without becoming a black-box program generator.
- Decision: Add `PersonalizedLearningKit` as an interpretable local-first layer above evidence rules. Rule engines define safe action candidates; ML calibrates and ranks them; guardrails can block or downgrade any learned action.
- Alternatives: Use only static evidence rules; introduce unrestricted ML-generated programming.
- Consequences: Recommendations remain explainable, reversible and user-reviewable. More model state and tests are required, but unsafe personalization has a clear control point.
- Follow-up: Persist model state through SwiftData once app persistence boundaries are finalized.

## DEC-0001 — Repository governance baseline

- Date: 2026-05-03
- Status: Accepted
- Context: The project needed permanent guidance for Codex behavior, documentation, Git workflow, science assumptions and CI safety.
- Decision: Add root governance files, documentation tree, ADRs, templates, GitHub templates and a safe CI skeleton. Initialize Git because `.git` was missing.
- Alternatives: Keep informal prompt-only governance; postpone docs until app features mature.
- Consequences: Future changes have clearer review, documentation and testing expectations. Initial setup adds many untracked files because this is a newly initialized repository.
- Follow-up: Replace CODEOWNERS placeholder and enable stricter CI tests after baseline tests are green.

## DEC-0001 — Title

- Date:
- Status:
- Context:
- Decision:
- Alternatives:
- Consequences:
- Follow-up:
