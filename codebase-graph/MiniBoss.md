---
tags:
  - domain/enemy
  - type/class
---

# MiniBoss

`class_name MiniBoss` → `extends [[Enemy]]`

File: `res://scenes/enemy/mini_boss.gd`

High-clearance security unit. Multi-phase: Slam, Barrage, Summon, Berserk.

## Preloads
- [[EnemyProjectile]] scene (Barrage phase)
- [[Enemy]] scene (Summon phase — spawns melee adds)

## Spawned By
- [[EndlessMode]]
- [[WaveSpawner]]
