# Pixel Slop — Progress & Roadmap

A Vampire Survivors–style "bullet heaven" built in **Godot 4.7** using the
**Survivors Starter Kit** sprite pack (by Sneznyj 3D).

| Document control | |
|---|---|
| Project | Pixel Slop (code name / folder: `VSSlopCore`) |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Assets | Survivors Starter Kit v1.0 (`assets/sprites/`) |
| Status | FEATURE COMPLETE — polish & balance ongoing |
| Last updated | 2026-11-29 — icon fix (dedicated 16×16 PNGs), whip-crack sheet; smoke-test flake fixed |

---

## How to run

1. Open `VSSlopCore/project.godot` in Godot 4.7+.
2. Press **F5** (play). No plugins or extra setup required.
3. CLI smoke test (headless, verified passing — prints `SMOKE_OK`, exit 0):
   `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --smoketest`
4. Export for distribution: Project → Export… presets **Windows Desktop** and
   **Linux** are configured in `export_presets.cfg` (outputs to `build/`).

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
- [x] Special events: **treasure goblin** (flees, coin shower if killed, escapes),
      **healing fountain** (one-use, timed despawn), **elite wave** (4 elites close in)
- [x] Elite variants (scaled, tinted, guaranteed chest drops)
- [x] 5 bosses across the run: Slime King (5:00), Treant (8:00), Stone Golem (11:00),
      Demon Lord (13:00), **Vampire Lord final (15:00 — kill it to win)**
- [x] Reaper elite hunts at 12:00 and 14:00
- [x] Boss attack pattern (telegraphed lunge), per-boss enrage timer, boss health bar

### 4. Progression
- [x] XP gems in 4 tiers (blue/green/red/purple) with magnet attraction + gem merging
- [x] XP curve with multiple queued level-ups
- [x] Level-up screen: 3 weighted random choices, reroll (Luck-scaled), skip
- [x] 10 passives (Might, Armor, Max HP, Regen, Move Speed, Magnet, Cooldown, Area, Luck, Growth)
- [x] Weapon/passive slot caps (6 + 6) like VS
- [x] Chests from elites/bosses granting instant upgrades
- [x] 4 playable heroes with unique starting weapons and stat bonuses
- [x] **Meta-progression shop** on the title screen: `total_gold` buys 6 permanent
      upgrades × 5 ranks (Vigor/Power/Plating/Swiftness/Greed/Mastery — max HP,
      damage, armor, move speed, starting gold, starting weapon level)

### 5. Pickups & drops
- [x] XP gems, Coins, Coin Bags (gold), Heart, Meat (heal)
- [x] Magnet (pull all gems), Bomb (screen nuke), Clock (freeze time)
- [x] Secret pickups: **Golden Idol** (+150 gold, very rare), **Cursed Skull**
      (gamble: +300 gold or −20 HP), both Luck-boosted
- [x] Gold persists across runs (meta currency, spendable in the shop)

### 6. UI/UX
- [x] Title screen with animated hero select (stats, starter weapon, bonus)
- [x] HUD: XP bar, level, run timer, kill counter, gold counter, weapon/passive loadout icons
- [x] Boss health bar + intro banners + event toasts
- [x] Pause menu (Esc): stats, loadout, audio toggles, restart/quit
- [x] Game over + victory screens with run stats and persisted best time
- [x] All fixed UI strings routed through the `L` string table (`scripts/ui/loc.gd`) —
      localization-ready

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
      enemy spawns, pickups, secret pickups, treasure goblin, boss kill, win path,
      death path. **Verified: SMOKE_OK, exit 0.**
- [x] Weapon-mechanic test (`-- --weapontest`): every weapon's level-specific
      mechanic is checked for stats, level-up card text and live gameplay.
      **Verified: WEAPON_OK (118 checks).**
- [x] Dev hotkeys (F1–F8) for testing: grant weapons, level up, spawn boss, nuke, etc.
- [x] Export presets for **Windows** (x86_64, embedded PCK) and **Linux** (x86_64)
      in `export_presets.cfg`
- [x] Balance pass from playtesting (HP curves, spawn density, boss difficulty —
      see changelog)
- [x] Meta-progression shop (spend gold on permanent upgrades)
- [x] More event variety + secret pickups
- [x] Localization-ready strings

### 10. Remaining ideas (post-completion backlog)
- [ ] Web export preset (needs WASM template + audio latency testing)
- [ ] Real translation files (CSV/PO) consuming the `L` table keys
- [ ] More heroes / weapon evolutions
- [ ] Steam/itch packaging pipeline

---

## Changelog

### 2026-11-29 — Enemy movement slowed to Vampire Survivors-style pacing

**Root cause**: base enemy speeds in `DB.ENEMIES` (34–112 px/s) plus a
difficulty speed multiplier growing to 1.32× made enemies close the gap too
quickly, leaving the player little breathing room.

**Changes**
- Scaled every enemy/boss base `spd` down by ~30% (×0.7): bats now ~52 px/s,
  crows ~78 px/s, golems ~22–32 px/s.
- Flattened the difficulty speed curve: `minf(1.2, 1.0 + 0.008 * minute)`
  instead of `minf(1.32, 1.0 + 0.012 * minute)`, so late-game speed pressure
  builds more gradually and caps lower.

**Verification**: smoke test still prints `SMOKE_OK`, exit 0.

### 2026-11-29 — Weapon level mechanics actually fire (bug fix)

**Root causes**
- `Weapon.lvl` was only ever assigned in `setup()`. `Main.apply_choice()` bumped
  `G.weapons[id]` and then called `refresh()`, which rebuilt the stats from the
  **stale** `lvl` — so a weapon never actually changed level in gameplay and
  **no** level-specific mechanic (both_sides, chain, ricochet, split, trail,
  nova, pulse_kb, slow, lob_return, splash_ignite, lifesteal, aoe) could ever
  reach `weapon.stats`. `refresh()` now re-reads the level from `G.weapons`
  (the run state is the single source of truth) and `apply_choice()` also
  pushes the new level into the node.
- `DB.weapon_upgrade_desc()` looked the milestone up with
  `w["levels"].has(str(to_lvl))`, but the `levels` tables use **integer** keys
  (`4: {...}`), so the lookup never matched and every level-up card fell back
  to the generic stat text. The lookup now accepts either key type.
- The Aura's Holy Pulse pushed foes with `stats["knockback"] * 2.5`, but the
  aura's knockback stat is **0** (it deals no knockback damage), so the pulse
  shoved nothing. It now uses its own shove value.
- Whip lifesteal healed a flat 2 HP on an 8% roll instead of a share of the
  damage dealt. It now heals `damage_dealt × lifesteal` on every hit.
- `Projectile.setup_proj()` did not reset `ricochet` / `lob_return` / `trail` /
  `weapon`. Since projectiles are pooled and reused across weapons, a recycled
  projectile kept the previous weapon's mechanic (a knife's ricochet on a
  fireball, a stale `weapon` reading another weapon's stats).

**Cards**
- Level-up cards now spell out the mechanic in words (e.g. *"Damage +18%,
  cooldown -5%, area +6%, Strikes both sides at once"*), including the
  percentage for slow/lifesteal and the pixel radius for explosions.
- Non-flag milestones get readable labels too: *"Attack area ×1.3, Re-hit
  interval ×0.75"* for the Boomerang's Lv6, *"Tick interval ×0.85"* for the
  Aura's Lv6, *"Orb radius ×1.2"* for the Sacred Orb's Lv5.
- Whip `whip_sides()` was extracted so the two-way lash is directly testable.

**Verification**
- New `scripts/tools/weapon_mechanic_test.gd` — a live-run harness that checks
  all 10 weapons on three layers: the flag reaches `DB.weapon_stats()` at the
  stated level (and not one level earlier), the live weapon node reports the
  same level, the card names the mechanic, and the mechanic **actually fires**
  in gameplay (whip slashes both sides, lightning chains, the axe explodes,
  the bolt splits, the fireball leaves a trail, ...).
- Run it with `godot --headless --path . -- --weapontest` → `WEAPON_OK`.
  The smoke test runs it too, so a regression fails the smoke test.
  **Verified: 118 checks pass, smoke test still prints SMOKE_OK, exit 0.**

### 2026-11-29 — Dedicated item icons, whip-crack sheet, smoke-test flake fixed

**Item icons (bug fix)**
- `DB.passive_icon_index()` returned 0–9 (row 0 = weapon art) instead of 10–19
  (row 1 = passive art), so every passive drew the weapon icon from the same
  column. It now offsets by the weapon row length.
- Added explicit id → file maps (`DB.WEAPON_ICON_FILES` / `DB.PASSIVE_ICON_FILES`)
  pointing at dedicated 16×16 PNGs in `assets/sprites/Weapons/Icons/`, plus
  `SpriteLib.icon_texture()` / `weapon_icon()` / `passive_icon()` helpers.
- HUD, level-up menu, shop and title screen now render the dedicated PNGs with
  `TEXTURE_FILTER_NEAREST`. All 20 icons verified pixel-identical to their
  `Icons_All_16px.png` atlas cell.

**Whip visual**
- Replaced the whip projectile art with a whip-crack sheet (768×40, 8×96×40);
  `PROJ_SHEETS["whip"]` now runs at 30 fps (267 ms total).
- `Fx.play_strip()` gained a `pivot_offset` parameter so the whip can be
  anchored at the player: handle sits on the body and the arc sweeps outward
  symmetrically (offset ±43, −2).
- **Whip now attacks where the player is facing**: `_fire_whip()` derives its
  slash side from `player.aim_dir.x` instead of the auto-alternating
  `_whip_side`. The whip rect and the sheet's `flip_h` pivot both follow the
  aim direction (right by default when aiming straight up/down). The
  `_whip_side` member was removed.

**Smoke-test flake (real bug, unrelated to the art work)**
- The boss-damage check in `--smoketest` was flaky (~50% failure). Root cause:
  the `clock` pickup collected in the pickups phase calls `freeze_all(5.0)`, and
  `Weapon._physics_process` returns early while frozen — so no weapon fired and
  the check reported `weapon_dmg=false` → `[smoke] FAIL` → **exit 1**.
- Fix: `Main.clear_freeze()` added; the smoke test clears the freeze before
  measuring weapon damage, and the wait is now condition-based (waits for the
  boss HP to actually drop) instead of a fixed 60-physics-frame count, which
  was also frame-rate dependent.
- **Verified: 8/8 consecutive `--smoketest` runs print `SMOKE_OK` and exit 0.**
  `--uishot` still writes all 7 PNGs to `%TEMP%\ui_shots` and exits 0.

**Level-up upgrade descriptions (bug fix)**
- `choice_desc()` returned the weapon's base flavor text (e.g. "Quick blades fly
  at the nearest foe.") for weapon upgrades, so the card never said what the
  level-up actually did — upgrades felt invisible, especially on levels with no
  explicit `levels` bonus (only the subtle +18% dmg / -5% cd / +6% area base
  scaling). Whip, knife and magic bolt were the most noticeable, but the issue
  affected every weapon.
- Added `DB.weapon_upgrade_desc(id, from_lvl)` which describes the benefit of
  upgrading to the next level (base scaling plus the explicit `levels` bonus,
  e.g. "Damage +18%, cooldown -5%, area +6%, Count +1"). `choice_desc()` now
  returns that for `"weapon"` kind; `"new_weapon"` still shows the base flavor
  text. All 10 weapons now communicate their upgrade benefit on the card.

**Exciting weapon upgrades (level 2–8 rework)**
- `weapon_stats()` now supports `flags` inside `levels`, so new mechanics can be
  granted by level-ups (previously only evolutions could grant flags).
- Added `DB.FLAG_DESC` — human-readable text for each behaviour flag, used by
  `weapon_upgrade_desc()` so level-up cards explain what a new mechanic does.
- **Whip**: Lv2 wider arc (area ×1.2) · Lv4 **Two-Way Lash** (slashes both
  sides at once, on top of the aim-direction change) · Lv5 area ×1.3 · Lv6
  **lifesteal** · Lv7 area ×1.3.
- **Lightning**: Lv4 **Double Strike** (every bolt hits twice) · Lv5 **Chain
  Lightning** (arcs to a 2nd nearby foe for 70% damage) · Lv6 +1 bolt · Lv8 +1
  bolt.
- **Aura**: Lv2 area ×1.2 · Lv3 **Holy Pulse** (2s shockwave that knocks foes
  back) · Lv4 area ×1.2 · Lv5 **Holy Ground** (slows foes inside by 30%) ·
  Lv6 faster ticks · Lv8 area ×1.2.
- **Sacred Orb**: Lv2/4/6/8 +1 orb · Lv5 **Wider Halo** (orbit radius ×1.2) ·
  Lv7 **Nova Pulse** (every 2.5s each orb bursts outward for 60% orb damage).
- **Knife**: Lv3 +1 blade (wider cone) · Lv5 **Ricochet** (blades bounce off the
  arena edges once) · Lv7 +2 blades.
- **Axe**: Lv3 +1 axe · Lv5 **Boomerang Return** (axes steer back to you after
  the apex for a second hit) · Lv6 **Explosive Impact** (60px blast on contact) ·
  Lv8 area ×1.4 + 2 pierce.
- **Holy Water**: Lv3 +1 flask · Lv5 **Longer Burn** (+1.5s pool duration) ·
  Lv6 **Splash Ignition** (burst scorches the impact point before the pool
  forms) · Lv7 area ×1.35.
- **Boomerang**: Lv3/5/8 +1 boomerang · Lv6 **Spiral Throw** (wider hit arc,
  re-hits 25% faster so it connects on both passes). Also made every
  projectile scale its hit radius with the owning weapon's `area`, so area
  upgrades now visibly widen projectiles.
- **Magic Bolt**: Lv2/4/8 +1 bolt · Lv5 **Split Bolt** (breaks into 2 seeking
  shards for 45% damage on the first hit) · Lv6 +1 pierce.
- **Fireball**: Lv3 +1 fireball · Lv4 **Burning Trail** (short fire patches
  along its flight path) · Lv5 +1 pierce · Lv6 **Firebomb** (60px blast on
  impact) · Lv7 area ×1.3.
- New behaviour flags added to `weapon.gd` / `projectile.gd`: `ricochet`,
  `lob_return`, `double_strike`, `chain`, `both_sides`, `split`, `nova`,
  `pulse_kb`, `trail`, `splash_ignite`. `aoe` and `slow` are now grantable by
  level-ups too. Trail patches use pooled-style `GroundPool` (self-freeing).
- Added `Enemy.apply_knockback()` / `Boss.apply_knockback()` so the aura's Holy
  Pulse shoves foes without dealing 0 damage or flashing them white.

> Note: Godot still prints `ObjectDB instances were leaked` / `resources still
> in use` warnings at exit in headless runs. These are pre-existing (present
> before this session), do not affect the exit code, and are not caused by the
> icon or whip changes.

### 2026-11-28 — Rename, balance pass, meta shop, events, localization

**Rename**
- Project renamed **VSSlopCore → Pixel Slop**: `project.godot` config/name,
  title screen logo, PROGRESS.md, AGENTS.md, DB header. Folder/scene paths kept.

**Balance pass (from playtest review)**
- Spawn timeline re-paced: early minutes thinned out (minute 0 rate 1.25→1.11/s),
  minute-5 surge cut from ~12.4/s to ~11.4/s effective, smoother ramp after;
  late game keeps pressure (minute 14 ~35.7/s effective, capped by MAX_ENEMIES).
- Global difficulty: HP scaling 0.55/min → 0.50/min (after-10 spike 0.6 → 0.55),
  damage scaling 0.07/min → 0.06/min, speed cap 1.35 → 1.32. Minute-15 trash HP
  multiplier drops from ~12.25× to ~11.25×.
- Event density trimmed: rings 16→14/20→18, rushes 30→26/24→22, swarms 40→36/44→40.
- Bosses: per-boss enrage thresholds added (Slime King 120s … Reaper 75s,
  Vampire Lord 95s; was a flat 150s for everyone); Demon Lord HP 4400→4800,
  Vampire Lord 7500→9000 so the finale lasts.
- Weapons: Knife cooldown 0.9→0.85; Lightning damage 30→34, cooldown 2.2→2.0;
  Holy Water tick damage 7→8; Aura tick damage 6→6.5; Boomerang damage 15→13
  (hits everything twice per throw).

**Meta-progression shop**
- New shop screen (UPGRADES button on the title screen): `total_gold` buys
  6 permanent upgrades × 5 ranks with escalating costs (DB.META_UPGRADES).
- Effects wired into `G.recalc_stats()` (Vigor/Power/Plating/Swiftness) and
  `G.new_run()` (Greed starting gold, Mastery starting weapon level).
- Purchases persist in the save file (`meta/upgrades`), `meta_changed` signal
  refreshes the shop live.

**New events & secret pickups**
- Treasure goblin event (4:45 and 13:30): gold Mimic that flees, harmless,
  escapes after 25s; killing it showers coins + 2 coin bags.
- Healing fountain event (5:30): one-use static pickup, heals 60% max HP,
  dries up after 45s.
- Elite wave event (12:30): 4 elites of the current minute's pool close in.
- Secret pickups as rare enemy drops (Luck-scaled): Golden Idol (+150 gold),
  Cursed Skull (50%: +300 gold / 50%: −20 HP).
- Smoke test hardening (found while verifying): fixed frame-count waits were
  flaky in headless (high FPS) and a queued level-up pausing the tree could
  freeze boss death animations and deadlock the win path. Waits are now
  condition-based (boss released / won / game over), level-up drains run
  before and during boss phases, god mode covers the exercise phases, and a
  meta-shop buy round-trip is verified (state restored afterwards so smoke
  runs never leave a purchase in the real save).

**Localization-ready strings**
- New `scripts/ui/loc.gd` (`L` class): single string table + `L.t()` / `L.f()`.
- All fixed UI strings (title, HUD, level-up, pause, end screen, shop, banners,
  toasts, choice texts) routed through it. DB item names/descriptions remain
  content data; swapping in Godot TranslationServer later won't touch call sites.

**Export**
- `export_presets.cfg` added: Windows Desktop (x86_64, embedded PCK, product
  name "Pixel Slop") and Linux (x86_64). Outputs to `build/`. Web preset
  intentionally deferred (backlog).

**Documentation**
- Added `GAMEDATA.md`: full data handbook transcribed 1:1 from `db.gd` —
  heroes, all 34 enemies, spawn timeline + effective rates, events, bosses,
  10 weapons + evolutions, passives, meta shop costs, pickups/drop rates,
  XP curve, projectile/FX sheets, controls and key constants.

### 2026-11-28 — Project kickoff
- Created `VSSlopCore` Godot 4.7 project.
- Imported Survivors Starter Kit assets (101 files) with nearest-neighbour pipeline.
- Studied `animations.json`: hero/enemy/boss sheet layouts, projectile strips,
  pickup strips, FX strips, icon atlas grid, tilesets.
- Defined architecture: autoloads (`G`, `Sfx`), static `DB` for all balance data,
  spatial-hash combat, pooled entities, code-built UI, procedural audio.
- Wrote this PROGRESS.md with the full feature checklist.
