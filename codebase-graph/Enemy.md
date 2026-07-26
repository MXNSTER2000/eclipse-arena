---
tags:
  - domain/enemy
  - type/class
---

# Enemy

`class_name Enemy` → `extends CharacterBody2D`

File: `res://scenes/enemy/enemy.gd`

Base enemy (standard security droid). Close-range melee attacker.

## Preloads
- [[ButtonPrompt]] scene (for damage popup)

## Spawns
- [[SwarmEnemy]] on death (summon ability)

## Extended By
- [[SwarmEnemy]]
- [[RangedEnemy]]
- [[ChargerEnemy]]
- [[MiniBoss]]

## Spawned By
- [[EndlessMode]]
- [[WaveSpawner]]
- [[RoomBase]]
