---
tags:
  - root
  - type/index
---

# Eclipse Arena

Eclipse Arena codebase graph — Godot 4.7 2D action game. Buka vault ini di Obsidian dan aktifkan **Graph View** (`Ctrl+G`) untuk navigasi visual.

## Domain Map

- [[Player]] — The Runner chassis. CharacterBody2D, core combat loop.
- [[Player Hub]] — Overview of Player subsystem
- [[Enemy]] — Base enemy class. Extended by all hostile archetypes.
- [[Enemy Hub]] — Overview of Enemy subsystem
- [[Level Hub]] — Campaign floors, endless arena, training ground
- [[UI Hub]] — HUD, menus, dialogue, terminals
- [[Items Hub]] — Pickups, projectiles, interactables
- [[VFX Hub]] — Screen effects, particle/shader helpers
- [[Shaders Hub]] — GLES3 shaders
- [[Components Hub]] — Shared nodes (interactive NPCs)
- [[Autoloads Hub]] — Global singletons

## Scene Files

| Scene | Path |
|-------|------|
| Main Menu | `res://scenes/ui/main_menu.tscn` |
| Game HUD | `res://scenes/ui/game_hud.tscn` |
| Game Over | `res://scenes/ui/game_over_overlay.tscn` |
| Corpo Terminal | `res://scenes/ui/corpo_terminal.tscn` |
| Player | `res://scenes/player/player.tscn` |
| Campaign / Main | `res://scenes/level/main.tscn` |
| Endless Mode | `res://scenes/level/endless_mode.tscn` |
| Elevator Hub | `res://scenes/level/elevator_hub.tscn` |
| Training Ground | `res://scenes/level/training_ground.tscn` |
| Test Sandbox | `res://scenes/level/test_sandbox.tscn` |

---

## Cara Color-Code Graph

Di Obsidian: **Settings → Graph View → Groups** → tambah 9 grup berikut biar otomatis diwarnai berdasarkan tag:

| Group Filter              | Warna saran           | Isi                  |
| ------------------------- | --------------------- | -------------------- |
| `tag: #domain/player`     | 🔵 Biru (`#3b82f6`)   | Player + komponennya |
| `tag: #domain/enemy`      | 🔴 Merah (`#ef4444`)  | Semua musuh          |
| `tag: #domain/level`      | 🟢 Hijau (`#22c55e`)  | Level, room, wave    |
| `tag: #domain/ui`         | 🟣 Ungu (`#a855f7`)   | HUD, menu, terminal  |
| `tag: #domain/items`      | 🟠 Oranye (`#f97316`) | Pickup, projectile   |
| `tag: #domain/vfx`        | 🌀 Cyan (`#06b6d4`)   | VFX system           |
| `tag: #domain/shaders`    | ⚪ Abu (`#6b7280`)     | Shader files         |
| `tag: #domain/components` | 🟤 Teal (`#14b8a6`)   | Shared components    |
| `tag: #domain/autoloads`  | ⭐ Gold (`#eab308`)    | Global singletons    |
| `tag: #type/hub`          | 🔲 Outline            | Domain overview hubs |

Cara set:
1. Buka **Graph View**
2. Klik ikon **gear** (Settings) di kiri atas graph
3. Scroll ke **Groups** → klik **+ New Group**
4. Name: "Player", Filter: `tag: #domain/player`, pilih warna
5. Ulangi untuk tiap domain di atas
