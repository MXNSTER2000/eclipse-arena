# Eclipse Arena — Domain Glossary

*Last updated: 25 Juli 2026*

This file defines the ubiquitous language for the Eclipse Arena project. Terms marked **(code)** are internal identifiers; terms marked **(in-world)** are what characters/UI would use. Rules marked **(decision: ADR-0001)** reference an Architecture Decision Record.

---

## Core Concepts

### Player (in-world / code)
The robot protagonist controlled by the player. A **human consciousness in a robotic chassis** — cyber-ninja, agile, high-speed. Code identifier everywhere: \Player\, \player.gd\.

### Enemy (code) / Threat or Hostile (in-world)
Non-player hostile entities in the arena. Code umbrella: \enemy\. In-world labels for UI/dialogue: **Threat** or **Hostile**.

### Enemy Archetypes (code)
Fixed behavior kits, each with its own script:
- **Melee Enemy** (\enemy.gd\) — standard close-range attacker
- **Swarm Enemy** (\swarm_enemy.gd\) — 1 HP, fast, sine-wave movement
- **Ranged Enemy** (\anged_enemy.gd\) — kites and fires projectiles
- **Charger Enemy** (\charger_enemy.gd\) — telegraphs then charges
- **Mini-Boss** (\mini_boss.gd\) — multi-phase: Slam, Barrage, Summon, Berserk
- **Training Dummy** (\	raining_dummy.gd\) — invulnerable, for testing
### State & Damage Vocabulary

The Player is a **cyber-ninja** — human consciousness in a robotic chassis. The domain uses a dual vocabulary:

| Concept | Code term | In-world / UI term |
|---------|-----------|-------------------|
| Hit points | \health\ | Integrity |
| Taking damage | \	ake_damage()\ | Integrity loss / Breach |
| Restoring HP | \heal()\ | Repair / Restore |
| Death | \player_died\ | System Failure / Chassis Decommissioned |
| Pickup objects | \cyber_orb\ | Cyber Orb (stays — diegetic) |

**(Rationale:** Code stays in standard gamedev vocabulary for maintainability; UI/lore uses machine-appropriate terms for immersion.)

---

## Combat System

### Basic Cleave (code) / Cleave Combo (in-world)
The Player's primary attack: a 3-hit melee combo.
- Hit 1: 1.0x base damage
- Hit 2: 1.25x base damage
- Hit 3: 1.85x base damage, radial AoE finisher
- Stats: crit chance 25%, crit multiplier 2x

### Blade Spin (code & in-world)
Cooldown-based AoE spin attack. Primary source of **Dagger Marks**. Radius 190px, base damage 45, cooldown 5s.

### Dagger Marks (code & in-world)
Stacking debuff applied by Blade Spin (1–3 stacks). Consumed by **Enhanced Dash Slash** for bonus effects.

### Enhanced Dash Slash (code & in-world)
Consumes 1 Dagger Mark to perform a powered dash attack. Base damage 60, heals 3 HP (or 5 HP during Overclock), reduces Blade Spin cooldown by 1s.

### Cyber Overclock (code) / Overclock (in-world)
Ultimate hyper-mode. Duration 6s, cooldown 15s.
- +30% movement speed
- +40% attack speed (cooldown reduction)
- Fills 3 Dagger Marks
- Fires **Cyber Wave** projectiles (45 damage)
- 15% lifesteal
### Combat Loop (intended)

The Player's combat loop is a **builder-spender** economy where Overclock is the climax:

1. **Build phase** — Cleave Combo, Blade Spin (applies Dagger Marks), dash to survive
2. **Spend phase** — Enhanced Dash Slash (consumes Dagger Marks for burst damage + heal)
3. **Climax** — Overclock activates when gauge is full: supercharges everything, auto-applies Marks, adds lifesteal + Cyber Wave
4. **Reset** — Overclock expires, loop restarts

**Resource flow:**
- **Dagger Marks** → intermediate resource (spent by Dash Slash)
- **Combo kills** → builds toward Overclock gauge
- **Overclock gauge** → ultimate resource, triggers climax state

### Overclock Gauge (resource)

The Overclock Gauge is the ultimate resource that drives the combat climax. It fills from two sources:

| Source | Trigger | Amount | Intent |
|--------|---------|--------|--------|
| **Energy Orb** (primary) | Picking up a dropped orb | ~15% gauge | Rewards aggression (kill → drop → collect) |
| **Combo threshold** (secondary) | Reaching combo milestones (5, 10, 15...) | Small burst | Rewards skilled streak maintenance |

**(Rationale:** Dual path — casual players get Overclock through normal play; skilled players accelerate it via combo maintenance.)

---

## World & Setting

### Eclipse (the Corporation)
The megacorp that built the Player's chassis and runs the arena. The defining antagonist force of the world. Likely the source of the "Eclipse" brand name across technology, combat systems, and the tower itself.

### Eclipse Tower
The physical setting for the **Campaign** mode. A multi-floor structure the Player must climb — analogous to Arasaka Tower in *Cyberpunk 2077*. Each floor is a combat encounter progressing upward.

### Game Modes

#### Campaign Mode
Linear progression: ascend Eclipse Tower floor by floor. Between floors: upgrade terminal (Corpo Terminal), elevator hub, next floor. Includes floor scaling (FLOOR_HEALTH_BONUS, FLOOR_DAMAGE_BONUS) and persistent upgrades.

#### Endless Mode
Survival/horde mode in an arena setting. Wave-based enemy spawning with increasing difficulty. Separate from the tower climb — pure combat loop without campaign progression. Includes: kill combo, Flow State, boss milestones, and (planned) roguelike passive buffs.

#### Training Ground
Debug/test sandbox. Invulnerable dummy, no pressure — for learning combat and testing builds.
### Runner (the Player's chassis model)
The in-world designation for the Player's robotic chassis. Built by Eclipse Corp as a combat prototype. **Deemed a failure and discarded** — but the unit was fully functional. Now it climbs Eclipse Tower. (Reference inspiration: Alita: Battle Angel.)

### Player story hook
The Player is a **defective (discarded) Runner unit** that is actually fully operational. The campaign is a climb up Eclipse Tower — toward the top, toward answers, toward whatever discarded them.


---

## Skill Naming (Rebranded)

In-world skill names — what the Player (a discarded Runner unit) would see on their HUD. Code identifiers may differ.

| Gameplay name (old) | In-world name | Rationale |
|---------------------|---------------|-----------|
| Basic Cleave | **Ripper Cleave** | "Ripper" ties to the Runner chassis. 3-hit combo name. |
| Blade Spin | **Ripper Spin** | The AoE spin. Chosen over "Cyclone" — more edge, less MMO. |
| Dagger Marks | **Tag** | Corporate disposal lingo. Eclipse marks threats for termination. Short, scannable. |
| Enhanced Dash Slash | **Breach** | One word, punchy. Breach through a Tagged target. Cyber-security vibe. |
| Cyber Overclock | **Overclock** | Clean, keep it. Drop "Cyber". |
| Cyber Wave | **Runner Wave** | Personal signature — this is *your* attack. |

**(Rationale:** Mix of corporate protocol naming (Tag, Breach) and chassis-personal naming (Ripper Cleave, Ripper Spin, Runner Wave). Overclock stays as the ultimate — no qualifier needed.)

---


### The Core (tentative)
The entity at the top of Eclipse Tower. A central AI / mainframe (GLaDOS-style). The Runner climbs to reach it. Details TBD.

### The Pits (Endless Mode setting)
The holding pen / arena level of Eclipse Tower. Discarded Runner units fight here. In gameplay terms: **Endless Mode** — the survival/horde mode where discarded prototypes battle for survival.


**Campaign vs Endless:** Parallel modes, not sequential. Endless Mode (The Pits) exists in the lore as the discard-level arena, but is accessible from the main menu independently of the Campaign.
### Death & Respawn
When the Runner's chassis integrity reaches zero: **System Failure**. The screen displays "SYSTEM FAILURE — REBOOTING" and the run restarts. In-universe, the Runner unit cannot truly die — it reboots. Gameplay is a hard reset (no permadeath, no upgrade loss).

### Demo scope
- **Campaign mode** with 10 floors of Eclipse Tower
- **Core combat loop**: Ripper Cleave, Ripper Spin, Tag, Breach, Overclock
- **Overclock Gauge** fueled by kills + Energy Orbs
- **Enemy archetypes**: melee, ranged, swarm (at minimum)
- **Death**: hard reboot (SYSTEM FAILURE — REBOOTING)
- **End**: cliffhanger before full release


### Floor Clusters (Demo)
| Cluster | Floors | Theme | Vibe |
|---------|--------|-------|------|
| **The Underworks** | 1-4 | Sub-basement maintenance. Dark, tight corridors, steam pipes, flickering lights. | Industrial decay |
| **The Data Heart** | 5-7 | Server farms. Open arenas, glowing racks, cool blue/teal light. | Corporate clean |
| **The Lab** | 8-9 | R&D wing (Runner prototyping). Exposed wiring, test chambers. | Sinister science |
| **The Summit** | 10 | Antechamber to The Core. Minimalist, bright, sterile. | Cliffhanger |

### Enemies — In-World Identity

Enemies are primarily **Eclipse Security Units** (droids and drones deployed by the tower's automated defense). Other types exist in specific contexts:

| Archetype | In-world identity | Appears in |
|-----------|------------------|------------|
| Melee Enemy | Standard security droid (close-combat chassis) | Underworks, Data Heart, Lab |
| Swarm Enemy | Mass-produced micro-drone / failed test subject | Underworks, Lab |
| Ranged Enemy | Security droid (ranged/patrol chassis) | Data Heart, Lab |
| Charger Enemy | Heavy security droid (takedown chassis) | Underworks, Lab |
| Mini-Boss | High-clearance security unit / escaped lab experiment | Lab (floor 9) |

### Upgrades (Pre-installed, Locked)
(decision: ADR-0002)  with full combat specifications — but the Corp locked these capabilities via **firmware restrictions**. "Upgrades" are actually the Runner jailbreaking its own protocols.

The **Corpo Terminal** (located in the elevator between floors) is where the Runner hacks its own body. It may feature **minigames** as part of the jailbreak process.

**Lore implication:** Every upgrade is the Runner *reclaiming what was already theirs*. This reinforces the discarded-prototype narrative — Eclipse thought the Runner was a failure, but the full combat suite was always there, just locked.

### Combo Streak — Redline
When the Runner reaches 5 consecutive kills, **Redline** activates: +15% movement speed for the combo's duration. Named after redlining an engine — pushing the chassis to its limit. Short, corporate, machine-appropriate.

**Code reference:** Currently called "Flow State" in code. Rename to "Redline" for UI/lore consistency.

### Overclock Cell (pickup)
The in-world name for Energy Orbs. Battery/power units that fuel the Overclock gauge. When collected: fills ~15% of the gauge. Visual: a glowing cell that the Runner absorbs.




