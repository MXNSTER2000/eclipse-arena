# 06 — Threat Protocol

**What to build:** The replay-value dial at the Hub, chosen before launching an Ascent. The player toggles 0–3 active Threat Protocols; each changes run difficulty in a distinct way AND multiplies the Core reward the run pays out. v1 protocols:

- **Overclock Leak** — Threats spawn faster and denser (reuses the Endless mode threat-level curve rather than new AI).
- **Tagged for Deletion** — Elites appear one bracket early and their chance rises from 15% to 25%.
- **Bleeding Floor** — no Health or Overclock orbs drop at all during the run (removes the sustain economy).

Protocols are toggled freely at the Hub, take effect from Floor 1, and never mid-run.

**Blocked by:** 04 — Core Economy.

**Status:** ready-for-agent

- [ ] A Hub screen lists the protocols with their difficulty description and Core multiplier; 0–3 may be active.
- [ ] Selecting a protocol produces the described run change and it persists for the full Ascent.
- [ ] Core payout on milestone completion scales with the number/strength of active protocols.
- [ ] Toggles are reversible and free at the Hub only.
- [ ] Each protocol is separately verified in a short playtest to feel meaningfully different from baseline.