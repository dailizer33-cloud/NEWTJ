# NEWTJ Development Plan — DEV TOOLKIT 1–6

## Project baseline

- Repository: dailizer33-cloud/NEWTJ
- Runtime Source of Truth: main.lua on main
- Runtime: Roblox client script for executor/Delta
- Developer tools: Bash + Python 3
- DEV TOOLKIT: v0.1.0, read-only and kept outside main.lua
- Python version: 3.10+. DEV TOOLKIT uses only the standard library; existing requirements.txt dependencies remain for legacy repository utilities.

## Six development phases

| Phase | Goal | Baseline deliverable | Main command |
|---|---|---|---|
| Phase 1 — Code Intelligence | Code Intelligence | Function inventory, source metrics, declaration candidates, baseline constant check | scan |
| Phase 2 — Function Dependency Map | Function Dependency Map | Approximate direct-call graph as JSON / DOT | map |
| Phase 3 — Warp State Inspector | Warp State Inspector | Movement write sites, platform nil-risk candidate, Queue/Transition signals | warp |
| Phase 4 — Automated Regression | Automated Regression | Unit tests and static-check integration | self-test |
| Phase 5 — Build Integrity / Workflow Safety | Build Integrity / Workflow Safety | SHA-256, Source-vs-Build comparison, workflow write/push audit | integrity |
| Phase 6 — Unified Report | Unified Report | Consolidated JSON/Markdown review using existing perf analyzer | all |

## Delivered baseline

- Static analysis only; it does not run game code or mutate main.lua.
- Existing static-check.sh and tools/perf_check.py are reused rather than duplicated.
- Heuristic findings include file and line context and require human review.
- The CLI uses Python standard library and adds no new package dependency.
- Toolkit self-tests are part of static-check.sh.

## Development protocol for every repository change

1. Create docs/IN_PROGRESS.md before editing, including work ID, branch/base, target files, exclusions, preservation rules, plan, and validation checklist.
2. Prefer existing repo tools before implementing a new tool.
3. Make changes only within the declared scope and inspect the full diff.
4. Delete the work record only after all planned work and validation are complete.
5. If any task remains incomplete or unverified, keep the record and update it to IN PROGRESS or BLOCKED with remaining actions.

Use a dedicated branch. Do not modify main.lua, unrelated game commands, UI or configuration values during tooling work. Do not run repository-writing workflows or push to main without explicit approval.

## Commands

    python3 -m tools.devtoolkit scan main.lua
    python3 -m tools.devtoolkit scan main.lua --with-perf
    python3 -m tools.devtoolkit map main.lua --format dot
    python3 -m tools.devtoolkit warp main.lua
    python3 -m tools.devtoolkit integrity . --source main.lua
    python3 -m tools.devtoolkit all --root . --source main.lua --format markdown
    python3 -m tools.devtoolkit self-test
    bash static-check.sh main.lua

## Current baseline finding

The Warp Inspector now flags that the current STOP ALL path does not directly call `TargetService:Clear()`, `Reset()` or `Unlock()`, even though it resets the DNWarp flag and stops Owners/MovementController. This remains a review warning; gameplay code was intentionally left unchanged in the DEV TOOLKIT branch and requires a separate approved fix plus live Delta regression evidence.

## Limitations and next steps

Dependency analysis is heuristic and does not fully resolve dynamic dispatch, callbacks, executor globals or table-based command routing. Warp inspection cannot prove safe ground contact or runtime ownership. The next increments should improve scope-aware parsing, cross-table call mapping, queue/lock/rollback coverage, regression fixtures and baseline trend reporting.

GitHub workflow remediation is a separate task: the current repository includes workflows with write permissions and direct push patterns. Their triggers, path filters, branch scopes and write operations must be reviewed before any workflow modification.

See docs/DEV_TOOLKIT.md for phase details and acceptance criteria.
