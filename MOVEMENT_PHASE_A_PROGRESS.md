# Movement Phase A Progress Log

**Repository:** dailizer33-cloud/NEWTJ  
**Date Started:** 2026-11-30  
**Last Updated:** 2026-11-30 16:44  
**Status:** A1–A5 Complete on test branch • รอ Delta Compile และทดสอบในเกม

---

## Phase A Scope (ความปลอดภัยและเสถียรภาพ)

| งาน | รายละเอียด | สถานะ |
|-----|------------|--------|
| **A1** | ปรับค่าคงที่หลัก (WalkSpeed 70–80, FAR_HOP 46, MAX_HOP 34, COOLDOWN 0.028) | ✅ เสร็จ |
| **A2** | เพิ่ม Velocity Clamp (`clampMonsterVelocity`) | ✅ เสร็จ |
| **A3** | เพิ่มระบบ Deceleration (ใกล้เป้าหมาย < 12 studs) | ✅ เสร็จ |
| **A4** | ปรับปรุง Safe Stop (full cleanup ใน `MonsterMove:Stop`) | ✅ Apply แล้วบน test branch |
| **A5** | ปรับปรุง CharacterAdded Handling (เคลียร์ cache เมื่อตัวละครเกิดใหม่) | ✅ Apply แล้วบน test branch |

---

## Patch Files

| ไฟล์ | ครอบคลุม | สถานะ |
|------|----------|--------|
| `patches/phase_a_movement.diff` | A1 – A3 | ใช้แล้ว |
| `patches/phase_a45_safe_stop.diff` | A4 + A5 | Apply แบบปรับ anchor ตาม Source ปัจจุบันแล้ว |

---

## ผลการ Apply A4 + A5

- Branch: `fix/phase-a45-safe-stop-apply`
- `main.lua`: เพิ่ม A4 Safe Stop และ A5 CharacterAdded cache clear
- ปรับ patch ตามตำแหน่ง anchor จริง เพราะ line numbers ใน diff ไม่ตรงกับ Source ปัจจุบัน
- ยังไม่มีผล Delta Compile หรือ runtime test

## วิธี apply A4 + A5 (คำสั่งเดิมสำหรับการทำซ้ำ)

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
- 2026-11-30: Apply A4+A5 ลง branch `fix/phase-a45-safe-stop-apply`; รอ Delta Compile และทดสอบในเกม

---

*เมื่อ apply A4+A5 เสร็จแล้ว แจ้งมาเพื่ออัปเดตสถานะเป็น Complete*
