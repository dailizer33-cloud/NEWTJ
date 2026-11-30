# Movement Phase A Progress Log

**Repository:** dailizer33-cloud/NEWTJ  
**Date Started:** 2026-11-30  
**Last Updated:** 2026-11-30 16:44  
**Status:** A1–A5 Complete (A4+A5 ที่ commit `ba6b836`) • รอทดสอบใน Delta

---

## Phase A Scope (ความปลอดภัยและเสถียรภาพ)

| งาน | รายละเอียด | สถานะ |
|-----|------------|--------|
| **A1** | ปรับค่าคงที่หลัก (WalkSpeed 70–80, FAR_HOP 46, MAX_HOP 34, COOLDOWN 0.028) | ✅ เสร็จ |
| **A2** | เพิ่ม Velocity Clamp (`clampMonsterVelocity`) | ✅ เสร็จ |
| **A3** | เพิ่มระบบ Deceleration (ใกล้เป้าหมาย < 12 studs) | ✅ เสร็จ |
| **A4** | ปรับปรุง Safe Stop (full cleanup ใน `MonsterMove:Stop`) | ✅ เสร็จ |
| **A5** | ปรับปรุง CharacterAdded Handling (เคลียร์ cache เมื่อตัวละครเกิดใหม่) | ✅ เสร็จ |

---

## Patch Files

| ไฟล์ | ครอบคลุม | สถานะ |
|------|----------|--------|
| `patches/phase_a_movement.diff` | A1 – A3 | ใช้แล้ว |
| `patches/phase_a45_safe_stop.diff` | A4 + A5 | ใช้แล้ว (สร้างใหม่ให้เลขบรรทัดถูกต้อง) |

---

## วิธี apply A4 + A5

```bash
git pull
git apply patches/phase_a45_safe_stop.diff
git add main.lua
git commit -m "Apply Phase A4+A5: Safe Stop + CharacterAdded cache clear"
git push
```

หาก `git apply` ไม่สำเร็จ (เพราะ line number ประมาณ) ให้ค้นหาใน `main.lua`:

1. `function MonsterMove:Stop()` → เพิ่มโค้ด cleanup หลัง `monsterLastMoveAt = 0`
2. ส่วน `CharacterAdded` ที่เรียก `stopMonsterWarp(false)` → เพิ่มการเคลียร์ cache

รายละเอียดโค้ดอยู่ใน `patches/phase_a45_safe_stop.diff`

---

## บันทึกการทำงาน

- 2026-11-30: วิเคราะห์ movement ปัจจุบัน + จัดลำดับงาน
- 2026-11-30: ผู้ใช้กำหนด WalkSpeed 70–80 และยืนยัน apply
- 2026-11-30: สร้างและ apply patch A1–A3 สำเร็จ
- 2026-11-30: สร้าง patch A4+A5 เรียบร้อย รอผู้ใช้ apply
- 2026-11-30: patch เดิมเลขบรรทัดผิด จึงสร้างใหม่และ apply A4+A5 ขึ้น `main` ที่ `ba6b836` (ผ่าน luau-compile + static-check)
  - A4 สั่ง `StopWalk` เฉพาะเมื่อ MONSTER เป็นเจ้าของการเคลื่อนที่หรือไม่มีเจ้าของ เพื่อไม่ไปหยุด Player WARP

---

*ขั้นต่อไป: ทดสอบ STOP, respawn และ resume MONSTER ใน Delta*
