# Monster Window Removal

**Repository:** dailizer33-cloud/NEWTJ  
**Date:** 2026-12-01  
**Scope:** Remove the Monster/NPC window and all automation owned by that window from `main.lua`.

## Removed from main.lua

- Monster/NPC target panel, filter buttons, Orbit, Auto-Dodge and status/HP display
- Workspace model scanning, name/tag/attribute classification, target priority and boss selection
- Monster Warp, follow, soft movement, virtual joystick, platform, collision changes, invisibility and respawn-resume worker
- Monster-window Bite/Move remote firing and the associated repeating skill loop; standalone Rapid Bite remains independent with its own guarded Bite remote
- Monster Warp-Collect, per-orb Collect calls, pending-ID tracking, CollectReject/Gain/Shout listeners
- Panel-owned Claim Playtime, Evolve/Hatch and Rebirth buttons and their local handlers
- Monster menu visibility toggle and quick-visibility root
- Monster movement ownership and resource registration; the shared Walk adapter is retained for Player WARP only, while the unused StopWalk adapter is removed

## Legacy cleanup retained intentionally

The bootstrap contains a one-time compatibility shutdown for `TAYJAY_MONSTER_STOP` and clears old Monster/SkillHybrid globals and persisted `states.MonsterWarp`. The movement controller also clears a stale legacy `MONSTER` owner/platform/position lock. These are cleanup-only references; they do not create or run Monster features.

## Kept unchanged

- Player WARP/WALK, Death Note and TargetService
- Fly, Noclip, Player ESP, MM2, FPS Booster and Server Hop
- Standalone Rapid Bite
- STOP ALL, ResourceManager and unrelated cleanup owners

## Removed re-apply paths

Removed dedicated workflows, scripts, modules, docs and patch fragments that could restore Monster movement, SkillHybrid, boss/event targeting or AntRemotes collection. Historical progress notes remain archived and explicitly marked as non-applicable.

## Validation

- Source-level scan: no active Monster panel, MonsterWarp, AntRemotes, SkillHybrid, Warp-Collect, Evolve/Rebirth panel handlers or Monster movement loop remains in `main.lua`.
- `static-check.sh`: must pass after update.
- Luau compile and Delta runtime: must be checked separately; a static check is not a runtime test.
