# 03 — Cyber Modules

**What to build:** The in-run build layer. A floor that dropped a Code Fragment now opens a pick screen presenting 3 modules (one per donor department), and the player chooses one. The v1 pool is 9 modules that change how existing moves feel — they do not add new moves or tick bare stats:

- Viper: `Hemorrhage` (Ripper Cleave applies a stacking bleed), `Chain Arc` (finisher splashes to the 2 nearest Threats), `Ricochet Tags` (Breach also hits a 2nd target at reduced damage).
- Rook: `Phantom Step` (Dash leaves a delayed explosion behind), `Bulwark Code` (a successful Parry restores a Dash charge), `Undying Snippet` (one near-death save per floor).
- Rift: `Overclock Echo` (Runner Wave pierces Threats instead of stopping), `Siphon` (kills during Overclock refund gauge), `Turbo Boot` (Redline bonus persists ~2s after the combo drops).

Modules are temporary — they live for the rest of the run and expire at System Failure.

**Blocked by:** 02 — Floor-End Reward Gate.

**Status:** ready-for-agent

- [ ] Picking a Code Fragment opens a 1-of-3 module pick, always one option per department.
- [ ] All 9 modules are implemented and each produces a distinct, verifiable change to its target move (not a numeric-only tweak).
- [ ] Modules persist until the run ends and expire on System Failure.
- [ ] The player can hold at most 6 modules; later Code Fragment picks still offer a choice but respect the cap.
- [ ] Active modules are readable in the HUD/status layer without reading text mid-fight.