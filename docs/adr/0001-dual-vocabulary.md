# 0001 — Dual Vocabulary: Code vs In-World Language

The domain model distinguishes between **code identifiers** (which use standard gamedev terms for maintainability) and **in-world UI/lore terms** (which use machine-appropriate vocabulary for immersion). Code stays on \health\/\heal\/\die\; UI displays \Integrity\/\Repair\/\System Failure\.

**Status:** Accepted

## Context

The Player is a robot (the "Runner" chassis) — human consciousness in a robotic body. Early discussions considered full immersion: renaming all code identifiers to machine terms (e.g., \hp\ → \integrity\, \heal()\ → \epair()\). This would make the code consistent with the lore but hurt readability for any developer joining the project — standard gamedev terms are universally understood.

## Decision

Use **dual vocabulary**: code identifiers remain in standard game-development language (\max_health\, \	ake_damage()\, \heal()\, \player_died\), while all player-facing UI, floating text, tooltips, loading screens, and narrative text use in-world machine terms.

| Concept | Code | UI / Lore |
|---------|------|-----------|
| Hit points | \health\ | Integrity |
| Taking damage | \	ake_damage()\ | Integrity loss / Breach |
| Restoring HP | \heal()\ | Repair / Restore |
| Death | \player_died\ | System Failure / Chassis Decommissioned |

## Considered Options

- **Full rebrand** — rename everything in code to machine terms. Rejected because it harms code accessibility for new contributors and existing Godot developers.
- **Full immersion** — rename only UI. This is what we chose.
- **No distinction** — use "health" everywhere. Rejected because the robot lore is a core identity of the game; the UI should reflect it.

## Consequences

- A mapping must be maintained (the glossary in \CONTEXT.md\ serves this).
- Code contributions can use standard gamedev vocabulary; no special onboarding needed.
- UI/localization work must reference the in-world terms, not the code names.
