# 02 — Floor-End Reward Gate

**What to build:** The Hades-style choice point that makes the Ascent feel like a roguelike. Before stepping onto a floor, the player can see what kind of reward that floor will drop (forward-facing info). After the floor clears, a reward-slot is presented at the gate — picking one of the offered types commits it immediately: a Repair Bay (full heal + Overclock gauge refill), an Overclock Cell (big gauge chunk, instant), a Code Fragment (earmarked for the module pick in ticket 03), or a Firmware Cache (+Cores added to the meta wallet that ticket 04 owns).

**Blocked by:** 01 — Ascent Run Spine.

**Status:** ready-for-agent

- [ ] The reward type for the next floor is shown before the player commits to entering it.
- [ ] Every cleared floor presents the gate reward slot; the choice is explicit and single-action.
- [ ] Repair Bay and Overclock Cell apply their effects instantly upon selection.
- [ ] Choosing Code Fragment marks this floor as eligible for the Cyber Modules pick once the module system lands.
- [ ] Choosing Firmware Cache increments a Cores wallet that survives System Failure.
- [ ] Reward weightings are tuned against the balance reference so heal vs. build vs. meta stays a real decision.