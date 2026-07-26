---
tags:
  - domain/player
  - type/class
---

# PlayerBotController

`class_name PlayerBotController` → `extends Node`

File: `res://scenes/player/components/player_bot_controller.gd`

AI autoplay bot for debug/testing. Toggle with F4.

## Signals
- `bot_state_changed(active: bool)`
- `analytics_updated(stats: Dictionary)`

## Tracks
- Damage dealt/taken
- Survival time

## Uses
- [[FloatingText]] — bot status messages
- [[BotAnalyticsOverlay]] — analytics display

## Belongs To
- [[Player]]
