# NEWTJ

สคริปต์ Lua แบบ client (สไตล์ executor) ไฟล์เดียว: เมนู UI, Player ESP, MM2 Role ESP,
Death Note / Monster Warp, Rapid Bite, FPS Booster, Server Hop ฯลฯ

> สถานะ: **Phase 18.3** — GitHub `main.lua` เป็น Source of Truth

## โครงสร้าง

| Path | คืออะไร |
|---|---|
| `main.lua` | ตัวสคริปต์หลัก (Phase 18.3) |
| `original.txt` | snapshot ต้นฉบับก่อน Phase 16 |
| `patches/` | patch ของแต่ละ phase (`.diff` ใช้ `git apply` ได้) |
| `docs/` | บันทึกแต่ละ phase + checklist |
| `static-check.sh` | ตรวจโครงสร้างโค้ดด้วย grep (ไม่ใช่การรันจริง) |

## วิธีรัน

สคริปต์ใช้ API ของ executor (`gethui`, `getgenv`, `request`, `firetouchinterest`,
`setclipboard`, `writefile`/`readfile`) จึงออกแบบให้รันผ่าน executor ในเกม ไม่ใช่โมดูลที่วางใน
Roblox Studio ได้ทันที — ใน Studio ฟังก์ชันเหล่านี้ส่วนใหญ่เป็น `nil` ทดสอบได้แค่ UI/ESP บางส่วน

**แบบวางไฟล์โดยตรง:** เปิด `main.lua` แล้ววางทั้งไฟล์ใน executor แล้วกด Execute

**แบบโหลดจาก repo ของคุณ** (แก้ `<USER>` / `<REPO>` / branch ให้ตรง):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/dailizer33-cloud/NEWTJ/main/main.lua"))()
```

หมายเหตุ: ใช้ลักษณะนี้หมายความว่าใครมีสิทธิ์เขียน repo ก็คุมโค้ดที่คุณรัน — เปิด 2FA และจำกัดสิทธิ์ push

## ตรวจโค้ดก่อน commit

```bash
bash static-check.sh main.lua
```

ตรวจว่า MM2 ใช้ billboard ของตัวเอง (`TayJay_MM2RoleESP`), billboard ปกติ
(`TayJay_PlayerESP`) ถูกควบคุมด้วย `states.ESP` อย่างเดียว และ cleanup ครบ

ถ้าติดตั้ง Luau แล้ว สคริปต์จะรัน `luau-analyze` ต่อให้อัตโนมัติ (global ของ executor จะขึ้นเป็น
unknown-global — เป็นเรื่องปกติ) GitHub Actions (`.github/workflows/static-check.yml`) รันเฉพาะ
structural check

## ทดสอบจริง

ดูรายละเอียด Phase 18.3 ใน `docs/PHASE18_3.md` (ESP ปิด/เปิดคู่กับ MM2, เปลี่ยน role, respawn, STOP ALL,
รันซ้ำ 2 รอบ)

## License

ยังไม่ได้เลือก license — ดู `LICENSE.txt` ก่อนทำ repo เป็น public


## Source of Truth

ตั้งแต่ Phase 18.3 เป็นต้นไป ให้ใช้ `main.lua` บน GitHub branch `main` เป็นไฟล์หลักในการอ่าน ตรวจสอบ และพัฒนาต่อ ไฟล์ใน Library ใช้เป็นแหล่งอ้างอิงย้อนหลังเท่านั้น เว้นแต่ผู้ใช้จะสั่งเปลี่ยนแหล่งต้นฉบับ

## Roadmap (บันทึกเมื่อ 2026-11-30)

สถานะด้านล่างตรวจจาก `main.lua` จริง ไม่ได้ยึดตามเอกสาร

| งาน | สถานะ |
|---|---|
| แก้เพดาน local 200 ของฟังก์ชันโมดูล MONSTER (ย้าย helper/ค่าคงที่ไปตาราง `_MN`, 196 → 132 local) | ✅ เสร็จ (commit `434a143`) |
| Phase A1–A3 movement (WalkSpeed 70–80, velocity clamp, deceleration) | ✅ เสร็จ |
| Phase A4 Safe Stop + A5 ล้าง cache เมื่อ CharacterAdded | ✅ เสร็จ (commit `ba6b836`, patch ใหม่ `patches/phase_a45_safe_stop.diff`) |
| Phase 18.3/18.4 TargetService hardening (`Reset`, `Unlock` ตรวจเจ้าของ source, reset ตอนเริ่มและตอน STOP ALL) | ✅ คืนแล้ว (commit `ba6b836`, `patches/phase18_3_targetservice_restore.diff`) — `static-check.sh` ผ่านครบ 9/9 |
| ทดสอบจริงใน Delta ตาม `docs/PHASE18_3.md` | ⏳ ถัดไป — รอผลทดสอบจากผู้ใช้ |
| แยกโมดูล ESP / Movement / Combat (ดู `TODO.md`) | ⬜ ทำเมื่อทุกอย่างข้างบนนิ่งแล้ว |

### ลำดับที่ลงมือ

1. ทำ patch A4+A5 ใหม่ให้ apply ได้จริง
2. คืน TargetService hardening ตาม `docs/PHASE18_3.md` และ Phase 18.4 ให้ `static-check.sh` ผ่านครบ
3. ทดสอบจริงใน Delta (รันซ้ำ 2 รอบ, STOP ALL, เปลี่ยนเป้าหมาย, respawn, MONSTER/WARP)
4. แยกโมดูลตาม `TODO.md`

### กติการะหว่างพัฒนา

- ฟังก์ชันโมดูล MONSTER ใช้ local 135/200 ตัว (A4/A5 ไม่ได้เพิ่ม) ห้ามเพิ่ม local ระดับบนสุดในฟังก์ชันนั้น ให้เก็บใน `_MN` แทน
- ทุกการแก้ต้องผ่าน `luau-compile` และ `static-check.sh` ก่อนขึ้น `main`
- การแก้ไฟล์ใหญ่ใช้ `tools/main.lua.patch` (workflow "Apply main.lua patch") และสำรอง `main` ไว้ที่สาขา `backup/` ก่อนทุกครั้ง

### บันทึกการลงมือ

- 2026-11-30: ข้อ 1–2 ขึ้น `main` แล้วที่ commit `ba6b836` (สำรองไว้ที่ `backup/pre-a45-targetservice-20261130`)
  - ตรวจแล้ว: `luau-compile` ผ่าน, `static-check.sh` ผ่าน 9/9, `luau-analyze` ไม่มี unknown global ใหม่
  - TargetService คืนจากโค้ด Phase 18.3/18.4 เดิม (commit `0549705`) ที่หายไปตอน `main.lua` ถูกเขียนทับใน `feabb0c`
