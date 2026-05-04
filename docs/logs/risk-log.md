# Risk Log

| ID | Risk | Area | Severity | Probability | Mitigation | Owner | Status |
|----|------|------|----------|-------------|------------|-------|--------|
| RISK-0001 | CODEOWNERS uses placeholder owner | Governance | Medium | High | Replace `@OWNER_PLACEHOLDER` with real team/user | TBD | Open |
| RISK-0002 | Full test suite currently has known failing tests | Testing | Medium | Low | Full `swift test` passed on 2026-05-03; keep full-suite validation before CI enforcement | TBD | Resolved |
| RISK-0003 | Xcode project/scheme not initialized | Build | Medium | Medium | Add scheme-specific CI once project exists | TBD | Open |
| RISK-0004 | System disk is full, causing SwiftPM cache failures | Tooling | Medium | Low | Disk space was sufficient on 2026-05-03 and no cache workaround was needed; monitor before long CI-like local runs | TBD | Monitoring |
| RISK-0005 | Personalized model state is implemented in module types but not yet persisted through SwiftData | Architecture | Medium | Medium | Add repository/persistence boundary when app storage modules are wired | TBD | Open |
| RISK-0006 | Core ML adapter is abstract and fallback-only | ML | Low | High | Keep interpretable models as production path until a real on-device model, schema and validation plan exist | TBD | Open |
| RISK-0007 | Strength standards are heuristic, not validated percentile tables | Science | Medium | Medium | Keep confidence low/moderate, avoid exact percentile claims and document limitations | TBD | Open |
| RISK-0008 | Profile setup data is not yet persisted through SwiftData | Persistence | Medium | Medium | Wire profile repository after local persistence boundary is finalized | TBD | Open |
| RISK-0009 | Supabase batch Edge Function is scaffolded but not transactional yet | Sync | Medium | Medium | Production `sync-workout-batch` function and `pt3_sync_workout_batch` RPC are deployed and live-smoke tested | TBD | Resolved |
| RISK-0010 | Supabase Auth test credentials are present locally but rejected by the remote project | Sync | Medium | Low | `SupabaseLiveSmokeTests` passed on 2026-05-04 with normal Auth users; keep credentials ignored and rotate if exposed | TBD | Resolved |
| RISK-0011 | Sync queue has protocol and file-backed repository but is not yet fully wired into SwiftData app persistence lifecycle | Persistence | Medium | Medium | `WorkoutLoggingService` now emits observer events; next step is app-environment/SwiftData repository injection | TBD | Partially mitigated |
| RISK-0012 | Supabase CLI is installed, but the repository is not linked to a remote project | Sync | Medium | Low | Repository linked to project `ohchhaebwiqoxqnsvfvp`; monitor if project ref changes | TBD | Resolved |
| RISK-0013 | Local Supabase/Docker stack did not complete startup during validation | Tooling | Medium | Medium | Retry after Docker health is confirmed, or validate migrations against linked remote project | TBD | Open |
| RISK-0014 | Live Auth/RLS/workout sync tests require valid confirmed Supabase Auth test users | Sync | Medium | Low | `SupabaseLiveSmokeTests` passed on 2026-05-04; keep tests opt-in and never commit credentials | TBD | Resolved |
| RISK-0015 | Remote Supabase endpoint is reachable but PT3 tables return `404` before migrations are pushed | Sync | High | Low | Migrations 000001-000004 now match local/remote and unauthenticated RLS reaches protected tables | TBD | Resolved |
| RISK-0016 | Server analysis Edge Functions are MVP-light and not yet scheduled/admin automated | Backend analysis | Medium | Medium | User-initiated functions are deployed and live-smoke tested; scheduled/admin recompute should get separate operations design | TBD | Open |
| RISK-0017 | Server analytics MVP summaries are exercise-level until full science parity is implemented server-side | Backend analysis | Medium | Medium | Store engine/science versions and confidence; use backend snapshots for audit/recompute support, not as app-side source of truth yet | TBD | Open |
| RISK-0018 | Remote entity mappings are protocol-driven but not yet durably persisted through SwiftData | Sync | Medium | Medium | Keep mapping store injectable and test-backed; add SwiftData mapping repository when app persistence is finalized | TBD | Open |
