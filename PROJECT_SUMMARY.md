# Eclipse Arena — Project Summary & Balance Reference

**Tanggal update:** 27 Juli 2026
**Engine:** Godot Engine 4.7
**Genre:** Fast-paced top-down cyberpunk action RPG / hack-and-slash

---

## Daftar Isi

1. [Project Overview](#project-overview)
2. [Controls & Input Map](#controls--input-map)
3. [Player System](#player-system)
4. [Enemy System](#enemy-system)
5. [Items](#items)
6. [Levels & Modes](#levels--modes)
7. [UI & Settings](#ui--settings)
8. [Campaign & Upgrades](#campaign--upgrades)
9. [Cara Merubah Placeholder / Tweaking Values](#cara-merubah-placeholder--tweaking-values)
10. [File Map](#file-map)

---

## Project Overview

Eclipse Arena adalah action RPG top-down dengan sistem:
- **Kontrol hybrid:** WASD + click-to-move + mouse aiming + continuous hold attack
- **Combat loop:** Basic Cleave Combo → Blade Spin → Dagger Marks → Enhanced Dash Slash → Overclock
- **Game modes:** Endless Mode (wave-based), Campaign Mode, Training Ground
- **Auto-load:** `SettingsManager`, `CampaignManager`, `LitManager`, `AudioManager`

Run `main_menu.tscn` untuk memulai game.

---

## Controls & Input Map

Semua input didefinisikan di `project.godot` → `[input]` section.

| Action | Default Key | Fungsi | File Handler |
|--------|------------|--------|-------------|
| `move_left` | `A` / Left Arrow | Gerak kiri | `player_movement.gd` |
| `move_right` | `D` / Right Arrow | Gerak kanan | `player_movement.gd` |
| `move_up` | `W` / Up Arrow | Gerak atas | `player_movement.gd` |
| `move_down` | `S` / Down Arrow | Gerak bawah | `player_movement.gd` |
| `basic_attack` | `Left Mouse Button` (hold for continuous) | Basic attack combo | `player_combat.gd` |
| `move_click` | `Right Mouse Button` (hold for continuous) | Click-to-move target | `player_movement.gd` |
| `dash` | `1` / `Space` | Dash / lari cepat | `player_skills.gd` |
| `skill_blade_spin` | `2` | Blade Spin AoE | `player_skills.gd` |
| `skill_shuriken` | `3` | Eclipse Shuriken | `player_skills.gd` |
| `skill_nova` | `4` / `E` | Overclock ultimate (gauge-based) | `player_skills.gd` |
| `parry` | `F` | Parry / perfect guard | `player_combat.gd` |
| `pause` | `Escape` / `P` | Pause menu | `endless_mode.gd`, `room_base.gd` |

### Cara merubah key bindings:

**Opsi 1 — Edit project.godot langsung (default):**
Cari `[input]` di `project.godot`, lalu ubah `keycode` value.

**Opsi 2 — Via in-game Settings Manager:**
Settings di save ke `user://settings.cfg`. Settings manager meng-override InputMap saat game jalan. Key bindings yang bisa di-custom:

```gdscript
# scenes/ui/settings_manager.gd
custom_keybindings = {
    "move_left": KEY_A,
    "move_right": KEY_D,
    "move_up": KEY_W,
    "move_down": KEY_S,
    "dash": KEY_1,
    "skill_blade_spin": KEY_2,
    "skill_shuriken": KEY_3,
    "skill_nova": KEY_4,
    "parry": KEY_F
}
```

Keycode reference: `KEY_A=65, KEY_D=68, KEY_1=49, KEY_2=50, KEY_3=51, KEY_4=52, KEY_F=70, KEY_SPACE=32, KEY_E=69`

---

## Player System

### Player Root (`player.gd`)

Komponen utama yang menghubungkan semua subsystem. Menggunakan arsitektur komponen:

```
Player (CharacterBody2D)
+-- PlayerMovement       → gerak, click-to-move, marker
+-- PlayerCombat         → attack, parry, execution, combo
+-- PlayerSkills         → dash, blade spin, shuriken, overclock
+-- PlayerSFX            → audio berbasis ToneGen
+-- PlayerBotController  → AI bot untuk testing
+-- SkillDebugGizmo      → debug tool
+-- PlayerCamera         → kamera dengan mouse look-ahead
+-- MoveTargetMarker     → marker visual target klik kanan
```

#### State Machine:

`enum State { IDLE, MOVING, ATTACKING, DASHING, PARRYING, EXECUTING, STUNNED }`

#### Export vars (bisa diubah di Inspector):

| Variable | Default | Fungsi |
|----------|---------|--------|
| `max_health` | 100 | HP maksimal player |
| `current_health` | 100 | HP saat ini (setter otomatis emit signal) |
| `base_attack_damage` | 10 | Damage dasar serangan |
| `crit_chance` | 0.15 | 15% chance crit |

#### Signals:

| Signal | Emitted | Parameter |
|--------|---------|-----------|
| `health_changed` | Saat HP berubah | `current_health, max_health` |
| `player_died` | HP = 0 | - |
| `state_changed` | Saat state berubah | `old_state, new_state` |

### Player Movement (`player_movement.gd`)

Handles WASD + click-to-move + analog input.

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `max_speed` | 200.0 | Kecepatan gerak maksimal (px/detik) |
| `move_arrival_threshold` | 8.0 | Jarak ke target untuk stop click-to-move |
| `movement_acceleration` | 1200.0 | Akselerasi gerak (px/detik²) |
| `analog_deadzone` | 0.15 | Deadzone analog stick |
| `brake_distance` | 40.0 | Jarak mulai deselerasi click-to-move |
| `brake_force` | 2.5 | Kekuatan deselerasi |

#### Cara kerja:
- `process_movement()` (dipanggil dari `_process`): handle input continuous, update facing direction
- `physics_process_movement()` (dipanggil dari `_physics_process`): velocity + move_and_slide
- `set_move_target()`: set target click-to-move + animasi marker
- `stop_movement_on_cast()`: stop movement saat attack/skill
- Continuous `right_click` hold untuk move berkelanjutan

#### Speed multipliers:
- Overclock active: `1.30x`
- Combo tier = 1 (Flow): `1.15x`

### Player Combat (`player_combat.gd`)

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `attack_cooldown` | 0.22s | Cooldown antar serangan |
| `attack_duration` | 0.14s | Durasi animasi attack (player pause) |
| `basic_finisher_aoe_radius` | 115.0 | Radius AoE hit ke-3 |
| `parry_window_duration` | 0.20s | Window parry aktif |
| `parry_cooldown_duration` | 0.60s | Cooldown setelah parry |
| `execution_range` | 120.0 | Range eksekusi musuh low HP |

#### Basic Attack Combo:
| Hit | Damage Multiplier | Durasi | Efek |
|-----|------------------|--------|------|
| 1 | 1.0x | 0.12s | Cleave dasar |
| 2 | 1.25x | 0.14s | Cleave lanjutan |
| 3 (finisher) | 1.5x | 0.14s | Radial AoE 115px, hitstop 0.35x |

- Combo reset: 1.0s tanpa attack
- Continuous left-click hold untuk attack beruntun
- Auto-lock: mencari musuh dalam **120px**, magnet step 24px
- Jika ada Tag (dagger marks) dan musuh dalam range → auto-trigger Breach (Enhanced Dash Slash)
- Jika musuh ≤25% HP → auto-trigger Execution (prioritas di atas Breach)
- Attack speed overclock: cooldown/durasi 60%
- Attack speed Frenzy (tier = 2): 80%
- Hitstop finisher: time scale 0.35 → ramp ke 1.0 dalam 0.08s

#### Parry System:
- Input: `F` atau tombol F langsung
- Startup: deteksi tabrakan langsung
- Perfect parry: stun 1.0s ke musuh radius 40px + knockback 350px
- Hadiah perfect parry: +1 Dagger Mark
- Cooldown: 0.6s, punish window: 0.3s
- **F = parry 100% — execution tidak mengganggu parry**

#### Execution:
- Threshold: musuh ≤ 25% HP
- Trigger: **Basic attack** ke musuh dalam range
- Damage: 999 (instant kill)
- Loot: drop Cyber Orb (50% Health / 50% Energy)
- Fear efek: radius 220px, stun 1.0s ke musuh lain

#### Combo Tiers:
| Tier | Nama | Threshold | Efek |
|------|------|-----------|------|
| 0 | - | 0 | - |
| 1 | Flow | 5 | +15% speed |
| 2 | Frenzy | 10 | -20% attack duration |
| 3 | Bloodlust | 15 | +1 Dagger Mark on kill |
| 4 | Overdrive | 25 | Skill cooldowns -50% (2x regen) |
| 5 | Untouchable | 50 | full Dagger Marks + 0.5s invincibility per kill |

#### Overclock Lifesteal:
- Selama Overclock aktif: 15% lifesteal dari semua damage
- Lifesteal flow VFX antara target dan player

### Player Skills (`player_skills.gd`)

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `max_dash_charges` | 3 | Maksimal charge dash |
| `dash_recharge_time` | 2.0s | Waktu recharge per charge |
| `dash_duration` | 0.18s | Durasi dash |
| `dash_distance` | 60.0 | Jarak dash (computed speed = distance/duration) |
| `dash_initial_burst` | 1.8 | Multiplier kecepatan awal dash |
| `dash_decel_power` | 1.5 | Kurva deselerasi dash |
| `max_dagger_marks` | 3 | Maksimal dagger marks |
| `blade_spin_cooldown` | 5.0s | Cooldown Blade Spin |
| `shuriken_cooldown` | 10.0s | Cooldown Eclipse Shuriken |
| `overclock_duration` | 6.0s | Durasi mode Overclock |
| `blade_spin_radius` | 120.0 | Radius damage Blade Spin |
| `enhanced_dash_target_range` | 120.0 | Range auto-target enhanced dash |
| `enhanced_dash_distance` | 80.0 | Lompatan enhanced dash |
| `momentum_slash_step_distance` | 36.0 | Step distance momentum slash |
| `momentum_slash_knockback` | 360.0 | Knockback momentum slash |
| `cyber_wave_spawn_offset` | 20.0 | Offset spawn cyber wave |
| `overclock_cell_fill` | 0.25 | Overclock gauge fill per cell pickup (25%) |
| `combo_gauge_burst` | [0, 0.10, 0.10, 0.16, 0.16, 0.20] | Gauge burst per combo tier |

#### Dash:
- 3 charges, recharge 2s per charge
- I-frame invincibility: 0.15s
- Arah: input WASD atau arah mouse
- Deceleration curve: burst awal `dash_initial_burst` → melambat dengan `dash_decel_power`
- Efek: scatter/stun ring ke musuh (0.15s stun + push 280px)
- Trail visual: spawn periodic dash trail

#### Blade Spin:
- Cooldown: 5s, dipercepat 1.3x saat Overdrive (tier = 4)
- Damage base: 45 (+ scaling `player.attack_damage_multiplier`)
- Dagger Marks: +1 (whiff), atau min(3, enemy hit count)
- Cooldown refund via Breach: -1.0s

#### Eclipse Shuriken:
- Cooldown: 10s, dipercepat 2x saat Overdrive (tier = 4)
- Menembak 5-7 shuriken dalam fan arc (40° normal / 50° overclock)
- Shuriken stats: speed 650, damage 14, max_range 450
- Crit chance: 15% normal, 25% overclock
- Overclock lifesteal: 15%

#### Enhanced Dash Slash (Breach):
- Konsumsi: 1 Dagger Mark
- Damage: 60 × 2 (crit)
- Heal: 3 HP (5 HP saat overclock)
- Cooldown refund Blade Spin: -1.0s
- Auto-trigger dari basic attack jika ada tag dan musuh dalam range

#### Momentum Slash:
- Basic attack saat dash → step 36px + stun (0.15s) + knockback 360px
- Tidak konsumsi Dagger Marks
- **Stun only — tidak ada damage**

#### Overclock Gauge (Resource System):

Menggantikan cooldown ultimate. Gauge diisi dari tiga sumber:

| Source | Trigger | Fill Amount |
|--------|---------|-------------|
| **Overclock Cell** (Energy Orb) | Pickup orb | ~25% gauge |
| **Combo threshold** | Mencapai combo milestone | 10-20% tergantung tier |
| **Kill** | Setiap kill | 2% gauge |

- Overclock activation: gauge ≥ 100%, tekan `KEY_4` / `E`
- Cooldown: tidak ada — hanya perlu mengisi gauge kembali

#### Cyber Overclock (Ultimate):
- Durasi: 6s
- I-frame cast: 0.5s
- Instant full Dagger Marks: 3
- Movement speed: +30%
- Attack speed: cooldown/durasi 60%
- Basic attack tembak Cyber Wave (damage 45, speed 750, range 400)
- Lifesteal 15% dari semua damage
- Cyber Wave otomatis setiap basic attack

### Player Camera (`player_camera.gd`)

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `zoom_level` | Vector2(1.7, 1.7) | Zoom kamera |
| `look_ahead_max` | 100.0 | Maks jarak look-ahead ke arah mouse |
| `look_ahead_factor` | 0.15 | Faktor look-ahead |

- Interpolasi posisi: lerp 10.0
- Camera shake: intensity dari `SettingsManager.screen_shake_scale`

### Player SFX (`player_sfx.gd`)

Sistem audio prosedural berbasis ToneGen:
- 15+ tipe SFX: AttackHit1/2, Dash, Parry, BladeSpin, Breach, Overclock, CyberWave, dll.
- Routing via signal `hit_impact_occurred(intensity)` dengan intensity threshold
- Tidak ada file audio — semua di-generate secara prosedural

---

## Enemy System

### Base Enemy (`enemy.gd`)

Base class untuk semua musuh. Melee default.

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `health` | 30 | HP |
| `speed` | 150.0 | Movement speed |
| `attack_damage` | 8 | Damage serangan |
| `attack_cooldown` | 0.8s | Cooldown antar serangan |
| `attack_range` | 48.0 | Range serangan |
| `knockback_force` | 380.0 | Knockback saat terkena hit |

#### State Machine:

`enum State { CHASING, TELEGRAPHING, ATTACKING, RECOVERING, KNOCKBACK }`

#### Elite Modifiers:

Sistem elite menggunakan 5 modifier unik (bukan simple stat buff):

| Modifier | Efek |
|----------|------|
| `NONE` | Normal |
| `SHIELDED` | Perlu N hit untuk break shield |
| `BERSERKER` | Damage & speed meningkat saat HP rendah |
| `REFLECTIVE` | Memantulkan sebagian damage |
| `SUMMONER` | Memanggil enemy tambahan saat hit |
| `VAMPIRIC` | Lifesteal dari damage ke player |

- Scale visual: 1.25x
- Chance: 15% saat wave ≥ GAMMA (wave 11+)
- Drops: 40% chance Cyber Orb
- Signals: `died`

### Swarm Enemy (`swarm_enemy.gd`)

Tidak ada export vars — menggunakan nilai hardcoded:
- HP: 1
- Speed: 185-215 (random per instance)
- Attack damage: 2
- Attack cooldown: 0.6s
- Movement: chase + sine wave oscillation

### Ranged Enemy (`ranged_enemy.gd`)

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `preferred_range` | 250.0 | Jarak ideal dari player |
| `min_range` | 150.0 | Jarak minimal |
| `fire_rate` | 1.5s | Interval tembak |
| `projectile_scene` | enemy_projectile.tscn | Scene projectile |

Hardcoded base stats: health = 20, speed = 120, attack_damage = 6

Projectile stats (di `enemy_projectile.gd`):
- Speed: 350
- Damage: 4
- Lifetime: 4s

### Charger Enemy (`charger_enemy.gd`)

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `charge_damage` | 8 | Damage saat charge |
| `charge_speed` | 400.0 | Kecepatan charge |
| `charge_distance` | 300.0 | Jarak charge maksimal |
| `charge_telegraph_time` | 0.6s | Waktu telegraph sebelum charge |
| `charge_cooldown` | 3.0s | Cooldown charge |
| `stun_duration` | 1.2s | Durasi stun setelah charge miss/hit |
| `charge_trigger_range` | 250.0 | Jarak trigger charge |

- Base stats: HP 5, walk speed 90, contact damage 5
- Flow: telegraph → charge → stun window

### Mini Boss (`mini_boss.gd`)

Tidak ada export vars — semua nilai hardcoded di `_ready()`:
- HP: 300
- Speed: 60
- Contact damage: 14
- Slam damage: 22, radius 120px, range 100px
- Barrage: 8 projectiles, 8 damage each
- Summon: 4 melee enemies
- Berserk threshold: 40% HP, speed jadi 85, ability cooldown 2.0s
- Signals: `boss_health_changed(current, max_val)`, `boss_defeated`

### Enemy Projectile (`enemy_projectile.gd`)

| Variable | Default | Fungsi |
|----------|---------|--------|
| `speed` | 350.0 | Kecepatan proyektil |
| `damage` | 4 | Damage |
| `lifetime` | 4.0s | Lifetime sebelum auto-delete |

---

## Items

### Cyber Orb (`cyber_orb.gd`)

Enum: `{ HEALTH, ENERGY }`

| Variable | Default | Fungsi |
|----------|---------|--------|
| `type` | HEALTH | Tipe orb |
| `magnet_radius` | 160.0 | Radius mulai tertarik ke player |
| `move_speed` | 420.0 | Kecepatan tertarik ke player |

- Health orb: heal 5 HP
- Energy orb: isi Overclock gauge 15%

### Cyber Wave (`cyber_wave.gd`)

Proyektil dari Overclock mode.

| Variable | Default | Fungsi |
|----------|---------|--------|
| `speed` | 750.0 | Kecepatan wave |
| `damage` | 40 | Damage (ditimpa caller jadi 45) |
| `max_range` | 400.0 | Jarak maksimal |

### Player Shuriken (`player_shuriken.gd`)

Proyektil untuk skill Eclipse Shuriken.

| Variable | Default | Fungsi |
|----------|---------|--------|
| `speed` | 650.0 | Kecepatan shuriken |
| `damage` | 20 | Damage per shuriken |
| `max_range` | 450.0 | Jarak maksimal |

---

## Levels & Modes

### Endless Mode (`endless_mode.gd`)

Wave-based survival mode dengan threat level scaling. Menggantikan sistem kill-threshold lama.

#### Export Vars:

| Variable | Default | Fungsi |
|----------|---------|--------|
| `enemy_scene` | enemy.tscn | Scene melee enemy |
| `ranged_enemy_scene` | ranged_enemy.tscn | Scene ranged enemy |
| `charger_enemy_scene` | charger_enemy.tscn | Scene charger enemy |
| `swarm_enemy_scene` | swarm_enemy.tscn | Scene swarm enemy |
| `mini_boss_scene` | mini_boss.tscn | Scene mini boss |
| `camera_zoom` | (1.7, 1.7) | Zoom kamera |
| `breather_min` | 5.0 | Minimum breather time antar wave (dtk) |
| `breather_max` | 7.0 | Maximum breather time antar wave (dtk) |

#### Wave State Machine:

`enum WaveState { BREATHING, SPAWNING, ACTIVE, BOSS_WARNING, BOSS_ACTIVE, BOSS_REWARD }`

| State | Deskripsi |
|-------|-----------|
| BREATHING | Jeda antar wave (5-7 detik random) |
| SPAWNING | Spawn enemy dalam group (delay 1.0-2.5s antar group) |
| ACTIVE | Menunggu semua enemy di wave terbunuh |
| BOSS_WARNING | Warning sebelum boss spawn |
| BOSS_ACTIVE | Boss sedang aktif |
| BOSS_REWARD | Reward setelah boss mati |

#### Threat Level (berdasarkan wave):

| Threat Level | Waves | Enemies per Wave | Groups |
|-------------|-------|-----------------|--------|
| ALPHA | 1-5 | 3-4 | 1-2 |
| BETA | 6-10 | 4-6 | 2-3 |
| GAMMA | 11-15 | 6-9 | 3-4 |
| DELTA | 16-20 | 9-13 | 4-5 |
| OMEGA | 21+ | 12-18 | 5-7 |

#### Enemy Composition:

| Threat Level | Melee | Ranged | Charger | Swarm |
|-------------|-------|--------|---------|-------|
| ALPHA | 100% | - | - | - |
| BETA | 70% | 30% | - | - |
| GAMMA | 50% | 25% | 15% | 10% (group) |
| DELTA | 40% | 20% | 20% | 20% (group) |
| OMEGA | 30% | 20% | 25% | 25% (group) |

- Boss wave: setiap 10 waves (boss + minimal enemy)
- Elite chance: 15% saat wave ≥ GAMMA
- Orb drop: 40% (60% health, 40% energy)
- Kill streak announcements: double, triple, quadra, penta, rampage, godlike
- Boss health bar UI

### Campaign / Room Base (`room_base.gd`)

- Floor scaling: HP +15 per floor, attack damage +2 per floor
- Upgrade terminal di elevator hub
- Max floors: 10

### Training Ground (`training_ground.gd`)

Debug tools + DPS tracking.

### Elevator Hub & Exit

- `elevator_hub.tscn` — hub antar floor campaign
- `elevator_exit.gd` — trigger ke floor berikutnya
- `wave_spawner.gd` — component spawner wave per room

---

## UI & Settings

### Game HUD (`game_hud.gd`)

CanvasLayer yang menampilkan:
- HP bar + label segmented
- Skill cooldowns (dash, blade spin, shuriken, overclock gauge)
- Dagger marks (soul orbs)
- Score / kill count
- Combo badge + tier
- Wave info label (endless mode)
- Boss health bar
- Kill streak banner

Auto-find player via group `"player"`.

### Settings Manager (`settings_manager.gd`)

Autoload (`/root/SettingsManager`). Menyimpan ke `user://settings.cfg`.

#### Settings yang bisa diubah:

| Setting | Default | Tipe | Section Config |
|---------|---------|------|----------------|
| `master_volume` | 1.0 | float 0-1 | `audio` |
| `sfx_volume` | 1.0 | float 0-1 | `audio` |
| `bgm_volume` | 1.0 | float 0-1 | `audio` |
| `fullscreen` | false | bool | `video` |
| `screen_shake_scale` | 1.0 | float 0-1 | `video` |
| `show_mobile_controls` | false | bool | `ui` |
| `basic_attack_auto_lock` | true | bool | `gameplay` |
| `custom_keybindings` | dict | Dictionary | `input` |

Cara reset: `SettingsManager.reset_to_defaults()`

### Floating Text (`floating_text.gd`)

Damage numbers, heal numbers, status text. Types: `NORMAL`, `CRIT`, `MARK_DASH`, `HEAL`.

### Pause Menu (`pause_menu.gd`)

Toggle pause, buka settings, quit.

### Main Menu (`main_menu.gd`)

Start game, pilih mode (Endless / Campaign / Training).

### Button Prompt (`button_prompt.gd`)

UI prompt untuk eksekusi/parry yang muncul di atas musuh.

---

## Campaign & Upgrades

Campaign progression via `CampaignManager` (autoload).

### Upgrade Terminal (`corpo_terminal.gd`)

3 package upgrade:

| Package | Efek |
|---------|------|
| **Damage Package** | +25% player damage multiplier, +10% crit chance |
| **Speed Package** | +20% max speed |
| **Nano Package** | +25 max HP, full heal |

Upgrades persist antar floor via `CampaignManager` vars:
- `bonus_damage_multiplier`
- `bonus_speed_multiplier`
- `bonus_max_hp`
- `bonus_crit_chance`

---

## Cara Merubah Placeholder / Tweaking Values

### 1. Mengubah nilai gameplay (export vars)

Semua nilai yang bisa di-tweak ada di `@export var` di masing-masing script. Cara termudah:

1. Buka scene player/enemy di Godot Editor
2. Pilih node yang sesuai
3. Ubah nilai di Inspector panel

Atau edit langsung di file `.gd` — cari `@export var` lalu ubah default value-nya.

**Contoh — mengganti kecepatan gerak player:**

File: `scenes/player/components/player_movement.gd`
```gdscript
@export var max_speed: float = 250.0  # Ubah angka ini
```

**Contoh — mengganti damage attack player:**

File: `scenes/player/player.gd`
```gdscript
@export var base_attack_damage: int = 10  # Ubah angka ini
```

### 2. Mengubah scaling / difficulty endless mode

File: `scenes/level/endless_mode.gd`

Cari fungsi `get_threat_level()` untuk batas wave tiap threat level:
```gdscript
func get_threat_level() -> ThreatLevel:
    if current_wave <= 5:
        return ThreatLevel.ALPHA
```

Cari `_spawn_wave_group()` untuk enemy composition:
```gdscript
# Ubah rasio komposisi musuh di sini
```

### 3. Mengubah floor scaling campaign

File: `scenes/level/room_base.gd`

Cari konstanta scaling:
```gdscript
const FLOOR_HEALTH_BONUS := 15   # Ubah
const FLOOR_DAMAGE_BONUS := 2    # Ubah
```

### 4. Mengubah upgrade package

File: `scenes/ui/corpo_terminal.gd`

Cari bagian `apply_upgrade()` atau konstanta package.

### 5. Mengubah input key bindings

**Default (project.godot):** Edit langsung di `project.godot` → `[input]` section.

**Runtime (settings.cfg):** Hapus file `user://settings.cfg` di direktori user Godot project untuk reset.

Atau edit di `scenes/ui/settings_manager.gd`:
```gdscript
custom_keybindings = {
    "dash": KEY_1   # Ganti KEY_1 dengan keycode lain
}
```

### 6. Mengubah nilai player spawn

File: `scenes/player/player.tscn`

Buka di Editor, ubah nilai export vars di node `Player`. Atau ubah di script yang direferensi.

### 7. Mengubah scene references (enemy, projectiles)

Buka scene level (`endless_mode.tscn` atau `room_base.tscn`), cari node yang memiliki `@export var enemy_scene` dan assign scene yang berbeda di Inspector.

Atau edit langsung di script:
```gdscript
@export var enemy_scene: PackedScene = preload("res://scenes/enemy/enemy.tscn")
# Ganti path preload ke scene lain
```

### 8. Mengubah visual / audio settings

File: `scenes/ui/settings_manager.gd`

Default values bisa diubah di bagian `reset_to_defaults()`:
```gdscript
func reset_to_defaults() -> void:
    master_volume = 1.0
    screen_shake_scale = 1.0
    ...
```

### 9. Mengubah UI layout

File TSCN: `scenes/ui/game_hud.tscn`, `scenes/ui/main_menu.tscn`, dll.

Buka di Godot Editor dan edit langsung node-node UI.

### 10. Mengubah marker click-to-move

File: `scenes/player/components/player_movement.gd`

Cari bagian `set_move_target()`:
```gdscript
marker_tween.tween_property(move_marker, "scale", Vector2(1.3, 1.3), 0.25)
marker_tween.tween_property(move_marker, "modulate:a", 0.0, 0.25)
# Ubah durasi, scale, atau warna di sini
```

Scene node: `scenes/player/player.tscn` → `MoveTargetMarker` → `MarkerRing` (ubah warna, ukuran, bentuk ring).

---

## File Map

### Player
| File | Fungsi |
|------|--------|
| `scenes/player/player.gd` | Root player, HP, damage scaling, state machine |
| `scenes/player/player.tscn` | Player scene dengan semua child nodes |
| `scenes/player/components/player_movement.gd` | WASD + click-to-move + marker + brake |
| `scenes/player/components/player_combat.gd` | Attack combo, parry, execution, combo tier, lifesteal |
| `scenes/player/components/player_skills.gd` | Dash, blade spin, shuriken, dagger marks, overclock gauge |
| `scenes/player/components/player_camera.gd` | Kamera, zoom, shake, look-ahead |
| `scenes/player/components/player_sfx.gd` | Audio player berbasis ToneGen |
| `scenes/player/components/player_bot_controller.gd` | AI bot untuk testing/auto-play |
| `scenes/player/components/skill_debug_gizmo.gd` | Debug visual untuk skill |

### Enemy
| File | Fungsi |
|------|--------|
| `scenes/enemy/enemy.gd` | Base melee enemy, shared logic, elite modifiers |
| `scenes/enemy/swarm_enemy.gd` | Swarm enemy (HP 1, fast, sine weave) |
| `scenes/enemy/ranged_enemy.gd` | Ranged enemy (kite + projectile) |
| `scenes/enemy/charger_enemy.gd` | Charger enemy (telegraph + charge) |
| `scenes/enemy/mini_boss.gd` | Mini boss (slam, barrage, summon, berserk) |
| `scenes/enemy/training_dummy.gd` | Training dummy (invulnerable) |
| `scenes/enemy/projectile/enemy_projectile.gd` | Projectile untuk ranged enemy |

### Items
| File | Fungsi |
|------|--------|
| `scenes/items/cyber_orb.gd` | Pickup orb (health atau energy) |
| `scenes/items/cyber_wave.gd` | Projectile wave overclock |
| `scenes/items/player_shuriken.gd` | Projectile shuriken untuk Eclipse Shuriken |

### Level
| File | Fungsi |
|------|--------|
| `scenes/level/endless_mode.gd` | Endless mode wave spawner + threat level scaling |
| `scenes/level/endless_mode.tscn` | Endless mode scene |
| `scenes/level/room_base.gd` | Campaign room base + floor scaling |
| `scenes/level/campaign_manager.gd` | Autoload, progression antar floor |
| `scenes/level/training_ground.gd` | Training ground debug mode |
| `scenes/level/elevator_hub.gd` | Elevator hub antar floor |
| `scenes/level/elevator_exit.gd` | Trigger ke floor berikutnya |
| `scenes/level/components/wave_spawner.gd` | Wave spawner component |

### UI
| File | Fungsi |
|------|--------|
| `scenes/ui/game_hud.gd` | HUD player (HP, skill, combo, score, wave info) |
| `scenes/ui/game_hud.tscn` | HUD scene |
| `scenes/ui/main_menu.gd` | Main menu |
| `scenes/ui/pause_menu.gd` | Pause menu + settings |
| `scenes/ui/game_over_overlay.gd` | Game over overlay |
| `scenes/ui/settings_manager.gd` | Autoload settings (audio, video, input) |
| `scenes/ui/settings_menu.gd` | Settings menu UI |
| `scenes/ui/floating_text.gd` | Damage/status floating text |
| `scenes/ui/corpo_terminal.gd` | Upgrade terminal campaign |
| `scenes/ui/mobile_layout.gd` | Mobile touch controls |
| `scenes/ui/virtual_joystick.gd` | Virtual joystick untuk mobile |
| `scenes/ui/button_prompt.gd` | Button prompt UI (execute/parry) |
| `scenes/ui/bot_analytics_overlay.gd` | Overlay analytics bot |

### Audio
| File | Fungsi |
|------|--------|
| `scenes/audio/tone_generator.gd` | Tone generation utility untuk SFX prosedural |
