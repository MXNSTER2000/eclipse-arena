---
tags:
  - domain/level
  - type/class
---

# CampaignManager

`extends Node`

File: `res://scenes/level/campaign_manager.gd`

**Autoload Singleton.** Campaign floor progression.

## Manages
- Floor scaling (health/damage bonuses)
- Save/load campaign progress
- Room transitions via [[ElevatorHub]] and [[RoomBase]]

## Uses
- ConfigFile for save data (JSON)
