# NEWTJ

สคริปต์ Lua แบบ client (สไตล์ executor) ไฟล์เดียว: เมนู UI, Player ESP, MM2 Role ESP,
Death Note / Monster Warp, Rapid Bite, FPS Booster, Server Hop ฯลฯ

> Runtime Source of Truth: GitHub `main.lua` บน branch `main` | Developer tooling: NEWTJ DEV TOOLKIT 0.1.0 (Read-only)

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


## NEWTJ DEV TOOLKIT 1–6

DEV TOOLKIT เป็นเครื่องมือฝั่งนักพัฒนาแบบ Read-only ไม่ถูกโหลดเข้าเกม ไม่แก้ไข main.lua และไม่มี Auto-fix ต้องใช้ Python 3.10+ และตัว Toolkit ใช้ Standard Library โดยไม่ต้องติดตั้งแพ็กเกจเพิ่ม

### คำสั่งใช้งาน

    python3 -m tools.devtoolkit scan main.lua
    python3 -m tools.devtoolkit scan main.lua --with-perf
    python3 -m tools.devtoolkit map main.lua --format dot
    python3 -m tools.devtoolkit warp main.lua
    python3 -m tools.devtoolkit integrity . --source main.lua
    python3 -m tools.devtoolkit all --root . --source main.lua --format markdown
    python3 -m tools.devtoolkit self-test

### Phase 1–6

1. Code Intelligence — Function inventory, source metrics, duplicate candidates และ baseline constants
2. Function Dependency Map — แผนผังการเรียกฟังก์ชันแบบ heuristic
3. Warp State Inspector — Movement, Target, Platform และ Queue review candidates
4. Automated Regression — Unit tests และ live-game regression checklist
5. Build Integrity — SHA-256, Source/Build comparison และ Workflow safety scan
6. Unified Report — CLI, JSON/Markdown และการเรียกใช้เครื่องมือตรวจเดิม

ข้อจำกัด: Dependency Map และ Warp Inspector เป็น static heuristics ไม่ใช่ Luau parser หรือ Roblox runtime simulator ผลแจ้งเตือนต้องตรวจโค้ดจริงอีกครั้ง และการทดสอบในเครื่องไม่แทนการทดสอบบน Delta

## กติกากลางก่อนแก้ไขไฟล์ใน Repo

1. ก่อนเริ่มแก้ไขทุกครั้ง ให้สร้าง docs/IN_PROGRESS.md ระบุ Work ID, วันที่, branch/base, เป้าหมาย, ไฟล์ที่จะเปลี่ยน, ขอบเขตที่ห้ามแตะ, สิ่งที่ต้องรักษา และแผนทดสอบ
2. ตรวจและใช้เครื่องมือที่มีใน repo ก่อนสร้างเครื่องมือใหม่ เช่น static-check.sh, tools/perf_check.py, luau-analyze และ DEV TOOLKIT
3. แก้เฉพาะขอบเขตที่ประกาศ ตรวจ Diff และทดสอบผลกระทบข้างเคียง
4. ลบ docs/IN_PROGRESS.md ได้เมื่อทำครบทุกข้อและการตรวจสอบผ่านแล้วเท่านั้น
5. หากยังไม่เสร็จ ติดปัญหา หรือยังตรวจไม่ครบ ต้องคงบันทึกไว้ เปลี่ยนสถานะเป็น IN PROGRESS หรือ BLOCKED และระบุสิ่งที่เหลืออยู่ ห้ามลบบันทึกเพื่อให้ดูเหมือนเสร็จ

ใช้ branch แยก ห้ามแก้ main.lua หรือคำสั่ง/UI ที่ไม่เกี่ยวข้อง และห้ามรัน Workflow ที่เขียนไฟล์หรือ Push เข้า main โดยไม่มีการอนุมัติชัดเจน

รายละเอียด: docs/DEV_TOOLKIT.md
