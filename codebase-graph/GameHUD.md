---
tags:
  - domain/ui
  - type/class
---

# GameHUD

`class_name GameHUD` → `extends CanvasLayer`

File: `res://scenes/ui/game_hud.gd`

In-game HUD — health bar, overclock gauge, combo counter, dagger marks.

## Signals
- HUD events for skill cooldowns, damage numbers

## Uses
- [[Player]] — reads health, skills state
- [[FloatingText]] — damage number display

## Scene
- `res://scenes/ui/game_hud.tscn`
