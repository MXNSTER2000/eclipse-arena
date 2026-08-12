# Eclipse Arena — Game Design Document

**Primary reference:** *Hades* (Supergiant Games, 2020)
**Engine:** Godot 4.7
**Platform:** Desktop (Windows) + Mobile layout already supported
**Dev capacity:** Solo, full-time
**Status:** Draft v1 — 13 Aug 2026
**Related docs:** `CONTEXT.md` (domain language), `PROJECT_SUMMARY.md` (balance reference), `docs/adr/*` (decisions)

---

## 1. Elevator Pitch

> You are a **Runner** — a discarded cyber-ninja chassis built by Eclipse Corp that refuses to
> power down. Climb Eclipse Tower, floor by floor, hacking your own locked firmware to reclaim
> the combat suite Eclipse deemed a failure. System Failure is not the end — the Runner reboots,
> wiser and stronger, until it reaches **The Core**.

A fast, readable, top-down cyberpunk hack-and-slash built on a **single deep moveset**, structured
as a **room-based roguelike run** (the Campaign becomes the spine) with a tiny **meta-progression
loop** between runs. **Hades' structure, Eclipse Arena's body.**

---

## 2. Design Pillars

Everything in scope serves these five pillars. Any feature that doesn't serve them is cut.

| # | Pillar | What it means | Hades source |
|---|--------|---------------|--------------|
| P1 | **One kit, mastered** | The whole combat game is one moveset with 6 moves. Depth comes from mastery, not content. | 6 weapons, but a single hero |
| P2 | **Death is progress** | System Failure always returns you to the Hub with something banked. Failure never wastes a run. | Fated death, narrative rewards |
| P3 | **Readability over spectacle** | Enemies telegraph, hits read clearly, arena is always legible. The player always knows why they took damage. | Room/monster readability |
| P4 | **Fight in bursts** | Combat loops are 20–40s of intensity between short choices (pick a reward, pick a module). No 5-minute slogs. | Short chamber structure |
| P5 | **The suit is the build** | Build variety comes from **cyber modules** that remix the same kit — not from grinding stats. | Boons remix a kit |

**Anti-pillars (explicitly NOT in scope):**
- No open world, no exploration.
- No gear/weapons loot table.
- No romance/companion web (single NPC voice suffices).
- No online, no matchmaking.
- No content treadmill — replay comes from mastery + escalation, not infinite drops.

---

## 3. The Hades Benchmark — What We Steal, What We Won't

Used as the scoping yardstick, not a checklist.

| Hades element | Hades amount | Eclipse Arena decision |
|---------------|--------------|------------------------|
| **Run length** | ~30–45 min full escape | **20–25 min** per ascent (shorter: content density is the bottleneck) |
| **Biomes** | 4 rooms-biomes (Tartarus → Styx) | **4 themed bracket-floors** already in lore: Underworks, Data Heart, Lab, Summit |
| **Bosses** | 1 guardian per biome | **2 total** for v1 (Lab mini-boss reuse + Summit final boss). Biome guardians = phase 2 |
| **Player weapons** | 6 weapons × 4 aspects | **1 kit** + Modules that remix it (P5). Never build a 2nd weapon in v1 |
| **Boon gods** | 9 gods + duos + legendaries | **3 module donors** (see §8), no duos in v1 |
| **Meta tree** | Mirror of Night + Keepsakes + fated list | **1 meta tree** (Jailbreak Protocols), see §9 |
| **Currencies** | ~6 (darkness, gems, keys, obols, blood, nectar) | **3**: Orbs (combat), Code Fragments (in-run), Cores (meta). That's it |
| **Run reward gating** | Every chamber exit shows next reward | Every floor-end shows next reward — same cheap-to-build hook |
| **Death screen** | Death → House, narrative advances | Death → System Failure → Reboot → Hub, Cores banked |
| **Optional difficulty** | Pact of Punishment / Heat (0–64) | **Threat Protocol** (§10) — modular, cheap, high replay value |
| **Voice / writing volume** | 20k+ lines | **1 terminal voice + flavor popups**. Writing budget is near-zero |

### 3.1 Design lessons explicitly adopted from Hades
1. **Failure that respects the player's time** — every death banks Cores; the next run is strictly stronger (± luck).
2. **Choices are shown before they're made** — the player always sees the floor's reward before entering.
3. **Simple upgrades that combine in non-obvious ways** give thrill of discovery — Modules must *change how a move feels*, not tick a stat.
4. **Enemies that interrupt flow without decisions are speed bumps** — no instant-kill cheese, no un-dodgeable spam; every enemy has a readable answer.
5. **The best builds feel *invented*** — module pools must be small enough that a combination feels like the player's idea.

---

## 4. Core Loops

### 4.1 Moment-to-moment (seconds)
```
Move (WASD / click-to-move) → Read the crowd → Place hits
    Basic (Ripper Cleave 3-hit) / Ripper Spin (apply Tag) / Breach (consume Tag)
    Dash (3 charges, i-frames) / Parry (F) / Execution (low-HP gut check)
    Handle Overclock gauge → pop Overclock at climax
```
Combat beats are 2–5s. A floor encounter is 20–40s. This cadence is fixed — do not add moves.

### 4.2 Run loop (minutes) — The Ascent
```
Elevator exits onto Floor N → cleared when all Threats (enemies) die at floor-end gate
→ pick reward at gate (Code Fragment pick, or Orb/Heal, or Core)
→ brief walk to elevator → next floor
Death at any point → SYSTEM FAILURE → Reboot → Hub
Reach Floor 10 (Summit) → Final Boss → Ascent complete (then Threat Protocol for replays)
```

**Flow per biome bracket (target pacing):**

| Bracket | Floors | Encounters | Pacing note |
|---------|--------|------------|-------------|
| Underworks (F1–3) | 3 | 3 combats | Tutorial-grade, intro all 5 archetypes |
| Data Heart (F4–6) | 3 | 3 combats | Mixing + elites appear, Redline beats in |
| Lab (F7–9) | 3 | 3 combats | Mini-boss at F9, swarm pressure |
| Summit (F10) | 1 | 1 boss | Final Boss, story beat, cliffhanger |

### 4.3 Meta loop (hours)
```
Ascent (run) → die or win → Cores + Code Fragments banked
→ Hub: talk to terminal (1 NPC voice for flavor) → Jailbreak Protocols (spend Cores)
→ set Threat Protocol → launch next Ascent
```
The **Hub is the elevator floor** you already own. Failures, wipes, and wins all flow into the same
tree — this is what makes a 25-minute game worth 20+ hours.

---

## 5. Player & Combat — What Is Locked

Combat is the **shipped technology** of this project and the primary differentiator. It is
**frozen** for v1 except bug fixes and *feel* tuning. (Balance reference: `PROJECT_SUMMARY.md §3`.)

| Move | In-world | Role | Status |
|------|----------|------|--------|
| Ripper Cleave (3-hit combo, finisher AoE) | Ripper Cleave | Primary damage | **DONE** |
| Dash (3 charges, i-frames) | — | Positioning + evasion | **DONE** |
| Ripper Spin (AoE, applies Tags) | Ripper Spin | Tag builder | **DONE** |
| Tag → Breach (consume Tag: burst + heal) | Breach | Spender | **DONE** |
| Shuriken fan | Eclipse Shuriken | Range pressure | **DONE** |
| Overclock (ultimate, gauge-fed) | Overclock | Climax | **DONE** |
| Parry | — | Defensive counter | **DONE** |
| Execution | — | Low-HP risk/reward | **DONE** |
| Combo streak → Redline tiers | Redline | Skilled-streak reward | **DONE** |

**Non-negotiables (Hades-lesson locks):**
- Attack-to-dash cancel must stay instant. Never add attack-lockout that resets mastery.
- Hit-stop / screen shake / freeze frames on finishers — already present (hitstop 0.35×) — keep.
- Every enemy hit must produce a readable reaction (knockback, flash, sound). No "floaty whiff" hits.
- The HUD must never require reading text mid-fight. Icons only (Tags as pips, gauge as a bar).

> **Scope gate:** If a feature asks to *add* a move or change a baked number, it goes to phase 2 or dies.

---

## 6. Enemies — Budget & Answer Sheet

Keep the **5 archetypes + 1 elite system + 2 bosses**. Every archetype needs a *one-line answer* so
P3 (readability) holds.

| Archetype | In-world identity | Player answer | Status |
|-----------|-------------------|---------------|--------|
| Melee droid | Security droid | Side-step + breach, don't trade | **DONE** |
| Swarm | Micro-drone / failed subject | Ripper Spin / AoE finisher | **DONE** |
| Ranged droid | Patrol chassis | Dash past their kite, parry reflects? (v1: dodge) | **DONE** |
| Charger | Takedown chassis | Read telegraph → parry or side-dash → punish stun | **DONE** |
| Mini-boss | High-clearance unit | Phase dance (slam/barrage/summon/berserk) | **DONE** |
| Elite modifiers | Shielded / Berserker / Reflective / Summoner / Vampiric | Variable — that's the point | **DONE** |
| Final Boss (F10) | Summit warder / The Core's voice | NEW — see §6.1 | **TO BUILD** |

### 6.1 Final Boss spec (v1 — Summit, F10)
Built by **re-skinning the Mini-Boss**, not a new AI (solo-devo cost control):
- **Phase 1** — Mini-Boss moveset, 1.6× stats, tuned telegraphs.
- **Phase 2** (≤50% HP) — adds 1 new move: *Shockwave Dash* (charger-style telegraph, AoE at endpoint).
- Loot: guaranteed Cores + story trigger.

**Cut from v1:** biome guardians for Underworks / Data Heart / Lab. F9 mini-boss carries the Lab
climax; phase-2 content list eats nothing until Ascent v1 ships.

---

## 7. Rooms & Reward Gating (the cheapest Hades steal)

Hades' genius: **the reward for the NEXT room is shown before you commit**. We reproduce it at
floor granularity — cheaper than room granularity, same payoff.

Per floor, one `WaveSpawner` encounter (already built) followed by a **gate choice**:

| Gate reward | Effect | Source |
|-------------|--------|--------|
| **Code Fragment** | Pick 1-of-3 Modules (§8) | Boons analog |
| **Repair bay** | Full heal (+ Overclock gauge refill) | Centaur/bounty analog |
| **Overclock Cell** | +big gauge chunk | Orb analog |
| **Firmware Cache** | +Cores (meta currency) banked this run | Gems/obols analog |

**Floor layout pool (budget):** 3 arena layouts per bracket (open / corridors / ring) × 4 brackets
+ 1 boss room + 1 final arena = **~14 tiled rooms**. Reuse aggressively. That is the whole room
budget. No bespoke room at scale.

---

## 8. In-Run Build Variety — Cyber Modules

This is P5 and the **#1 new system to build** for Ascent v1. It converts `MECHANIC_IDEAS.md`
(which is already full of these) into one cheap-to-build layer.

**Mechanic:** After a floor that drops a Code Fragment, choose **1 of 3 Modules**. Modules modify
*single moves or passives* — they must change feel, not just +damage %. Max ~6 Modules per run.
Modules expire at end of run (roguelike texture).

**3 donor "departments"** (the boon-god parallel; keep to 3 for v1 — a 4th is a phase-2 lever):

- **Viper Protocols** — damage modifiers. `Hemorrhage` (cleave applies bleed stack), `Chain
  Arc` (finisher splashes to 2 nearest), `Ricochet Tags` (Breach hits 2nd target at 30%).
- **Rook Protocols** — defense/positioning. `Phantom Step` (dash leaves an exploding
  afterimage), `Bulwark Code` (parry restores a dash), `Undying Snippet` (1 near-death save/floor).
- **Rift Protocols** — Overclock/gauge. `Overclock Echo` (Runner Wave pierces), `Siphon`
  (kills during Overclock refund gauge), `Turbo Boot` (Redline persists 2s after combo drops).

**Explicitly cut from v1:** weapon/hammer variants (Protocol Overrides that replace a move), duo
modules, legendary modules, module rarity/shiny rerolls. All three are low-risk *phase 2* content
additions that reuse the same pipe.

> **Design rule (Hades §3.1.5):** a Module must make the player *feel the move differently*. If a
> proposed Module reads like "+15% damage", it is a stat node, not a Module — put it in the meta tree.

---

## 9. Meta-Progression — Jailbreak Protocols (the Mirror, re-skinned)

Already lore-sanctioned by `ADR-0002` (upgrades = unlocking locked firmware). **Rebuilt from
"3 one-shot packages" into a small cumulative tree.** This is the **#2 system to build**.

**Structure — 3 columns × 5 nodes each = 15 nodes.** Each node is numeric and strengthened per
purchase tier. Spend **Cores** (banked from runs).

| Column | Reads as | Example nodes (3 tiers each) |
|--------|----------|------------------------------|
| **Executor** (damage) | +damage, +crit | Power Cell (damage +8/16/25%), Ocular (crit +5/10/15%), Bleed Overdrive (finisher rank up) |
| **Mobilis** (mobility) | +speed, +dash | Hydraulics (speed +6/12/18%), Dash Capacitor (+1 charge), Re-charger (regen 2.0→1.6s) |
| **Integrity** (defense) | +HP, +heal | Chassis (HP +15/30/45), Repair Rate (heal orbs +1/2/3), Overclock Armor (shield while ulting) |

**Rules:**
- Purchases persist forever (jailbreak can't be re-locked — that's the fantasy).
- **Exact-current Constate:** tier costs climb (e.g., 3/6/10 Cores) to control completion time.
- Respec: none in v1 (keeps it simple); a respec node is a trivial phase-2 add if wanted.

**Cut from v1:** Weapon-aspect-like unlock trees, Keepsake/companion items, codex/fated-list trackers.

---

## 10. Replay Value — Threat Protocol (Heat, re-skinned)

The Pact of Punishment is the cheapest way Hades bought longevity. We do the same with what
already exists in **Endless Mode's threat scaling**.

**Mechanic:** Before an Ascent, toggle 0–3 active **Threat Protocols**. Each adds a modifier AND
scales Core rewards.

| Protocol | Effect | Reward multiplier |
|----------|--------|-------------------|
| **Overclock Leak** | Threats faster + denser (borrow Endless ALPHA→BETA curve) | ×1.15 |
| **Tagged For Deletion** | Elites appear 1 bracket early; Elite chance 15→25% | ×1.25 |
| **Bleeding Floor** | No orb drops during Ascent (heal economy removed) | ×1.5 |
| *(phase 2)* Annihilator | +1 random Elite modifier on every Threat | ×1.6 |

**Cut from v1:** 64-level heat ladder, affix/curse negotiation, speedrun clock. The above four —
reusing Endless math already written — cover the replay need.

---

## 11. Economy (consolidated — 3 resources max)

| Resource | Earned | Spent on | Loop role |
|----------|--------|----------|-----------|
| **Orb** (Health / Overclock Cell) | Combat drops (already live: 50/50 and 60/40 splits) | Instant pickup | Moment-to-moment sustain + ultimate pacing |
| **Code Fragment** | Floor-end gate choice | Buy Modules (§8) | In-run build |
| **Core** | Ascent milestones + Threat Protocol scaling | Jailbreak Protocols (§9) | Meta progression |

**Deleted/merged from Hades-style temptation:** no separate gem/mineral/treasure currencies, no
in-run shop, no obol. In-run economy = Orbs + Code Fragments only. `CYBER_ORB` values in
`PROJECT_SUMMARY.md` already match this.

---

## 12. Content Budget — THE SCOPING TABLE

Legend: `[SHIPPED]` · `[TUNE]` tune/port · `[BUILD]` new · `[CUT]` phase 2+

| System | Item | Status | Effort |
|--------|------|--------|--------|
| Combat | Full moveset + feel | [SHIPPED] | — |
| Enemies | 5 archetypes + elites + mini-boss | [SHIPPED] | — |
| Run spine | Campaign floors, elevator hub, gate trigger, room base | [TUNE] rework as Ascent | M |
| Rewards | Floor-end gate choice w/ 3 reward types | [BUILD] | M |
| Modules | 1-of-3 pick, 9 pool slots (§8) | [BUILD] | M–L |
| Meta tree | 15-node Jailbreak tree + Core economy | [BUILD] | M–L |
| Threat Protocol | 3 toggles + reward scaling | [BUILD] | M |
| Final boss | Re-skin mini-boss + Phase 2 shockwave | [BUILD] | M |
| Rooms | ~14 layouts total (reused across brackets) | [TUNE] / [BUILD] | M |
| Endless | Survival mode (already whole) | [SHIPPED] keep as-is | — |
| HUD/audio/feel | Done (procedural ToneGen, icons HUD) | [SHIPPED] | — |
| Writing | 1 terminal voice + popups (cut romance web) | [BUILD] | S–M |
| Bosses per biome ×3 | Guardian for Underworks/DataHeart/Lab | [CUT] | L |
| 2nd weapon | Alternate chassis/melee style | [CUT] | XL |
| Duos/legendaries/rarities | Module depth | [CUT] | M |
| Wealth of rooms/VA/companions/NPCs | Hades-scale writing & content | [CUT] | XL |

### 12.1 Risk-ranked build order (solo-full-time reasoning)
1. **Rewards gating** — smallest change that makes the run feel like Hades; unlocks the module loop.
2. **Modules** — the identity-boosting new system; reuses existing damage/status hooks.
3. **Meta tree** — makes deaths sting less; the "one more run" engine.
4. **Threat Protocol** — pure reuse of Endless math.
5. **Final boss** — capstone; lowest risk (re-skin) but highest presentation load.
6. Endless stays untouched the entire time — it is already a complete product for playtest fallback.

---

## 13. Category Targets & Non-Goals (scope cuts vs Hades)

| Metric | Hades v1 | Eclipse Arena v1 target | Rationale |
|--------|----------|-------------------------|-----------|
| Run time | 30–45 min | **20–25 min** | Solo dev can't feed longer runs with content |
| Biomes | 4 + Styx | **4 brackets** (3 floors + mini-boss + final) | Matches lore exactly |
| Total encounters/run | ~30 | **10 combat + 1 boss + 1 final** | Keep run honest |
| Builds/run | Boons stack | **≤6 Modules** | Small pools, sharper choices |
| Meta grind | Hours-days | **~8–12 runs to "beat" Summits; Threat Protocol extends to 25+** | Benchmark for pacing |
| Content-authoring time | ~4–5 yrs, full team | **9–12 months solo** (below) | Honest scope |

### 13.1 Explicit non-goals
- **No** biome guardians for Underworks / Data Heart / Lab (final rewards absorbed by mini-boss).
- **No** boon rarity tiers, duos, or legendary modules in v1.
- **No** romance/NPC companionship system, no 4th currency, no shop, no crafting.
- **No** per-lim Daily/Time challenges beyond the Threat Protocol toggles.
- **No** adding melee-locked "equip weapon" fantasy — the Runner has ONE signature kit.

---

## 14. Production Roadmap (solo, full-time)

Assumes ~90% dev time on Arsenal/Systems, ~10% business/ports. Rough, honest estimates with a
10–15% buffer built into each offramp.

| Phase | Goal | Builds on | Exit criteria | Est. |
|-------|------|-----------|---------------|------|
| **0 — Kit lockdown** (now → wk 4) | Combat feel is THE game. Playtest Ascent-none: training arena, all 5 archetypes, mini-boss. No progression. | Current code | An outside tester can win a 3-enemy mix and name why it felt good; all feel knobs tuned (hitstop, shake, i-frames, telegraphs) | 4–6 wks |
| **1 — Vertical slice** (wk 6 → 14) | Ascent with reward gating + Modules + first try of meta tree. Underworks only. | §7, §8, §9 | A full loop: elevator → 3 floors → mini-boss → die → Hub → buy 2 meta nodes → rerun. 20-min loop | 8 wks |
| **2 — Full Ascent** (wk 14 → 26) | All 4 brackets, 14 rooms, final boss, threat protocol. | §6–§7 | Ship-playable full game: install → win Summit w/ Threat 0, replay to 3 protocols | 12 wks |
| **3 — Glue & grind** (wk 26 → 34) | Meta tree full 15 nodes, module pool to 9, kill-pacing polish, achievements-adjacent, mobile check. | §9 | Core loop psychologically "one more run" for 20+ hrs; balancing passes documented | 8 wks |
| **4 — Hardening** (wk 34 → 40) | Bug cleanup, settings, controller, final balancing, storefront prep, trailer slice | everything | Release-candidate comfortable for store submit | 6 wks |
| **Buffer + demo** | 15% schedule buffer + public demo from Phase 1 build | — | — | 4 wks |
| **TOTAL** | — | — | **~10 months to store-RC** (target, re-baseline every phase) | 9–12 mo |

**Milestone gate rule:** a phase only starts when the previous phase's *exit criteria* are met.
Prototype itch: if Phase 1 takes longer than the estimate, cut the meta tree first (Modules carry
the loop), never cut combat feel.

---

## 15. Risks & Mitigations

| Risk | Likelihood | Mitigation |
|------|-----------|------------|
| Endless-scope creep pulls focus from Ascent | High | Endless is frozen §12; the Ascent is the product |
| Module pool turns into stat soup (kills P5) | Med | Rule in §8: modules must change *feel*; playtest pairs of modules specifically |
| Content treadmill for replay feels thin | Med | Threat Protocol + core loop mastery carry it; measure churn after Phase 2 |
| Solo burnout from full-time solo scope | Med | Phase gates + playtest friends at Phase 1 for validation not content-bloat |
| Meta tree too slow → death feels punitive | Med | Hard benchmark: Core income must afford a node every 1–2 runs |
| Mobile control surface breaks the kit | Low | Mobile already has virtual joystick + skill layout; verify per-module aiming at Phase 3 |
| Rooms feel samey (only 14 layouts) | Med | Bracket lighting/art/particle difference (already themed), not new geometry |

---

## 16. Definition of "Campaign v1 = Shipped"

The Alpha/Demo-ready bar, in one line:

> **Install → Ascent through all 4 brackets → beat Summit's final boss → die optionally → spend
> Cores at the Hub → repeat with Threat Protocols. Iron the whole loop to 20–25 min with readable
> combat and a 20-hour "one more run" pull.**

Anything that doesn't survive that sentence is out.

---

*Reference notes: Hades content scale (6 weapons × 4 aspects, 9 gods, 4 run biomes + Styx,
Pact of Punishment heat, Mirror of Night) cited as the scoping yardstick in §3. Design lessons in
§3.1 are drawn from Supergiant's publicly stated Hades principles (short-burst combat, death-as-
narrative-progress, reward-facing-forward, readable arenas). Numbers for Hades are approximations
for scoping purposes and are not a contract.*