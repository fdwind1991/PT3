# Git Workflow

- Never work directly on `main` unless explicitly instructed.
- Create a feature branch for every coherent task.
- Keep commits small and reviewable.
- Update tests for business logic.
- Update docs for behavior, model, architecture, privacy or science changes.
- Keep `CHANGELOG.md` current for user-visible or governance changes.
- Do not commit secrets or HealthKit exports.
- Do not force push unless explicitly approved.
- Do not rewrite history.
- Do not push to a remote until `git remote -v` has been checked and the URL is confirmed to be the intended private repository.
- Never place tokens or credentials in remote URLs; use credential helpers or SSH.

## PR Review Checklist

- Summary is clear.
- Tests are listed.
- Documentation is updated.
- Privacy and HealthKit impacts are stated.
- Sync impacts are stated.
- Science-rule impacts are stated.
- ADR is linked if architecture changed.
