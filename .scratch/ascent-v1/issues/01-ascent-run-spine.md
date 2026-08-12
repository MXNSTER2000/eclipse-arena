# 01 — Ascent Run Spine

**What to build:** Campaign mode becomes the Ascent — a complete, playable 10-floor run. Each floor is a gated combat encounter: the player enters, fights the floor's Threats, and the floor only clears when every Threat is dead, which opens the elevator to the next floor. Floor progression runs through the four lobby brackets (Underworks F1–3, Data Heart F4–6, Lab F7–9, Summit F10), with enemy composition escalating per bracket. Dying at any point is a System Failure: the run resets and the Runner reboots at the Hub, ready to run again. Winning past Summit F10 (a placeholder there is fine) ends the run as "ascent complete."

**Prefactor this first:** before the gate work, expose a single shared "encounter cleared" event from the wave-spawning encounter component, so the floor gate, later modifiers, and the boss arena all key off one source of truth instead of independent checks.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [ ] Starting Campaign begins at Floor 1 (Underworks) with a closed gate that only opens when the floor's encounter is fully cleared.
- [ ] Enemy composition per floor follows the bracket scaling table and visibly escalates through the run.
- [ ] The elevator advances F1 → F10; Summit is the run terminus with a "ascent complete" state.
- [ ] System Failure on death reboots the Runner at the Hub with the run fully reset and the run immediately repeatable.
- [ ] A single reusable "encounter cleared" event is the only thing the gate/advance logic listens to.