# codeG01 — Dragon Warrior II : Betrayal 🐉

▶️ **Play:** https://banyapon.github.io/codeG01/ — boots straight into the game (Godot 4.3 Web / WebGL 2, fullscreen, landscape).

![title](docs/01_title.jpg)

> codeG01 was first a card-deck RPG prototype. That version is preserved at tag [`card-rpg-v1`](https://github.com/banyapon/codeG01/tree/card-rpg-v1).
> This is the same game as [codeG02](https://github.com/banyapon/codeG02) (BONE WYRM) re-skinned with new, cleaner art and cutscenes.

## 🇹🇭 ภาษาไทย

**Dragon Warrior II : Betrayal** เกมยิงแนว Side-Scrolling (shmup) โทน Gothic ภาพกราฟิกเรียบ เส้นน้อย อ่านง่าย สร้างด้วย **Godot 4.3**

**เรื่องย่อ:** วาเร็ก แอชบอร์น อัศวินมังกรผมยาวสีน้ำตาล ถูกผู้สำเร็จราชการมัลเกรฟตราหน้าว่าเป็น **กบฏ**
และถูกกล่าวหาว่าปลดปล่อยสิบอสุรกาย เขาจึงขี่มังกรน้ำเงิน "อัซราธ" พร้อมลูกมังกร "สลิเวอร์"
ออกล่าบอสทั้ง 10 เพื่อกอบกู้ชื่อเสียง — และค้นพบว่าผู้อยู่เบื้องหลังที่แท้จริงคือใคร

- 10 ด่าน · บอส 10 ตัว ท่าโจมตีไม่ซ้ำ (เกลียว, เลเซอร์กวาด, ฝูงติดตาม, กำแพงกระสุนมีช่อง, เรียกลูกน้อง, พุ่งชน, กระสุนแตก, ฝนเลือด …) และเปลี่ยนเฟสเมื่อเลือดลด
- กระสุน 5 แบบ (ปลดล็อกตามด่าน, อัปเกรดได้ 3 ระดับด้วยลูกแก้ว P)
- พลังพิเศษ 4 อย่าง มีคูลดาวน์: โล่ Aegis · หยุดเวลา Rift · คำรามมังกรล้างจอ Roar · คลั่งเลือด Rage
- ลูกมังกรผู้ช่วยบินวนรอบตัวและยิงช่วย
- แอนิเมชัน 8 เฟรม (มังกร+ผู้ขี่, ลูกมังกร, ศัตรู, ระเบิดเลือด) + อนุภาคเลือดเมื่อศัตรูตาย
- คัตซีนภาพกราฟิกเรียบ สีเป็นก้อน เส้นน้อย ภาษาอังกฤษ + ไทย
- เซฟด่านอัตโนมัติ (Continue / Level Select / คะแนนสูงสุด) — บนเว็บเก็บใน IndexedDB ของเบราว์เซอร์
- รองรับ เมาส์ · คีย์บอร์ด · ทัชสกรีน, เต็มจอ, บังคับแนวนอน (มีหน้าบอกให้หมุนจอ)

## 🇬🇧 English

Varek Ashborne — a long-haired dragon knight — was **branded a traitor** by Regent Malgrave and blamed for the Ten Abominations.
Riding the armoured blue dragon **Azhrath** with the hatchling **Sliver**, he hunts all ten to restore his name.

![gameplay](docs/05_gameplay_l1.jpg)
![boss](docs/07_boss_final.jpg)
![cutscene](docs/03_cutscene_reveal.jpg)

### Controls

| | Keyboard | Mouse | Touch |
|---|---|---|---|
| Move | WASD / Arrows | ship follows cursor | drag anywhere (relative) |
| Fire | auto | auto | auto |
| Switch weapon | Q / E / Tab | right-click / wheel | weapon button (bottom-left) |
| Powers | Z X C V (or 1-4) | click power buttons | power buttons (bottom-right) |
| Pause | Esc / P | II button | II button |
| Fullscreen | F | Fullscreen button | first tap |

### Weapons (5) & powers (4)
Bone Shards (spread) · Frost Lance (piercing) · Hellfire (short-range stream) · Soul Wisps (homing) · Thunder Chain (chain lightning).
Powers: **Aegis** shield (eats bullets) · **Time Rift** (enemies at 35% speed) · **Dragon Roar** (clears bullets, damages all) · **Blood Rage** (×2 fire rate, ×1.6 damage).

### Project layout

| Path | |
|---|---|
| `scripts/data.gd` | **All content**: levels, bosses + pattern lists, weapons, powers, story (EN/TH) |
| `scripts/game.gd` | gameplay (`simulate(dt)`), boss pattern library, bullets, collisions, HUD |
| `scripts/main.gd` | title, level select, cutscene flow, results, pause |
| `scripts/cutscene.gd` | comic-panel cutscenes (push-in + typewriter) |
| `scripts/save.gd` | autoload save (user:// → IndexedDB on web) |
| `tests/autoplay.gd` | headless CI test: autopilot clears level 1, runs every boss |
| `tools/build_assets.py` | asset pipeline: green-screen key, 8-frame sheets, blood FX, seamless layers |
| `game/` | game textures (imported lossy to keep the web build small) |
| `art/raw/` | original AI-generated images (clean flat style) |
| `fonts/` | Pirata One + Sarabun with OFL licenses |

### Build

```bash
godot --headless --import --path .
godot --headless --path . --script res://tests/autoplay.gd      # smoke test
godot --headless --path . --export-release "Web" build/web/index.html
```
Web preset: threads **off** (no COOP/COEP headers needed on GitHub Pages), canvas resize policy *adaptive*,
stretch `canvas_items` + `expand`, head include adds fullscreen-on-tap, `screen.orientation.lock('landscape')`
and a rotate-your-device overlay. CI (`.github/workflows/deploy-web.yml`) tests, exports and deploys to Pages on every push.

## Credits & licenses
- **Art:** AI-generated from the author's prompts, then keyed/sliced/tiled with `tools/build_assets.py`. Prototype art — review before commercial use.
- **Fonts:** [Pirata One](https://fonts.google.com/specimen/Pirata+One) (© 2012 Rodrigo Fuenzalida, Nicolas Massi) and [Sarabun](https://fonts.google.com/specimen/Sarabun) (© 2018 The Sarabun Project Authors), both **SIL Open Font License 1.1** — `fonts/OFL-*.txt`.
- No audio yet.

Save data: `user://dw2_betrayal.save` (separate from codeG02). Prototype series: **codeG01, codeG02 …** — one repo per prototype. by Banyapon Poolsawas
