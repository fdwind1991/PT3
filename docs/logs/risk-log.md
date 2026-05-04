# Risk Log

| ID | Risk | Area | Severity | Probability | Mitigation | Owner | Status |
|----|------|------|----------|-------------|------------|-------|--------|
| RISK-0001 | CODEOWNERS uses placeholder owner | Governance | Medium | High | Replace `@OWNER_PLACEHOLDER` with real team/user | TBD | Open |
| RISK-0002 | Full test suite currently has known failing tests | Testing | Medium | Low | Full `swift test` passed on 2026-05-03; keep full-suite validation before CI enforcement | TBD | Resolved |
| RISK-0003 | Xcode project/scheme not initialized | Build | Medium | Medium | Add scheme-specific CI once project exists | TBD | Open |
| RISK-0004 | System disk is full, causing SwiftPM cache failures | Tooling | Medium | Low | Disk space was sufficient on 2026-05-03 and no cache workaround was needed; monitor before long CI-like local runs | TBD | Monitoring |
| RISK-0005 | Personalized model state is implemented in module types but not yet persisted through SwiftData | Architecture | Medium | Medium | Add repository/persistence boundary when app storage modules are wired | TBD | Open |
| RISK-0006 | Core ML adapter is abstract and fallback-only | ML | Low | High | Keep interpretable models as production path until a real on-device model, schema and validation plan exist | TBD | Open |
