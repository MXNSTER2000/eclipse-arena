---
tags:
  - domain/player
  - type/class
---

# Player

`class_name Player` → `extends CharacterBody2D`

File: `res://scenes/player/player.gd`

The Runner chassis — main playable character.

## Signals
- `health_changed(current_health, max_health)`
- `player_died`

## Exports
- `max_health: int = 100`
- `current_health: int = 100`
- `base_attack_damage: int = 35`
- `crit_chance: float = 0.25`

## Components (dynamic children)
- [[PlayerMovement]] — Movement
- [[PlayerCombat]] — Combat (cleave, parry)
- [[PlayerSkills]] — Skills (overclock, blade spin, dash slash)
- [[PlayerCamera]] — Camera follow
- [[PlayerBotController]] — AI autoplay

## Creates at runtime
- [[CyberWave]] projectile (during Overclock)
- [[CyberOrb]] pickup (on kill)
- [[BotAnalyticsOverlay]] (when bot active)

## Uses
- [[FloatingText]] — damage numbers
- [[VFXLib]] — hit flash
- [[GameHUD]] — UI updates

## Referenced By
- [[EndlessMode]], [[CampaignManager]]
- `res://scenes/player/player.tscn`

## Scenes
- `res://scenes/player/player.tscn`
