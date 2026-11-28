# IN PROGRESS — NEWTJ DEV TOOLKIT Phase 1–6

- Work ID: DEVTOOLKIT-2026-11-29
- Started: 2026-11-29
- Branch: `devtoolkit/phase1-6-20261129`
- Base: `main` at the latest verified repository source
- Status: IN PROGRESS

## Requested outcome
Build a read-only development toolkit covering Code Intelligence, Function Dependency Map, Warp State Inspector, Regression Tests, Build Integrity / Workflow Safety, and consolidated reporting. Align all related repository documentation with one shared development policy.

## Planned files
- `README.md`
- `TODO.md`
- `PLAN_SUMMARY.md`
- `static-check.sh`
- `.github/workflows/devtoolkit-validation.yml` (new read-only CI workflow only)
- `docs/DEV_TOOLKIT.md`
- `tools/devtoolkit/**`

## Out of scope
- Do not modify `main.lua`, gameplay commands, UI, attack timing, farm behavior, MM2, FPS, or runtime features.
- Do not modify existing GitHub Actions workflow files in this pass; several currently have write permissions and push commands that require a separate approved safety migration. A new DEV TOOLKIT validation workflow may be added only with contents: read and no write/push steps.
- Do not add third-party Python dependencies.

## Preservation rules
- Use existing repository tools before adding equivalents.
- Keep analyzers read-only; do not auto-fix source.
- Treat heuristic matches as review candidates, not confirmed defects.
- Keep the work record until implementation and validation are complete. Remove it only after all planned checks pass; otherwise keep it and update remaining work.

- CI exposed an outdated TargetService assertion in the legacy static-check; adjusted the checker to the current main.lua API and kept missing direct STOP ALL target cleanup as a visible warning instead of silently suppressing it.

## Validation plan
- Python compile checks for all new modules.
- DEV TOOLKIT unit tests.
- CLI smoke tests for scan, map, warp, integrity, and full report.
- Existing `static-check.sh` regression checks plus the toolkit self-test.
- Verify the final diff does not include `main.lua` or existing workflow files.
