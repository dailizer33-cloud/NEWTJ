# Safe Zone / Dungeon Guard — Test Workspace

> TEST ONLY. This folder is isolated from the production menu. Nothing here is imported by `main.lua`.

## Purpose
- Validate that target selection and movement reject Safe Zones, Dungeon entrances/interiors, and routes that can trap the player.
- Reject loot or monster candidates hidden behind tree, rock, mountain, or other blocking geometry.
- Exclude monster-like images/models mounted on signs, posters, banners, and billboards.

## Planned test modules
- `safe_zone_guard.lua` — forbidden-zone detection and route checks.
- `display_filter.lua` — display/signboard candidate filtering.
- `test_runner.lua` — controlled diagnostics; no automatic farming or attacking.

## Test order
1. Static scan: identify forbidden-zone parts and display containers.
2. Candidate scan: confirm sign/poster images are not treated as monsters.
3. Route checks: test clear ground routes and routes crossing walls, rocks, or forbidden zones.
4. Recovery check: verify a rejected target does not trigger repeated Warp attempts.
5. Delta runtime check: run diagnostics with Auto Farm and Monster Warp disabled.

## Safety constraints
- Do not teleport into a Safe Zone or Dungeon to test rejection.
- Do not enable Auto Farm during initial tests.
- A missing/uncertain zone classification must fail closed (skip the target).
- Do not change attack, Rebirth, Bite, movement controls, or existing menu UI in this test workspace.
- Do not connect these files to the production `main.lua` until tests and review pass and the user separately approves integration.

## Current status
- Workspace scaffold created on `test/safe-zone-dungeon-guard` from `main`.
- No runtime Lua module has been added yet.
- No production file has been modified.