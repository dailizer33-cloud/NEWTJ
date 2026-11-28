# NEWTJ DEV TOOLKIT — Development Policy and Roadmap

Version: 0.1.0  
Mode: Read-only review tools  
Runtime Source of Truth: main.lua on branch main, unless the repository owner explicitly changes it.

## Goal

Minimum Python version: **3.10+**. DEV TOOLKIT uses the Python standard library and adds no third-party package requirement.

Provide one repeatable workflow for examining NEWTJ before any source edit. The toolkit is a developer-side toolset; it is not injected into Roblox, is not loaded by Delta, and must not change game behavior. Analyzers are static heuristics. Uncertain matches must be labelled as review candidates, not confirmed defects.

## Repository-wide change protocol

1. Before editing, create docs/IN_PROGRESS.md and record the work ID, date, branch/base commit, requested outcome, target files, out-of-scope files, preservation rules, plan, and validation criteria.
2. Make changes only within the recorded scope. Reuse tools already present in the repository before creating a replacement or duplicate tool.
3. Run the relevant checks and review the complete diff. Verify unrelated files, commands, UI, configuration values, and runtime behavior were not changed.
4. Delete docs/IN_PROGRESS.md only when every item in that work record is complete and the planned checks pass.
5. If work is incomplete, blocked, or not fully verified, keep docs/IN_PROGRESS.md, change its status to IN PROGRESS or BLOCKED, and list remaining work and reasons.

A work record is not a general TODO list. It represents the currently active change. Never delete it merely to make the repository appear clean.

### Approval and branch safety

- Work on a dedicated branch; do not edit main directly.
- Review the complete diff before merge.
- Do not run a workflow that writes to the repository or pushes to main without explicit approval.
- Audit workflow triggers, branch filters, permissions, and push commands before changing workflow files.
- Do not commit unrelated cleanup alongside a requested feature.
- Keep main.lua as the runtime Source of Truth. Developer tools must remain outside the runtime file.

## Existing tools to reuse

| Tool | Current responsibility | DEV TOOLKIT integration |
|---|---|---|
| static-check.sh | Existing MM2/ESP/TargetService structural guards and optional luau-analyze | Remains the structural gate and runs toolkit self-tests |
| tools/perf_check.py | Static performance and hot-loop audit | Reused by all and optionally scan --with-perf |
| luau-analyze | Luau parser/type analysis when installed | Remains optional; executor globals may need manual interpretation |
| .github/workflows/static-check.yml | CI structural validation | Remains existing CI validation gate |
| Git / GitHub compare | Branch, diff, and source identity | Required before merge or release |

The toolkit uses Python standard library only. Do not add packages to requirements.txt unless an implemented feature requires them and the dependency is approved.

## Phase 1 — Code Intelligence

Baseline delivered: tools/devtoolkit/core.py and the scan command.

- Inventory common Lua function declarations.
- Count source bytes/lines, global writes, Remote calls, event connections, protected calls, and CFrame writes.
- Report repeated function names as informational candidates. Same-name functions can be valid in different scopes; never auto-delete them.
- Check declared atk_cd and BiteCooldown values against the 0.25-second baseline where declarations exist.
- Keep luau-analyze as the parser/type-analysis authority when installed; the toolkit heuristic is not a substitute for a Luau parser.

Acceptance: scanner tests pass; comments and strings do not create fake declarations; findings identify file and line.

## Phase 2 — Function Dependency Map

Baseline delivered: dependency_map() and the map command.

- List detected function declarations.
- Infer direct function-call edges and export JSON or Graphviz DOT.
- Include table-method declarations and common self:Method() call candidates.
- Provide an approximate command navigation map.

Limitations: dynamic dispatch, executor globals, callbacks stored in tables, and indirect calls may not be represented. Treat this graph as a navigation aid, not a complete call graph.

Acceptance: fixture tests verify direct calls and method calls; output states its heuristic limitation.

## Phase 3 — Warp State Inspector

Baseline delivered: inspect_warp() and the warp command.

- Highlight Movement/Target/Platform write sites.
- Detect candidate cases where a platform helper may return nil before .CFrame is accessed.
- Detect whether an explicit Warp Queue abstraction is visible and report the existing MovementController transition gate.
- Produce review candidates for owner handoff and platform safety.

Limitations: static analysis cannot prove a platform is safe, that a Raycast hits walkable ground, or that runtime ownership is correct. Those require source review and live Delta regression tests.

Acceptance: fixture tests catch the nil-platform pattern and never trigger an automatic code edit.

### Current source review note

The current `main.lua` baseline clears `states.DNWarp`, stops registered Owners and force-clears MovementController during STOP ALL, but the STOP ALL body does not directly call `TargetService:Clear()`, `Reset()` or `Unlock()`. The Warp Inspector reports this as `STOP_ALL_TARGET_STATE_NOT_EXPLICITLY_CLEARED` for human review. This DEV TOOLKIT task does not change gameplay code; handle any TargetService lifecycle fix as a separate approved task with live Delta regression tests.

## Phase 4 — Automated Regression Tests

Baseline delivered: tools/devtoolkit/tests and the self-test command.

- Unit tests cover comment/string stripping, function inventory, Remote counting, duplicate candidates, dependency edges, platform nil-risk detection, and workflow permission detection.
- static-check.sh runs DEV TOOLKIT self-tests after existing structural checks.
- Keep live-game tests separate: execute twice, STOP ALL, target switching/removal, Warp/Monster Warp handoff, Respawn, and resource cleanup.

Limitations: local tests do not emulate Roblox physics, network ownership, executor APIs, or server remotes.

Acceptance: python3 -m tools.devtoolkit self-test and bash static-check.sh main.lua pass in a repository checkout with Python 3 available.

## Phase 5 — Build Integrity and Workflow Safety

Baseline delivered: integrity command and workflow scanner.

- Record source size and SHA-256.
- Optionally compare a build file to source and report whether bytes match.
- Inspect .github/workflows/*.yml and *.yaml for repository write permissions and direct pushes to main.
- Report risky automation without modifying workflow files.

Important repository risk: some existing workflows have contents: write and push commands. Review each trigger, path filter, branch scope, and destination before editing workflow files. A workflow that can push to main must be handled in a separate approved task.

Acceptance: tests detect a synthetic workflow with write permission and git push ... main; integrity reports hashes and workflow findings.

## Phase 6 — Unified Report and CLI

Baseline delivered: python3 -m tools.devtoolkit.

Commands:

    python3 -m tools.devtoolkit scan main.lua
    python3 -m tools.devtoolkit scan main.lua --with-perf
    python3 -m tools.devtoolkit map main.lua --format dot
    python3 -m tools.devtoolkit warp main.lua
    python3 -m tools.devtoolkit integrity . --source main.lua
    python3 -m tools.devtoolkit all --root . --source main.lua --format markdown
    python3 -m tools.devtoolkit self-test

- all combines Code Intelligence, Dependency Map counts, Warp findings, the existing performance checker, and workflow/build integrity findings.
- JSON is available for machine processing; Markdown is the default full report.
- Reports can be saved with --output PATH.

Acceptance: all commands run, self-tests pass, and the tools never write to Lua source.

## Finding severity

| Severity | Meaning |
|---|---|
| high | Strong repository/automation risk requiring human review |
| warning | Plausible defect or configuration drift requiring verification |
| info | Navigation signal, candidate, or check reminder |

No finding authorizes an automatic fix. Confirm the relevant source context first.

## Out of scope

- Editing gameplay commands, attack timing, Farm, MM2, ESP, FPS, UI, TargetService, MovementController, or main.lua.
- Runtime monitoring or GUI overlays inside Delta.
- Automatic patch application, auto-commit, auto-push, or automated merge.
- Claiming that static findings prove a Roblox runtime failure.

## Release checklist

- [ ] python3 -m tools.devtoolkit self-test
- [ ] bash static-check.sh main.lua
- [ ] Run python3 -m tools.devtoolkit all --root . --source main.lua
- [ ] Inspect all high and warning findings manually.
- [ ] Review git diff --check and git diff --stat.
- [ ] Confirm main.lua and unrelated files are unchanged.
- [ ] Confirm no unfinished docs/IN_PROGRESS.md record remains before closing the task.
