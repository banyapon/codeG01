# codeG01 — Card Deck RPG (Godot 4 Web Prototype)

▶️ **Play in browser:** https://banyapon.github.io/codeG01/

![screenshot](docs/screenshot.png)

## 🇹🇭 ภาษาไทย

**codeG01** คือเกมต้นแบบ (prototype) แนว **RPG การ์ดเด็ค ต่อสู้แบบผลัดตา** (คล้าย Slay the Spire ฉบับย่อ) สร้างด้วย **Godot 4.3 (GDScript)** และ export เป็นเว็บ

- ผู้เล่นมี HP และ Energy 3 แต้มต่อเทิร์น จั่วการ์ด 5 ใบทุกเทิร์น
- มีกองจั่ว (Draw pile) กองทิ้ง (Discard) และกอง Exhaust (การ์ดใช้ครั้งเดียวต่อการต่อสู้)
- การ์ด 14 แบบ: โจมตี, ป้องกัน (Block), ฮีล, บัฟ (Strength), โจมตีหลายครั้ง, โจมตีทุกตัว, จั่วการ์ด, เพิ่ม Energy
- ศัตรูแสดง **Intent** ล่วงหน้า (จะโจมตี/ป้องกัน/บัฟ) ให้ผู้เล่นวางแผน
- ต่อสู้ 3 ด่าน (Slime → Goblin + Bat → บอส Orc Warlord) ชนะแล้วเลือกการ์ดรางวัล 1 ใน 3 ใบ
- หน้าจอชนะ/แพ้ พร้อมปุ่มเริ่มใหม่

**วิธีเล่น:** คลิกการ์ดเพื่อใช้ · คลิกศัตรูเพื่อเลือกเป้าหมาย (กรอบสีทอง) · กด END TURN เพื่อจบเทิร์น

**สำหรับการสอน:** เนื้อหาเกมทั้งหมด (การ์ด/ศัตรู/ด่าน) อยู่ในไฟล์เดียว `scripts/game_data.gd` แบบ data-driven — เพิ่มการ์ดใหม่ได้โดยไม่ต้องแก้ logic ส่วน `scripts/main.gd` แบ่งเป็นหมวด (Run flow / Player turn / Enemy turn / UI) พร้อมคอมเมนต์

## 🇬🇧 English

**codeG01** is a turn-based **RPG card-deck battle** prototype (Slay-the-Spire-lite) made with **Godot 4.3 / GDScript**, exported to the web. No external art — UI is built from Control nodes and simple shapes.

- HP, 3 energy per turn, draw 5 cards per turn, draw / discard / exhaust piles
- 14 data-driven cards (attack, block, heal, strength buff, multi-hit, AoE, draw, energy)
- Enemies telegraph their next **intent**
- 3 battles with card reward (pick 1 of 3) between battles, win / lose screens with restart

**Controls:** left-click a card to play it · click an enemy to target it · END TURN button.

## Project structure

| Path | Purpose |
|---|---|
| `scripts/game_data.gd` | All content: cards, starter deck, reward pool, enemies, encounters |
| `scripts/main.gd` | Game flow, battle rules, UI (built in code) |
| `scenes/main.tscn` | Single root scene |
| `tests/autoplay.gd` | Headless smoke test: a bot plays the whole run |
| `.github/workflows/deploy-web.yml` | CI: test → Web export → GitHub Pages |

## Run / Export

```bash
# open in editor (Godot 4.3+)
godot -e --path .

# run the headless smoke test
godot --headless --path . --script res://tests/autoplay.gd

# export for Web (needs 4.3 export templates installed)
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web && python3 -m http.server 8000   # open http://localhost:8000
```

The Web preset has **thread support disabled**, so it runs on GitHub Pages without
COOP/COEP (SharedArrayBuffer) headers. Every push to `main` rebuilds and redeploys via GitHub Actions.

## Project code naming

Prototypes are numbered **codeG01, codeG02, codeG03 …** — one repository per game prototype.

---
by Banyapon Poolsawas
