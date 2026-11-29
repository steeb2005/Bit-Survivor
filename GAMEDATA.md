# Pixel Slop — Game Data Reference

Complete data handbook: enemies, waves, bosses, weapons, projectiles, passives,
upgrades, pickups, drops and all the numbers in between.

| Document control | |
|---|---|
| Game | Pixel Slop (folder: `VSSlopCore`) |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Source of truth | `scripts/data/db.gd` (this doc transcribes it 1:1) |
| Last updated | 2026-11-28 — matches balance pass of 2026-11-28 |

> Every value below is read straight from `scripts/data/db.gd` and the systems
> that consume it (`enemy_spawner.gd`, `main.gd`, `game.gd`, `boss.gd`,
> `enemy.gd`, `pickup.gd`). If DB changes, update this file.

---

## Contents

1. [The run at a glance](#1-the-run-at-a-glance)
2. [Heroes](#2-heroes)
3. [Global difficulty scaling](#3-global-difficulty-scaling)
4. [Enemy roster (34)](#4-enemy-roster-34)
5. [Spawn waves (timeline)](#5-spawn-waves-timeline)
6. [Special events](#6-special-events)
7. [Bosses](#7-bosses)
8. [Weapons & evolutions](#8-weapons--evolutions)
9. [Passives](#9-passives)
10. [Level-up system](#10-level-up-system)
11. [Meta-progression shop](#11-meta-progression-shop)
12. [Pickups & drops](#12-pickups--drops)
13. [XP & leveling curve](#13-xp--leveling-curve)
14. [Projectiles & FX sheets](#14-projectiles--fx-sheets)
15. [Controls & dev hotkeys](#15-controls--dev-hotkeys)
16. [Key constants](#16-key-constants)

---

## 1. The run at a glance

- **Goal:** survive **15 minutes** and kill the **Vampire Lord** (final boss at 15:00) to win. Dying = game over.
- **Runtime:** weapons fire automatically; you only move and pick upgrades.
- **Biomes** (random per run): Grass 40% · Dungeon 25% · Snow 20% · Sand 15%.
- **Progression:** collect XP gems → level up → pick 1 of 3 upgrades (weapons / passives / bonuses). Max **6 weapons + 6 passives**.
- **Gold** earned during a run is banked permanently (`total_gold`) and spent in the title-screen **UPGRADES** shop.
- **Hard caps:** 420 enemies alive at once; 340 loose XP gems (older ones merge).

---

## 2. Heroes

| Hero | Base HP | Bonus | Starter weapon |
|---|---|---|---|
| **Knight** | 110 | +1 Armor | Whip |
| **Wizard** | 90 | +10% Area | Magic Bolt |
| **Ranger** | 100 | +10% Move Speed | Knife |
| **Cleric** | 105 | +0.3 HP/s Regen | Holy Water |

Shared base stats before bonuses: **130 move speed**, 0 armor, 0 regen, **60 pickup (magnet) radius**, 5% crit chance, 0.45s i-frames after each hit.

---

## 3. Global difficulty scaling

All enemies (not bosses) multiply their DB stats by these factors as the run
timer advances (`DB.difficulty(minute)`):

- **HP** = `1 + 0.5·m + max(0, m−10)·0.55`
- **Damage** = `1 + 0.06·m`
- **Speed** = `min(1.32, 1 + 0.012·m)`

| Minute | HP × | DMG × | SPD × |
|---:|---:|---:|---:|
| 0 | 1.00 | 1.00 | 1.00 |
| 2 | 2.00 | 1.12 | 1.02 |
| 4 | 3.00 | 1.24 | 1.05 |
| 5 | 3.50 | 1.30 | 1.06 |
| 7 | 4.50 | 1.42 | 1.08 |
| 10 | 6.00 | 1.60 | 1.12 |
| 12 | 8.10 | 1.72 | 1.14 |
| 14 | 10.20 | 1.84 | 1.17 |
| 15 | 11.25 | 1.90 | 1.18 |

The HP curve is deliberately gentle before minute 10, then spikes — the late
game is about clear speed, the mid game about not getting surrounded.

---

## 4. Enemy roster (34)

Base stats before difficulty scaling. XP is the raw value the drop system
splits into gems. All sprites: `assets/sprites/Enemies/Enemy_<Name>.png`.

| Enemy | HP | Speed | Damage | XP | Notes |
|---|---:|---:|---:|---:|---|
| Rat | 5 | 88 | 4 | 1 | swarm filler, rush event |
| Bee | 4 | 100 | 4 | 1 | fastest trash tier, swarm event |
| Wisp | 5 | 95 | 5 | 1 | ring event |
| Worm | 6 | 80 | 5 | 1 | defined but **not in any timeline pool** (dev-only) |
| Spider | 6 | 92 | 6 | 1 | |
| Bat | 8 | 75 | 5 | 1 | ring event at 2:00 |
| Skull | 8 | 68 | 6 | 1 | sprite reused for the Cursed Skull secret pickup |
| Slime | 12 | 48 | 6 | 1 | |
| Shroom | 14 | 42 | 7 | 1 | |
| Imp | 10 | 108 | 7 | 2 | swarm event at 14:30 |
| Crow | 8 | 112 | 6 | 2 | fastest enemy in the game |
| Eyeball | 10 | 96 | 8 | 2 | |
| Jellyfish | 11 | 86 | 8 | 2 | |
| Crab | 12 | 52 | 8 | 2 | |
| Jelly_Cube | 16 | 40 | 8 | 2 | |
| Candle | 10 | 58 | 7 | 2 | |
| Snowman | 15 | 46 | 9 | 2 | |
| Pumpkin | 14 | 50 | 9 | 2 | |
| Skeleton | 20 | 66 | 8 | 2 | ring event at 6:00 |
| Zombie | 22 | 58 | 9 | 2 | |
| Goblin | 18 | 78 | 9 | 2 | rush event at 7:00 |
| Ghost | 20 | 60 | 10 | 3 | 75% alpha (semi-transparent) |
| Snake | 20 | 74 | 9 | 3 | |
| Flame_Skull | 12 | 90 | 11 | 3 | |
| Cultist | 26 | 62 | 11 | 3 | rush event at 11:30 |
| Grimoire | 28 | 55 | 10 | 3 | |
| Mimic | 35 | 70 | 13 | 4 | base for the **Treasure Goblin** variant |
| Toad | 40 | 48 | 12 | 4 | |
| Cactus | 44 | 36 | 12 | 4 | |
| Biter_Plant | 48 | 34 | 13 | 4 | slowest enemy in the game |
| Mummy | 70 | 40 | 14 | 6 | |
| Beetle | 84 | 44 | 13 | 6 | |
| Magma_Slime | 98 | 46 | 16 | 8 | |
| Crystal_Golem | 112 | 32 | 18 | 8 | tankiest trash |

**Elite variants** — see §5: HP ×12, damage ×1.5, speed ×0.9, +50 XP, scale ×1.45, guaranteed chest drop.

---

## 5. Spawn waves (timeline)

One wave entry per run minute (`DB.TIMELINE`). `interval` = seconds between
spawn ticks, `batch` = enemies per tick, `pool` = what can spawn. Spawns appear
on a ring ~400–440 px off-screen around the player.

**Stacking rule:** a new line activates each minute and the **4 most recent
lines stay active** (VS-style), so pressure = sum of the last 4 lines'
`batch/interval`. The final entry repeats forever after minute 14.

| Min | Interval | Batch | Pool | ≈ total rate/s |
|---:|---:|---:|---|---:|
| 0 | 1.80 | 2 | Bat, Rat, Slime | 1.1 |
| 1 | 1.60 | 2 | + Skull | 2.4 |
| 2 | 1.45 | 3 | + Zombie, Shroom | 4.4 |
| 3 | 1.30 | 3 | Skeleton, Spider replace Shroom | 6.7 |
| 4 | 1.20 | 3 | Goblin, Wisp, Bee enter; Bat leaves | 8.1 |
| 5 | 1.10 | 3 | Ghost, Imp, Crab enter | 9.6 |
| 6 | 1.05 | 4 | Cultist, Crow, Snake enter | 11.4 |
| 7 | 1.00 | 4 | Mummy, Candle, Grimoire enter | 13.0 |
| 8 | 0.95 | 5 | Toad, Eyeball, Cactus, Jellyfish enter | 15.8 |
| 9 | 0.90 | 5 | Flame_Skull, Mimic, Biter_Plant, Pumpkin enter | 18.6 |
| 10 | 0.85 | 5 | Crystal_Golem, Jelly_Cube, Snowman, Beetle enter | 20.7 |
| 11 | 0.80 | 6 | Magma_Slime enters; Toad-type mix | 24.2 |
| 12 | 0.75 | 6 | Heavy golem/slime/cultist mix | 26.9 |
| 13 | 0.70 | 7 | Everything heavy at once | 31.4 |
| 14+ | 0.65 | 8 | Max mix (8 types) | 37.8* |

\* Capped hard by `MAX_ENEMIES = 420` alive.

**Elites:** from minute 2 onward, one **elite** spawns every **45s** — a random
enemy from the current minute's pool with HP ×12, damage ×1.5, speed ×0.9,
+50 XP, bigger scale, and a **guaranteed chest** drop. Announcement: "An ELITE
\<NAME\> appears!"

---

## 6. Special events

One-shot timed events (`DB.EVENTS`, dispatched by `enemy_spawner.gd`):

| Time | Type | What happens |
|---:|---|---|
| 2:00 | Ring — 14 **Bats** | Surround the player at 300 px, fade-in spawn |
| 4:00 | Rush — 26 **Rats** | A line charges in from one random side |
| 5:30 | **Healing Fountain** | One-use fountain appears ~220 px away; heals 60% max HP on touch; dries up after 45s |
| 6:00 | Ring — 18 **Skeletons** | |
| 7:00 | Rush — 26 **Goblins** | |
| 7:25 | **Treasure Goblin** | Gold Mimic flees at ~1.9× speed, harmless; kill it (~35% of scaled HP) for 6 coins + 2 coin bags; escapes after 25s |
| 9:00 | Swarm — 36 **Bees** | Field spawns around the player |
| 10:00 | Ring — 18 **Wisps** | |
| 11:30 | Rush — 22 **Cultists** | |
| 12:00 | **Boss — The Reaper** | First hunter (skipped if another boss is alive) |
| 12:30 | **Elite Wave** | 4 elites from the current minute's pool close in from all sides |
| 13:30 | **Treasure Goblin** | Second chance at the payday |
| 14:00 | **Boss — The Reaper** | Second hunter |
| 14:30 | Swarm — 40 **Imps** | |

---

## 7. Bosses

Stats are absolute — bosses do **not** use the difficulty multipliers. They
chase, then telegraph (white flash, 0.5s) → **lunge** at 4.5× speed (contact
damage ×1.6 during lunge) → 1.2s cooldown. On **enrage** (alive too long):
speed ×1.6, damage ×1.3, banner + roar. Killing a boss drops gems + a chest +
a coin bag.

| Boss | At | HP | Speed | Damage | XP | Enrage after | Scale |
|---|---:|---:|---:|---:|---:|---:|---:|
| SLIME KING | 5:00 | 900 | 46 | 14 | 60 | 120s | 1.6 |
| ANCIENT TREANT | 8:00 | 1,700 | 40 | 18 | 80 | 115s | 1.7 |
| STONE GOLEM | 11:00 | 2,800 | 34 | 22 | 100 | 110s | 1.8 |
| DEMON LORD | 13:00 | 4,800 | 52 | 26 | 130 | 100s | 1.8 |
| THE REAPER | 12:00 & 14:00 (events) | 3,200 | 96 | 30 | 120 | 75s | 1.5 |
| **VAMPIRE LORD** | 15:00 | 9,000 | 60 | 34 | 200 | 95s | 2.0 |

**Vampire Lord** is `final` — killing it instantly wins the run, even before
15:00 on the clock. If a boss is still alive when the next one is scheduled,
the schedule waits. Bosses spawn ~480 px off-screen with a roar, banner and
boss music crossfade.

---

## 8. Weapons & evolutions

10 weapons, max **level 8**, max **6 slots**. All fire automatically.

**Per-level scaling (every weapon):** damage **+18%/lvl**, cooldown **−5%/lvl**,
area **+6%/lvl**. At level 8: ×2.26 damage, ×0.65 cooldown, ×1.42 area.
On top of that, each weapon has fixed level milestones (count/pierce are
**added**, duration **added**, everything else **multiplies**). A milestone can
also unlock a **behaviour flag** (a new mechanic rather than a number) — those
are bolded below and are spelled out on the level-up card.

**Evolutions:** at weapon level 8 **+ owning the linked passive** (any rank),
the next level-up can offer the evolution (high weight). Evolving applies the
`evo` multipliers/flags and replaces further upgrades for that weapon.

| # | Weapon | Behavior | Dmg | CD | Base extras | Level milestones |
|---:|---|---|---:|---:|---|---|
| 1 | **Knife** | Fires at nearest foe | 8 | 0.85 | speed 520, pierce 1, life 1.1s, kb 40 | L3 +1 count · L5 **ricochets off the arena edges** · L7 +2 count |
| 2 | **Axe** | Lobbed arc | 24 | 1.60 | speed 420, pierce 3, life 2.2s, kb 130 | L3 +1 count · L5 **flies back to you after the apex** · L6 **explodes on impact (60px)** · L8 area ×1.4, +2 pierce |
| 3 | **Lightning** | Random strikes on-screen | 34 | 2.00 | area 1.0, kb 100 | L4 **each bolt strikes twice** · L5 **chains to a 2nd nearby foe** · L6 +1 count · L8 +1 count |
| 4 | **Whip** | Melee slash beside you | 13 | 1.15 | area 1.0, kb 160 | L2 area ×1.2 · L4 **strikes both sides at once** · L5 area ×1.3 · L6 **8% lifesteal** · L7 area ×1.3 |
| 5 | **Holy Water** | Lobbed flask → burning pool | 8 / tick | 2.60 | area 1.0, pool 3.5s, tick 0.4s, kb 0 | L3 +1 count · L5 +1.5s duration · L6 **bursts on impact before the pool forms** · L7 area ×1.35 |
| 6 | **Boomerang** | Out and back, re-hits | 13 | 1.50 | speed 460, pierce 99, life 3.0s, re-hit 0.45s | L3 +1 count · L5 +1 count · L6 **area ×1.3 + re-hit interval ×0.75** · L8 +1 count |
| 7 | **Sacred Orb** | Permanent orbiting orbs | 11 / contact | — | 2 orbs, orbit r 56, spin 2.4, re-hit 0.55s | L2/L4/L6/L8 each +1 orb (→ 6 total) · L5 radius ×1.2 · L7 **orbs emit periodic nova pulses** |
| 8 | **Magic Bolt** | Homing bolts | 12 | 1.10 | 2 bolts, speed 330, pierce 1, life 2.2s | L2 +1 count · L4 +1 count · L5 **splits into shards on the first hit** · L6 +1 pierce · L8 +1 count |
| 9 | **Aura** | Damaging field around you | 6.5 / tick | — | radius 52, tick 0.55s | L2/L4/L8 area ×1.2 · L3 **pulses knock foes back** · L5 **slows foes inside to 70%** · L6 tick ×0.85 |
| 10 | **Fireball** | Piercing flame bolt | 32 | 2.00 | speed 380, pierce 2, life 1.6s, kb 110 | L3 +1 count · L4 **leaves a burning trail behind it** · L5 +1 pierce · L6 **explodes on impact (60px)** · L7 area ×1.3 |

### Evolutions (level 8 + linked passive)

| Weapon → Evolution | Requires | Effect | Special |
|---|---|---|---|
| Knife → **Blade Storm** | Might | dmg ×1.35, +2 count, +2 pierce | — |
| Axe → **Reaper's Edge** | Luck | dmg ×1.5, area ×1.5, +2 count, +4 pierce | — |
| Lightning → **Thunderstorm** | Cooldown | dmg ×1.5, +2 count, area ×1.5 | — |
| Whip → **Bloody Tear** | Armor | dmg ×1.7, area ×1.3 | **8% lifesteal** |
| Holy Water → **Deluge** | Max HP | dmg ×1.4, area ×1.6, +2.0s duration, +2 count | — |
| Boomerang → **Twin Fangs** | Move Speed | dmg ×1.4, +3 count | — |
| Sacred Orb → **Guardian Angels** | Magnet | +2 orbs, area ×1.4, spin ×1.4 | — |
| Magic Bolt → **Arcane Torrent** | Growth | dmg ×1.4, +2 count, +2 pierce | — |
| Aura → **Sanctuary** | Regen | area ×1.6, dmg ×1.4 | **slows enemies to 45%** |
| Fireball → **Inferno** | Area | dmg ×1.3, area ×1.3, +2 pierce | **70 px explosion AoE** |

---

## 9. Passives

10 passives, max **rank 5** each, max **6 slots**. Icons row 2 of
`Icons_All_16px.png`.

| Passive | Effect per rank | At rank 5 |
|---|---|---|
| **Might** | +12% damage | +60% |
| **Armor** | −1 damage taken (flat, after i-frames) | −5 |
| **Max HP** | +25 max health | +125 |
| **Regen** | +0.3 HP/s | +1.5 HP/s |
| **Move Speed** | +8% movement speed | +40% |
| **Magnet** | +25% pickup radius (base 60) | ×2.25 range |
| **Cooldown** | −6% weapon cooldowns (multiplicative with weapon levels) | −30% |
| **Area** | +10% attack area | +50% |
| **Luck** | +3% crit chance, better drops & rerolls | +15% crit |
| **Growth** | +8% XP gained | +40% |

**Crit:** base 5% + 3% per Luck rank; crits roll from Luck-scaled chances and
show bigger damage numbers.

---

## 10. Level-up system

- XP fills a bar; each level queues a choice screen (tree pauses, multiple
  level-ups queue up).
- **3 offers** drawn by weighted sampling, no duplicates:
  - Upgrade an owned weapon — weight **3.0** (0.6 if it's level 8 but its evolution isn't available)
  - New weapon (if < 6 slots) — **1.6**
  - Upgrade an owned passive — **2.2**
  - New passive (if < 6 slots) — **1.4**
  - **Evolution** (weapon at L8 + linked passive owned, not yet evolved) — **4.0**
- **Reroll** (button or `R`): 1 base reroll + 1 per 2 Luck ranks, refreshed each run.
- **Skip:** bank the level for nothing.
- If every slot is maxed, you get bonus picks instead: **Feast** (heal 40% max HP),
  **Treasure** (+25 gold), **Vitality** (+10 max HP, permanent for the run).
- **Chests** (elites/bosses) instantly apply the first choice of a fresh roll.
- **Upgrade cards name the mechanic.** A weapon upgrade card lists the
  automatic per-level growth (damage / cooldown / area) plus the milestone at
  the level being reached — e.g. picking a Whip at Lv3 reads *"Damage +18%,
  cooldown -5%, area +6%, Strikes both sides at once"*. Behaviour milestones are
  spelled out in words, never as a raw flag name.

---

## 11. Meta-progression shop

Open with **UPGRADES** on the title screen. Spends `total_gold` (persisted in
`user://savegame.cfg`). Cost of the next rank = `base_cost + cost_step ×
current rank`. All upgrades max **rank 5**; effects apply every run, forever.

| Upgrade | Effect / rank | Costs (rank 1→5) | Total to max |
|---|---|---|---:|
| **Vigor** | +10 max HP | 40 / 85 / 130 / 175 / 220 | 650 |
| **Power** | +4% damage | 60 / 120 / 180 / 240 / 300 | 900 |
| **Plating** | +1 armor | 80 / 150 / 220 / 290 / 360 | 1,100 |
| **Swiftness** | +3% move speed | 50 / 100 / 150 / 200 / 250 | 750 |
| **Greed** | +15 starting gold | 30 / 65 / 100 / 135 / 170 | 500 |
| **Mastery** | Starting weapon +1 level | 100 / 190 / 280 / 370 / 460 | 1,400 |

Maxing everything costs **5,300 gold**. Typical run income: ~150–400 gold
(see §12), so a full max-out is roughly 15–30 runs.

---

## 12. Pickups & drops

All sprites 16×16, 4-frame strips in `assets/sprites/Pickups/`.

### XP gems
| Gem | XP | Looks |
|---|---:|---|
| Blue | 1 | small |
| Green | 3 | small |
| Red | 10 | small |
| Purple | 50 | big (×1.5 scale) |

Enemies drop their XP split into at most 6 gems (largest tiers first). Gems
merge when > 340 are loose. Pulled by magnet radius; the **Magnet pickup**
yanks every gem on the field.

### Consumables
| Pickup | Effect | Drop chance (per kill) |
|---|---|---|
| Coin | +1–3 gold | 8% + 2% per Luck rank |
| Coin Bag | +25 gold | from bosses/goblin |
| Heart | +30 HP | 1.2% + 0.4% per Luck rank |
| Meat | +60 HP | 0.8% + 0.2% per Luck rank |
| Magnet | Pull all gems | 0.1% each (shared pool, see below) |
| Bomb | 250 damage in 420 px + knockback | ″ |
| Clock | Freeze all enemies 5s | ″ |

The three specials share one 0.3% roll (`magnet` / `bomb` / `clock` chosen
evenly). **Elites** always drop a **Chest** (instant upgrade). **Bosses** drop
gems + chest + coin bag.

### Secret pickups (rare, Luck-boosted)
| Pickup | Effect | Drop chance |
|---|---|---|
| **Golden Idol** | +150 gold, sparkle burst | 0.2% + 0.05% per Luck rank |
| **Cursed Skull** | 50%: +300 gold · 50%: −20 HP (gamble) | 0.2% + 0.05% per Luck rank |

### Event objects
| Object | Effect |
|---|---|
| **Healing Fountain** | Touch once: heal 60% max HP; despawns after 45s with a toast |
| **Treasure Goblin** | Gold-tinted Mimic, flees, harmless, 25s escape timer; death drops 6 coins + 2 coin bags (56–68 gold) |

---

## 13. XP & leveling curve

XP needed to go from level L to L+1: `4 + 7·(L−1) + 0.9·(L−1)^1.9`
(multiplied by your Growth bonus on gain).

| Level | XP to next | | Level | XP to next |
|---:|---:|---|---:|---:|
| 1 | 4 | | 15 | 237 |
| 2 | 11 | | 20 | 379 |
| 5 | 44 | | 25 | 549 |
| 10 | 125 | | 30 | 747 |

A typical winning run ends around **level 25–35** depending on Growth and kill
rate. Level-ups queue — pick through them one at a time.

---

## 14. Projectiles & FX sheets

All horizontal strips, 4 frames @ 10 fps (FX @ 12 fps), from
`assets/sprites/Weapons/Projectiles/` and `/Effects/`.

| Sheet key | File | Cell | Used by |
|---|---|---|---|
| knife | `Proj_Knife.png` | 16×16 | Knife |
| axe | `Proj_Axe.png` | 16×16 | Axe |
| boomerang | `Proj_Boomerang.png` | 16×16 | Boomerang |
| flask | `Proj_Holy_Water_Flask.png` | 16×16 | Holy Water (thrown flask) |
| holy_flames | `Proj_Holy_Water_Flames.png` | 32×16 | Holy Water (ground pool) |
| lightning | `Proj_Lightning.png` | 16×32 | Lightning strike |
| whip | `Proj_Whip.png` | 32×16 | Whip slash |
| orbit | `Proj_Orbit_Orb.png` | 16×16 | Sacred Orb |
| bolt | `Proj_Magic_Bolt.png` | 16×16 | Magic Bolt |
| aura | `Proj_Aura.png` | 32×32 | Aura field |
| fireball | `Proj_Fireball.png` | 14×12 | Fireball |

FX: `hit_spark` (16²), `poof` (16²), `explosion` (32²), `level_up` (32²),
`heal` (16²), `sparkle` (16²). Character sheets are 16×16 cells for
heroes/enemies, 32×32 for bosses, one animation per row
(hero: Idle/Walk/Hit/Death · enemy: Move/Hit/Death · boss: Move/Attack/Hit/Death).

Weapon/passive icons: `Icons_All_16px.png`, 10 columns — row 0 weapons
(knife, axe, lightning, whip, holy_water, boomerang, orbit, bolt, aura,
fireball), row 1 passives (might, armor, max_hp, regen, move_speed, magnet,
cooldown, area, luck, growth).

---

## 15. Controls & dev hotkeys

| Input | Action |
|---|---|
| WASD / arrows / left stick | Move |
| *nothing* | Weapons fire automatically |
| `ESC` / `P` | Pause menu |
| `1`–`9` | Pick level-up option |
| `R` | Reroll level-up choices |

Dev hotkeys (in-run):

| Key | Effect |
|---|---|
| F1 | Grant all weapons + passives (level 2) |
| F2 | Dump 3× current level's XP |
| F3 | Spawn boss (cycles through all 6) |
| F4 | Wipe screen (99999 damage to all enemies) |
| F5 | Bomb |
| F6 | Freeze 5s |
| F7 | Toggle god mode |
| F8 | +100 gold |

Headless test modes: `-- --smoketest` (full flow, prints SMOKE_OK),
`-- --demofight`, `-- --demoend`.

---

## 16. Key constants

| Constant | Value | Where |
|---|---:|---|
| Max weapons | 6 | `DB.MAX_WEAPONS` |
| Max passives | 6 | `DB.MAX_PASSIVES` |
| Passive max rank | 5 | `DB.PASSIVE_MAX` |
| Weapon max level | 8 (then evolution) | `weapon_stats()` |
| Max enemies alive | 420 | `DB.MAX_ENEMIES` |
| XP gem soft cap | 340 | `DB.GEM_SOFT_CAP` |
| Base move speed | 130 | `game.gd recalc_stats()` |
| Base pickup radius | 60 | `game.gd recalc_stats()` |
| Player i-frames | 0.45s | `player.gd` |
| Enemy contact cooldown | 0.55s | `enemy.gd` |
| Boss lunge | 4.5× speed, ×1.6 contact dmg | `boss.gd` |
| Elite multiplier | HP ×12, dmg ×1.5, spd ×0.9, +50 XP | `enemy.gd` |
| Elite timer | 45s from minute 2 | `enemy_spawner.gd` |
| Run length | 15:00 (win = kill Vampire Lord) | `BOSS_SCHEDULE` |
| View | 1280×720, zoom 2, canvas stretch | `project.godot` |

---

*Generated from the codebase on 2026-11-28. For the development history see
[PROGRESS.md](PROGRESS.md); for agent rules see [AGENTS.md](AGENTS.md).*
