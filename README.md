# NEWTJ

สคริปต์ Lua สำหรับ Delta Executor: เมนู TAYJAY, Player ESP, MM2 Role ESP,
Death Note / Player WARP, Rapid Bite, FPS Booster และ Server Hop

> สถานะ: **Phase 18.3 TargetService** — ใช้ `main.lua` เป็น Source of Truth  
> การปรับปรุงรอบนี้: ถอนหน้าต่าง MONSTER/NPC และระบบอัตโนมัติที่ผูกกับหน้าต่างออกจาก main

## โครงสร้าง

| Path | คืออะไร |
|---|---|
| `main.lua` | ตัวสคริปต์หลักสำหรับ Delta |
| `original.txt` | snapshot ต้นฉบับก่อน Phase 16 |
| `patches/` | patch ที่ยังใช้งานกับระบบที่คงเหลือ |
| `docs/` | บันทึก phase และ checklist |
| `static-check.sh` | ตรวจโครงสร้างโค้ด (ไม่ใช่การทดสอบในเกม) |

## วิธีรัน

เปิด `main.lua` แล้ววางทั้งไฟล์ใน Delta executor หรือโหลดจาก GitHub:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/dailizer33-cloud/NEWTJ/main/main.lua"))()
```

## ตรวจโค้ดก่อนรวม main

```bash
bash static-check.sh main.lua
```

Static check ตรวจ MM2 ESP, Player ESP, TargetService lifecycle และยืนยันว่าไม่มีโค้ดหน้าต่าง Monster/AntRemotes ที่ถอนออกแล้ว

หากติดตั้ง `luau-analyze` จะรันตรวจเพิ่มเติม แต่ผล static check ไม่แทนการทดสอบจริงบน Delta

## ระบบที่คงไว้

- Player WARP/WALK, Death Note และ TargetService
- Fly, Noclip, Player ESP, MM2, FPS Booster และ Server Hop
- Standalone Rapid Bite
- STOP ALL และระบบ Cleanup/ResourceManager

## ระบบที่ถอนออก

ดูรายละเอียดและรายการไฟล์ที่ถอดออกใน [docs/MONSTER_REMOVAL.md](docs/MONSTER_REMOVAL.md)

## Source of Truth

ใช้ `main.lua` บน branch `main` เป็นไฟล์หลักสำหรับอ่าน ตรวจสอบ และพัฒนาต่อ ไฟล์ใน Library ใช้เป็นแหล่งอ้างอิงย้อนหลังเท่านั้น เว้นแต่จะมีคำสั่งเปลี่ยนแหล่งต้นฉบับ
