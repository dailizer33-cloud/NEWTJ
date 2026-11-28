# NEWTJ — Unified Work Plan

แผนหลัก: NEWTJ DEV TOOLKIT Phase 1–6  
สถานะ: Baseline v0.1.0 implemented on development branch; review and expansion remain.

## Current repository rules

- [x] main.lua บน main เป็น Runtime Source of Truth
- [x] ใช้เครื่องมือที่มีใน repo ก่อนสร้างเครื่องมือซ้ำ
- [x] กำหนด docs/IN_PROGRESS.md ก่อนเริ่มแก้ repo
- [x] ลบบันทึกงานค้างเมื่อทำครบและตรวจสอบผ่านเท่านั้น
- [x] หากงานไม่เสร็จหรือยังตรวจไม่ครบ ให้คงบันทึกพร้อมสถานะและงานที่เหลือ
- [x] แยก DEV TOOLKIT ออกจาก runtime script
- [ ] แยกตรวจและปรับ Workflow ที่มี write permission / push-to-main ในงานที่ได้รับอนุมัติโดยเฉพาะ

## Phase 1 — Code Intelligence

Baseline: Implemented

- [x] Inventory common Lua function declarations
- [x] Count bytes, lines, function declarations, _G writes, Remote calls, event connections, pcall, and CFrame writes
- [x] Report duplicate function names as informational review candidates
- [x] Check declared atk_cd / BiteCooldown against 0.25-second baseline
- [x] Keep Luau parser/type analysis delegated to optional luau-analyze
- [ ] Improve scope-aware declaration resolution and Luau syntax coverage

## Phase 2 — Function Dependency Map

Baseline: Implemented

- [x] Build approximate direct-call edges from function inventory
- [x] Export JSON and Graphviz DOT
- [x] Include heuristic limitation in output
- [x] Track common table-method declarations and self:Method() candidates
- [ ] Add callback/table-dispatch and _G dependency resolution
- [ ] Add categorized command map (UI → callback → State → Owner → Cleanup)

## Phase 3 — Warp State Inspector

Baseline: Implemented

- [x] Locate movement CFrame write sites
- [x] Detect candidate unchecked platform helper dereferences
- [x] Identify explicit queue abstraction versus MovementController transition gate
- [ ] Expand queue/lock/rollback and stale-target checks
- [ ] Add manual review matrix for Player Warp, Monster Warp, Death Note, WALK, Respawn and STOP ALL
- [ ] Validate safe-ground behavior with live Delta test evidence
- [x] Add an inspector finding when STOP ALL does not explicitly clear TargetService state
- [ ] Review and resolve the TargetService STOP ALL lifecycle finding in a separate approved gameplay change

## Phase 4 — Automated Regression Tests

Baseline: Implemented

- [x] Add standard-library unit tests for scanner and inspectors
- [x] Run toolkit self-tests from static-check.sh
- [ ] Add more fixture tests for state reset, owner handoff, duplicate execution and queue cancellation
- [ ] Keep live-game regression checklist separate from static tests

## Phase 5 — Build Integrity and Workflow Safety

Baseline: Implemented

- [x] Record source size and SHA-256
- [x] Compare Source and Build by SHA-256 when a build path is supplied
- [x] Scan GitHub workflow YAML for write permissions and direct push-to-main patterns
- [ ] Perform separately approved remediation of risky workflows
- [ ] Add provenance manifest for generated build artifacts

## Phase 6 — Unified Report and CLI

Baseline: Implemented

- [x] Add scan, map, warp, integrity, all and self-test CLI commands
- [x] Support JSON and Markdown output
- [x] Reuse existing tools/perf_check.py in full report
- [ ] Add baseline comparison and trend report
- [ ] Add concise prioritized remediation summary

## Preservation / regression gates

Before changing gameplay files, verify at minimum:

- [ ] atk_cd and SkillHybrid.BiteCooldown remain 0.25 seconds unless explicitly requested otherwise
- [ ] Existing button labels, UI layout, command names and toggle behavior remain unchanged unless explicitly requested
- [ ] Player Warp and Monster Warp ownership/transition remains exclusive
- [ ] TargetService reset and STOP ALL ordering remain valid
- [ ] No unrelated changes to Farm, MM2, ESP or FPS
- [ ] Execute twice, STOP ALL, target switch/removal, Respawn and cleanup are checked on Delta when runtime behavior is affected

## Commands

    python3 -m tools.devtoolkit self-test
    python3 -m tools.devtoolkit all --root . --source main.lua --format markdown
    bash static-check.sh main.lua

## Status meaning

- IMPLEMENTED: baseline feature exists and local checks pass.
- PLANNED: enhancement not yet implemented.
- IN PROGRESS: work has started and docs/IN_PROGRESS.md must remain.
- BLOCKED: work cannot safely continue; keep the record and explain why.
