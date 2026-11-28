# VSSlopCore — Progress & Roadmap

A Vampire Survivors–style "bullet heaven" built in **Godot 4.7** using the
**Survivors Starter Kit** sprite pack (by Sneznyj 3D).

| Document control | |
|---|---|
| Project | VSSlopCore |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Assets | Survivors Starter Kit v1.0 (`assets/sprites/`) |
| Status | IN DEVELOPMENT |
| Last updated | 2026-11-28 — project created, assets imported, architecture defined |

---

## How to run

1. Open `VSSlopCore/project.godot` in Godot 4.7+.
2. Press **F5** (play). No plugins or extra setup required.
3. CLI smoke test (headless):
   `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --smoketest`

---

## Feature checklist (quality bar for a complete, enjoyable game)

Legend: `[x]` done · `[~]` partially done / needs polish · `[ ]` TODO

### 1. Core systems
- [x] Godot 4.7 project, autoloads (`G` game state, `Sfx` audio), input map (WASD/arrows/gamepad)
- [x] Pixel-perfect rendering (nearest filtering, integer camera zoom, canvas stretch)
- [x] Player: movement, walk/idle/hit/death animations, i-frames, regen, armor
- [x] Camera: smooth follow + trauma-based screen shake
- [x] Infinite scrolling ground — 4 biomes (Grass/Dungeon/Snow/Sand) with decor tiles
- [x] Custom spatial hash grid — supports 400+ simultaneous enemies without physics-engine cost
- [x] Object pooling (enemies, projectiles, pickups, damage numbers)

### 2. Combat & weapons (10 weapons from the pack, all implemented)
- [x] Knife — auto-fires at nearest enemy (Wizard & Ranger starter options)
- [x] Whip — melee slash, both sides at higher levels (Knight starter)
- [x] Magic Bolt — homing projectiles (Wizard starter)
- [x] Holy Water — lobbed flasks leave burning ground pools (Cleric starter)
- [x] Axe — lobbed, spinning, piercing arcs
- [x] Lightning — random strikes on visible enemies
- [x] Boomerang — flies out and returns, re-hits
- [x] Sacred Orb — permanent orbiting orbs
- [x] Aura — persistent damaging field around the player
- [x] Fireball — piercing flame bolt
- [x] **Evolutions** — 10 weapon evolutions unlocked at max level + linked passive
- [x] Crit chance (Luck scaling), damage numbers, knockback, hit-flash animations

### 3. Enemies & bosses
- [x] All **34 enemy sprites** wired up, data-driven stats (trash/swarm/fast/mid/tank archetypes)
- [x] Minute-by-minute spawn timeline with rising HP/damage/speed scaling
- [x] Special events: encircling rings, side rushes, swarm floods
- [x] Elite variants (scaled, tinted, guaranteed chest drops)
- [x] 5 bosses across the run: Slime King (5:00), Treant (8:00), Stone Golem (11:00),
      Demon Lord (13:00), **Vampire Lord final (15:00 — kill it to win)**
- [x] Reaper elite hunts at 12:00 and 14:00
- [x] Boss attack pattern (telegraphed lunge), enrage timer, boss health bar

### 4. Progression
- [x] XP gems in 4 tiers (blue/green/red/purple) with magnet attraction + gem merging
- [x] XP curve with multiple queued level-ups
- [x] Level-up screen: 3 weighted random choices, reroll (Luck-scaled), skip
- [x] 10 passives (Might, Armor, Max HP, Regen, Move Speed, Magnet, Cooldown, Area, Luck, Growth)
- [x] Weapon/passive slot caps (6 + 6) like VS
- [x] Chests from elites/bosses granting instant upgrades
- [x] 4 playable heroes with unique starting weapons and stat bonuses

### 5. Pickups & drops
- [x] XP gems, Coins, Coin Bags (gold), Heart, Meat (heal)
- [x] Magnet (pull all gems), Bomb (screen nuke), Clock (freeze time)
- [x] Gold persists across runs (meta currency groundwork)

### 6. UI/UX
- [x] Title screen with animated hero select (stats, starter weapon, bonus)
- [x] HUD: XP bar, level, run timer, kill counter, gold counter, weapon/passive loadout icons
- [x] Boss health bar + intro banners + event toasts
- [x] Pause menu (Esc): stats, loadout, audio toggles, restart/quit
- [x] Game over + victory screens with run stats and persisted best time

### 7. Audio (procedurally generated — no external files needed)
- [x] SFX set: shoot/axe/whip/holy/bolt/lightning/hit/die/hurt/xp/coin/heal/magnet/bomb/clock/chest/levelup/boss roar/freeze/win/lose/click
- [x] Chiptune music: menu/main loop + intense boss loop, crossfade on boss spawn
- [x] Music/SFX toggles, persisted settings

### 8. Game feel / polish
- [x] Hit-stop style hit flash, knockback, death poofs, explosion FX, level-up FX
- [x] Screen shake (hits, boss roar, explosions), freeze-effect tint
- [x] Spawn warm-up fade for on-screen event spawns
- [x] Enemy separation steering (no single-file stacking)

### 9. Quality engineering
- [x] Headless smoke test (`-- --smoketest`): full run flow — waves, level-ups, all
      enemy spawns, pickups, boss kill, win path, death path
- [x] Dev hotkeys (F1–F8) for testing: grant weapons, level up, spawn boss, nuke, etc.
- [ ] Balance pass from playtesting (HP curves, spawn density, boss difficulty)
- [ ] Export presets (Windows/Linux/Web) for distribution
- [ ] Meta-progression shop (spend gold on permanent upgrades)
- [ ] More event variety + secret pickups
- [ ] Localization-ready strings

---

## Changelog

### 2026-11-28 — Project kickoff
- Created `VSSlopCore` Godot 4.7 project.
- Imported Survivors Starter Kit assets (101 files) with nearest-neighbour pipeline.
- Studied `animations.json`: hero/enemy/boss sheet layouts, projectile strips,
  pickup strips, FX strips, icon atlas grid, tilesets.
- Defined architecture: autoloads (`G`, `Sfx`), static `DB` for all balance data,
  spatial-hash combat, pooled entities, code-built UI, procedural audio.
- Wrote this PROGRESS.md with the full feature checklist.
