# Movement Phase A Progress Log
**Repository:** dailizer33-cloud/NEWTJ  
**Date Started:** 2026-11-30  
**Status:** A1–A3 Complete • A4+A5 Patch Ready

---

## Phase A Scope

- [x] **A1.** ปรับค่าคงที่หลัก (WalkSpeed 70–80, FAR_HOP 46, MAX_HOP 34)
- [x] **A2.** Velocity Clamp
- [x] **A3.** Deceleration
- [ ] **A4.** Safe Stop (full cleanup) — patch พร้อม
- [ ] **A5.** CharacterAdded Handling — patch พร้อม

---

## Patch Files

| Patch | สถานะ |
|-------|--------|
| `patches/phase_a_movement.diff` | A1–A3 (ใช้แล้ว) |
| `patches/phase_a45_safe_stop.diff` | A4 + A5 (รอ apply) |

---

## วิธี apply A4+A5

```bash
git pull
git apply patches/phase_a45_safe_stop.diff
git add main.lua
git commit -m "Apply Phase A4+A5: Safe Stop + CharacterAdded cache clear"
git push
```

**หมายเหตุ:** line numbers ใน .diff เป็นค่าโปรด หาก apply ไม่ติด ให้แก้แต่งโค้ดด้วยมือ (ค้นหา `function MonsterMove:Stop` และ `CharacterAdded` ที่เรียก stopMonsterWarp)

---

*Updated: 2026-11-30 16:38*
