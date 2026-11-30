# Movement Phase A Progress Log
**Repository:** dailizer33-cloud/NEWTJ  
**Date Started:** 2026-11-30  
**Status:** Patch Ready (main.lua needs restore)

---

## Phase A Scope

- [x] **A1.** ปรับค่าคงที่หลัก (Constants Tuning)
  - MONSTER_WALK_SPEED → 70–80
  - FAR_HOP = 46, MAX_HOP = 34, COOLDOWN = 0.028
- [x] **A2.** เพิ่ม Velocity Clamp
- [x] **A3.** เพิ่มระบบ Deceleration
- [ ] **A4.** ปรับปรุง Safe Stop
- [ ] **A5.** ปรับปรุง CharacterAdded Handling

---

## บันทึกการทำงาน

### 2026-11-30
- [x] วิเคราะห์โค้ด movement ปัจจุบัน
- [x] จัดลำดับงานใหม่
- [x] ผู้ใช้กำหนด WalkSpeed 70-80 และยืนยัน
- [x] สร้าง patch: `patches/phase_a_movement.diff`
- [ ] **main.lua ต้อง restore จาก commit ดี** (placeholder จากการอัพโหลดก่อนหน้า)

---

## วิธี restore main.lua

1. ไปที่ GitHub → main.lua → History
2. เลือก commit `434a143` (ก่อน placeholder)
3. กด "..." → Browse the repository at this point → Restore main.lua

หรือใช้ git:
```bash
git checkout 434a143787887b592d73e1177611ecec9e8e026b -- main.lua
git commit -m "Restore main.lua from good commit before Phase A placeholder"
```

แล้ว apply patch:
```bash
git apply patches/phase_a_movement.diff
```

---

*Updated: 2026-11-30 16:22*
