---
tags:
  - domain/player
  - type/hub
---

# Player

The Runner chassis — human consciousness in a robotic body. Core combat loop: Ripper Cleave → Ripper Spin → Breach → Overclock.

## Classes

- [[Player]] — Main player controller. CharacterBody2D
- [[PlayerMovement]] — Movement subsystem (dash, speed)
- [[PlayerCombat]] — Combat subsystem (cleave combo, parry)
- [[PlayerSkills]] — Skills subsystem (overclock, dagger marks, blade spin)
- [[PlayerCamera]] — Camera2D follow
- [[PlayerBotController]] — AI bot for debug/testing
- [[SkillDebugGizmo]] — Debug visualization for skills

## Scenes

- `res://scenes/player/player.tscn`

## Dependencies

- Uses [[CyberWave]] and [[CyberOrb]] (spawned by skills)
- Uses [[FloatingText]] and [[BotAnalyticsOverlay]] for feedback
- Autoloads: [[VFXSystemNode]] for hit effects, [[ScreenEffectsNode]] for post-process

---

? Back to [[Eclipse Arena]]