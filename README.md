# Bit Survivor

A Vampire Survivors–style "bullet heaven" built in **Godot 4.7.2 (GL Compatibility)** using the Survivors Starter Kit sprite pack (by Sneznyj 3D). Move, dodge, and let your weapons fire automatically — survive 15 minutes and kill the Vampire Lord to win.

| Document control | |
|---|---|
| Game | Bit Survivor (folder: `Bit Survivor`) |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Icon | `assets/sprites/Weapons/Icons/Icon_Might.png` |
| Audio | Per-map OGG soundtrack (10 8 Bit Music Loops) + procedural SFX |
| Status | Feature complete — polish & balance ongoing |
| Last updated | 2026-12-01 — renamed to Bit Survivor, new game icon |

## What it is

Bit Survivor is a survivors-like where you pick one of four heroes, choose a map, and fight waves of enemies that scale in difficulty as the run progresses. Weapons fire automatically; your job is movement, positioning, and picking upgrades when you level up. Gold earned during runs is banked permanently and spent on meta-progression in the title-screen shop.

## Quick start

1. Open `Bit Survivor/project.godot` in **Godot 4.7+**.
2. Press **F5** (Play). No plugins or extra setup required.
3. Pick a hero on the title screen, then **START RUN**.
4. Move with **WASD / arrows / left stick**. Weapons fire automatically.
5. Level up by collecting XP gems; pick 1 of 3 upgrades. **ESC / P** pauses.

### Headless test modes (CLI)

From the project root, run Godot headless with one of these flags:

| Flag | What it does | Expected output |
|---|---|---|
| `-- --smoketest` | Full end-to-end run flow (waves, level-ups, enemies, pickups, bosses, win + death paths, shop round-trip) | `SMOKE_OK`, exit 0 |
| `-- --weapontest` | Every weapon's level-specific mechanic verified (stats, card text, live gameplay) | `WEAPON_OK` (118 checks), exit 0 |
| `-- --enemytest` | Spawn-era rosters, weak-id phase-out, tier scaling, rate targets, enemy cap, frame budget | `ENEMY_OK` (84 checks), exit 0 |
| `-- --uitest` | UI regressions: title ↔ map-select round trip, map card sizing, hover-tooltip content | `UI_OK` (46 checks), exit 0 |
| `-- --demofight` | Visual stress test: grant all weapons, flood enemies, runs ~12 s | quits cleanly |
| `-- --uishot` | Captures every screen (title, shop, HUD, pause, level-up, win, lose, map select normal/hover/pressed) as PNGs to `%TEMP%\ui_shots` | exit 0 |

Example:
```
Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --smoketest
```

## Project layout

```
Bit Survivor/
├── project.godot          # Godot project config (1280×720, canvas stretch, GL Compat)
├── export_presets.cfg     # Windows Desktop + Linux export presets (outputs to build/)
├── README.md              # this file
├── AGENTS.md              # agent instructions (git restrictions, etc.)
├── GAMEDATA.md            # full data handbook (enemies, waves, bosses, weapons, passives, …)
├── PROGRESS.md            # dev history, feature checklist, changelog
├── .gitignore
├── scenes/                # main.tscn, title.tscn, map_select.tscn
├── scripts/
│   ├── autoload/          # game.gd (G — run state, meta, save), sfx.gd (SFX + map music)
│   ├── core/              # combat.gd, damage_number.gd, fx.gd, spatial_grid.gd, sprite_lib.gd
│   ├── data/              # db.gd — every balance number, sprite layout, spawn timeline
│   ├── entities/          # player, enemy, boss, projectile, pickup, ground_pool
│   ├── systems/           # enemy_spawner.gd (waves, events, elites, boss schedule)
│   ├── tools/             # enemy_spawn_test.gd, weapon_mechanic_test.gd
│   ├── ui/                # hud, levelup_menu, pause_menu, shop, title, end_screen, loc, ui_kit
│   ├── weapons/           # weapon.gd (all 10 behaviors)
│   └── world/             # camera, ground (infinite scrolling biomes)
├── tools/
│   ├── gen_audio.py       # generates all WAV SFX/music procedurally (no external audio needed)
│   ├── import_music.py    # encodes the 10 8 Bit Music Loops pack into per-map OGGs
│   └── gen_crystal_assets.py  # bakes Crystal Caves rock/crystal assets + emission layers
├── assets/
│   ├── fonts/BoldPixels.otf
│   └── sprites/           # Heroes, Enemies, Bosses, Pickups, Weapons, Effects, Tiles, Maps, …
└── audio/
    ├── sfx/               # ~25 procedural WAVs (shoot, hit, die, coin, boss_roar, …)
    └── music/             # one OGG loop per map + boss.wav (boss loop)
```

## Game at a glance

- **Goal:** survive **15 minutes** and kill the **Vampire Lord** (final boss at 15:00) to win. Dying = game over.
- **Runtime:** weapons fire automatically; you only move and pick upgrades.
- **Biomes** (random per run): Grass 40% · Dungeon 25% · Snow 20% · Sand 15%. Crystal Caves is also available on the map-select screen.
- **Progression:** collect XP gems → level up → pick 1 of 3 upgrades (weapons / passives / bonuses). Max **6 weapons + 6 passives**.
- **Gold** earned during a run is banked permanently (`total_gold`) and spent in the title-screen **UPGRADES** shop.
- **Hard caps:** 300 enemies alive at once; 220 loose XP gems (older ones merge).
- **Win condition:** killing the Vampire Lord instantly wins the run, even before 15:00 on the clock.

## Heroes

| Hero | Base HP | Bonus | Starter weapon |
|---|---|---|---|
| Knight | 110 | +1 Armor | Whip |
| Wizard | 90 | +10% Area | Magic Bolt |
| Ranger | 100 | +10% Move Speed | Knife |
| Cleric | 105 | +0.3 HP/s Regen | Holy Water |

Shared base stats before bonuses: 130 move speed, 0 armor, 0 regen, 60 pickup (magnet) radius, 5% crit chance, 0.45s i-frames after each hit.

## Run structure

The run is split into **spawn eras** (early → mid_a → mid_b → late_a → late_b → endgame). Each era owns its own enemy roster, spawn cadence, tier multipliers, and elite cadence. Weak trash phases out as the run progresses; returning enemy ids come back tougher. One wave enters from one side of the screen per era tick.

Special events fire on a fixed schedule (2:00 ring of bats, 4:00 zombie rush, 5:30 healing fountain, 7:25 treasure goblin, 9:00 mummy swarm, 12:00/14:00 Reaper, etc.). Bosses spawn at 5:00 (Slime King), 8:00 (Ancient Treant), 11:00 (Stone Golem), 13:00 (Demon Lord), and 15:00 (Vampire Lord, final). The Reaper hunts at 12:00 and 14:00 as an event boss.

## Weapons & evolutions

10 weapons, max level 8, max 6 slots. All fire automatically. Per-level scaling: damage +18%/lvl, cooldown −5%/lvl, area +6%/lvl.

| # | Weapon | Behavior |
|---|---|---|
| 1 | Knife | Fires at nearest foe |
| 2 | Axe | Lobbed arc |
| 3 | Lightning | Random strikes on-screen |
| 4 | Whip | Melee slash beside you |
| 5 | Holy Water | Lobbed flask → burning pool |
| 6 | Boomerang | Out and back, re-hits |
| 7 | Sacred Orb | Permanent orbiting orbs |
| 8 | Magic Bolt | Homing bolts |
| 9 | Aura | Damaging field around you |
| 10 | Fireball | Piercing flame bolt |

**Evolutions:** at weapon level 8 + owning the linked passive, a level-up can offer the evolution (high weight). Evolving applies multipliers/flags and replaces further upgrades for that weapon. All 10 weapons have an evolution (e.g. Knife → Blade Storm, Whip → Bloody Tear, Fireball → Inferno).

## Passives

10 passives, max rank 5 each, max 6 slots: Might, Armor, Max HP, Regen, Move Speed, Magnet, Cooldown, Area, Luck, Growth.

## Meta-progression shop

Open with **UPGRADES** on the title screen. Spends `total_gold` (persisted in `user://savegame.cfg`). Cost of next rank = `base_cost + cost_step × current rank`. All upgrades max rank 5:

| Upgrade | Effect / rank | Total to max |
|---|---|---|
| Vigor | +10 max HP | 650 |
| Power | +4% damage | 900 |
| Plating | +1 armor | 1,100 |
| Swiftness | +3% move speed | 750 |
| Greed | +15 starting gold | 500 |
| Mastery | Starting weapon +1 level | 1,400 |

Maxing everything costs **5,300 gold**. Typical run income: ~150–400 gold, so a full max-out is roughly 15–30 runs.

## Controls & dev hotkeys

| Input | Action |
|---|---|
| WASD / arrows / left stick | Move |
| *(none)* | Weapons fire automatically |
| `ESC` / `P` | Pause menu |
| `1`–`9` | Pick level-up option |
| `R` | Reroll level-up choices |

Dev hotkeys (in-run): **F1** grant all · **F2** +3× level XP · **F3** spawn boss · **F4** wipe screen · **F5** bomb · **F6** freeze 5s · **F7** toggle god mode · **F8** +100 gold.

## Audio

Every SFX and the boss loop are **procedurally generated** WAVs: `tools/gen_audio.py` synthesizes them (16-bit mono). Run: `py -3.13 tools/gen_audio.py`.

The run soundtrack is the external **10 8 Bit Music Loops** pack, one looping OGG per map. `tools/import_music.py` encodes the source WAVs into `audio/music/` (needs ffmpeg, or `pip install imageio-ffmpeg`):

| Map | Music file | Pack track |
|---|---|---|
| Grasslands | `grasslands.ogg` | Track 4 |
| Dungeon | `dungeon.ogg` | Track 1 |
| Frozen Wastes | `frozen_wastes.ogg` | Track 2 |
| Scorched Sands | `scorched_sands.ogg` | Track 5 |
| Crystal Caves | `crystal_caves.ogg` | Track 3 |

The title and map-select screens are silent; a map's track starts with the run. Boss fights crossfade to `boss.wav` and back to the map's track afterwards.

## Export

Export presets for **Windows Desktop** (x86_64, embedded PCK) and **Linux** (x86_64) are configured in `export_presets.cfg`; both output to `build/`. A web preset is intentionally deferred (see PROGRESS.md backlog).

## Related docs

- **GAMEDATA.md** — complete data handbook: all 34 enemies, spawn eras, bosses, weapons + evolutions, passives, meta shop, pickups/drops, XP curve, projectile/FX sheets, controls, key constants.
- **PROGRESS.md** — development history, feature checklist, changelog, remaining backlog.
- **AGENTS.md** — agent instructions (mandatory git restrictions; read files directly, no git commands).

## License

Sprite pack: Survivors Starter Kit by Sneznyj 3D (see `assets/sprites/LICENSE.txt` and `assets/sprites/README.txt`). Font: BoldPixels (see `assets/fonts/BoldPixels-license.txt`).
