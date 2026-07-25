# 0002 — Upgrades as Firmware Jailbreaking

The Runner chassis was built by Eclipse Corp with full combat specifications — but the Corp locked these capabilities via firmware restrictions. What the player experiences as "upgrades" is the Runner jailbreaking its own body. The Corpo Terminal (in the elevator between campaign floors) is where this hacking happens, potentially with minigames.

**Status:** Accepted

## Context

The game has a campaign upgrade system where the player picks packages between floors. Early discussions considered making upgrades external: the Runner finds or scavenges parts from enemies. This fits many action-RPGs but conflicts with the core narrative — the Runner is a discarded Eclipse prototype that "never worked." If the Runner was fully built but just locked down, every upgrade becomes an act of reclamation.

## Decision

Upgrades are **pre-installed but firmware-locked**. The Runner already has the hardware; the Corpo Terminal is a hacking interface to unlock it. This frames the entire progression arc as the Runner proving Eclipse wrong — the potential was always there, just restricted.

## Considered Options

- **Salvage** — rip components from defeated security droids. Rejected: dilutes the discarded-prototype narrative and adds visual complexity (different droid parts on the chassis).
- **Hidden caches** — Eclipse supply stashes in the tower. Rejected: too game-y, makes Eclipse look careless with their own security.
- **Pre-installed locked (chosen)** — aligns with story, reinforces the theme, and requires no external asset justification.

## Consequences

- The Corpo Terminal UI should feel like a hacking interface, not a shopping menu.
- Each upgrade unlock can be framed as "OVERRIDE ACCEPTED" — the Runner rewriting its own constraints.
- If minigames are implemented, they represent the difficulty of cracking Eclipse's firmware. If not, the terminal is still a hacking facade.
