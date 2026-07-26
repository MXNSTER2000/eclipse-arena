---
tags:
  - domain/enemy
  - type/hub
---

# Enemy

Eclipse Security Units — droids and drones deployed by the tower's automated defense.

## Class Hierarchy

- [[Enemy]] — Base class, CharacterBody2D. Standard melee security droid
  - [[SwarmEnemy]] — 1 HP, fast, sine-wave movement
  - [[RangedEnemy]] — Kites, fires [[EnemyProjectile]]
  - [[ChargerEnemy]] — Telegraphs then charges
  - [[MiniBoss]] — Multi-phase: Slam, Barrage, Summon, Berserk
- [[TrainingDummy]] — Invulnerable (separate base, extends CharacterBody2D directly)
- [[EnemyProjectile]] — Projectile entity

## Scenes

- `res://scenes/enemy/enemy.tscn` and variant scenes per type
- `res://scenes/enemy/projectile/enemy_projectile.tscn`

## Spawned By

- [[RoomBase]]
- [[WaveSpawner]]
- [[EndlessMode]]

---

? Back to [[Eclipse Arena]]