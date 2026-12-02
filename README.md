# codeG01 — Dragon Warrior II : Betrayal 🐉

▶️ **Play:** https://banyapon.github.io/codeG01/ — boots straight into the game (Godot 4.3 Web / WebGL 2, fullscreen, landscape).

![title](docs/01_title.jpg)

> codeG01 was first a card-deck RPG prototype. That version is preserved at tag [`card-rpg-v1`](https://github.com/banyapon/codeG01/tree/card-rpg-v1).
> This is the same game as [codeG02](https://github.com/banyapon/codeG02) (BONE WYRM) re-skinned: same raw, heavy-shadow in-game art as codeG02 (darker parallax, rim-lit rider), with new black/white/red ink cutscenes, item-based weapons and CC0 music.

## About

A Gothic side-scrolling shmup built with **Godot 4.3**: 10 levels, 10 bosses with their own phase-changing
patterns, 8 black / white / blood-red ink cutscenes, CC0 music, and auto-save (Continue / Level Select / best scores, stored in IndexedDB on the web).
Mouse, keyboard and touch; fullscreen, landscape.

## Story

Varek Ashborne — a long-haired dragon knight — was **branded a traitor** by Regent Malgrave and blamed for the Ten Abominations.
Riding the armoured blue dragon **Azhrath** with the hatchling **Sliver**, he hunts all ten to restore his name.

![gameplay](docs/05_gameplay_l1.jpg)
![boss](docs/07_boss_final.jpg)
![items](docs/08_gameplay_items.jpg)
![cutscenes](docs/04_cutscenes_grid.jpg)

### Controls

| | Keyboard | Mouse | Touch |
|---|---|---|---|
| Move | WASD / Arrows | ship follows cursor | drag anywhere (relative) |
| Fire | auto | auto | auto |
| Powers | Z X C V (or 1-4) | click power buttons | power buttons (bottom-right) |
| Pause | Esc / P | II button | II button |
| Fullscreen | F | Fullscreen button | first tap |
| Music volume (Loud / Soft / Off) | M | Music button | Music button |
| Pick up items | fly into them (they're pulled in when you're close) | same | same |

### Items: weapons & helper (30 s each)
You start with the **Iron Bolt** (basic twin shot). Every other weapon and the helper dragon come **only from item drops**:

| Item | Effect |
|---|---|
| Bone Shard · Frost Fang · Hellflame · Wisp Skull · Thunder Chain | switch to that weapon for **30 s** (spread · piercing lance · short-range flame stream · homing wisps · chain lightning). Picking up the same weapon again adds a level (max Lv3) and refills the timer. |
| Dragon egg (**Sliver**) | the hatchling flies with you and shoots for **30 s** (blinks in the last 4 s). |
| Red cross | heal 20 HP |

The bottom-left HUD shows the weapon and Sliver slots with a countdown bar and seconds; when a timer runs out you go back to the Iron Bolt / lose the helper.
Items activate on pickup, so there's nothing extra to press, which keeps mouse and touch simple. Drops: a scheduled item ~6 s into each level and then every 10–14 s (every third one is a Sliver egg while you don't have the helper),
a 4 % chance per kill (some of those are eggs), and one item every time a boss changes phase.

**Powers (Z X C V or the icon buttons):** **Aegis** shield (eats bullets) · **Time Rift** (enemies at 35 % speed) · **Dragon Roar** (clears bullets, damages all) · **Blood Rage** (×2 fire rate, ×1.6 damage), each with a cooldown.

### Music
Separate looping CC0 tracks from OpenGameArt for title, cutscenes, levels (two alternating) and bosses, with crossfades. Browsers only allow audio after you interact, so music starts on your first click / tap / key press. Full list: [CREDITS.md](CREDITS.md) and **Title → Credits**.

### Project layout

| Path | |
|---|---|
| `scripts/data.gd` | **All content**: levels, bosses + pattern lists, weapons, powers, story |
| `scripts/game.gd` | gameplay (`simulate(dt)`), boss pattern library, bullets, collisions, HUD |
| `scripts/main.gd` | title, level select, cutscene flow, results, pause |
| `scripts/cutscene.gd` | comic-panel cutscenes (push-in + typewriter) |
| `scripts/music.gd` | autoload BGM: crossfade, loop, volume toggle, starts on first input |
| `scripts/save.gd` | autoload save (user:// → IndexedDB on web) |
| `tests/autoplay.gd` | headless CI test: autopilot clears level 1 (must collect weapon + helper items), checks the 30 s item timers, runs every boss |
| `tools/build_assets.py` | asset pipeline: green-screen key, 8-frame sheets, blood FX, seamless layers |
| `tools/build_raw_assets.py` | in-game art: reuses codeG02's raw-paint sprites/bosses/key art, darkens & hardens the parallax layers, rim-lights the rider |
| `tools/build_ui_assets.py` | ink-grades cutscenes (black/white/red), cuts item & power icons, draws bullet sprites |
| `game/` | game textures (imported lossy to keep the web build small) |
| `art/raw/` | original AI-generated images |
| `audio/` | CC0 music (Ogg Vorbis) |
| `fonts/` | Pirata One + Crimson Text with OFL licenses |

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
- **Music:** five CC0 tracks from OpenGameArt.org by qubodup, nene, Emma_MA and cynicmusic. Titles and links are in [CREDITS.md](CREDITS.md).
- **Art:** AI-generated from the author's prompts, then keyed / sliced / ink-graded with the scripts in `tools/`. Prototype art — review before commercial use.
- **Fonts:** [Pirata One](https://fonts.google.com/specimen/Pirata+One) (© 2012 Rodrigo Fuenzalida, Nicolas Massi) and [Crimson Text](https://fonts.google.com/specimen/Crimson+Text) (© 2010 The Crimson Text Project Authors), both **SIL Open Font License 1.1** — `fonts/OFL-*.txt`.

Save data: `user://dw2_betrayal.save` (separate from codeG02). Prototype series: **codeG01, codeG02 …** — one repo per prototype. by Banyapon Poolsawas
