# Eclipse Arena

**Eclipse Arena** adalah game top-down cyberpunk action RPG berbasis **Godot Engine 4.7**. Combat saat ini berpusat pada movement cepat, 3-hit cleave combo, Dagger Marks dari Blade Spin, Enhanced Dash Slash, dan Cyber Overclock.

## Kontrol Game

| Aksi | Tombol / Input | Deskripsi |
| :--- | :--- | :--- |
| Movement | `W`, `A`, `S`, `D` | Pergerakan bebas 8 arah |
| Click to Move | `Klik Kanan` | Bergerak ke posisi kursor |
| Basic Cleave | `Klik Kiri` | 3-hit combo dengan crit chance dan finisher AoE |
| Utility Dash | `Q` atau `Space` | Dash 3 charge, recharge otomatis, memberi i-frame dan scatter/stun ringan ke musuh |
| Blade Spin | `2` | AoE damage yang memberi Dagger Marks |
| Cyber Overclock | `E` atau `3` | Mode hyper sementara: speed, attack speed, Cyber Wave, lifesteal, dan full Dagger Marks |

## Sistem Combat Aktif

- Player HP dasar: `100`.
- Base movement speed: `250`.
- Basic Cleave: base damage `35`, crit chance `25%`, crit multiplier `2x`.
- 3-hit combo: hit 1 `1.0x`, hit 2 `1.25x`, hit 3 `1.85x` dan radial AoE.
- Blade Spin: cooldown `5s`, radius `190px`, base damage `45`, memberi `1-3` Dagger Marks.
- Enhanced Dash Slash: konsumsi 1 Dagger Mark, base damage `60`, heal `3 HP` atau `5 HP` saat Overclock, mengurangi cooldown Blade Spin `1s`.
- Cyber Overclock: cooldown `15s`, durasi `6s`, mengisi 3 Dagger Marks, memberi `+30%` speed, attack cooldown `40%` lebih cepat, Cyber Wave `45` damage, dan lifesteal `15%`.
- Flow State: aktif saat combo kill mencapai 5, memberi `+15%` speed selama combo timer masih aktif.

## Struktur Proyek

- `PROJECT_SUMMARY.md`: dokumentasi sistem dan balancing.
- `scenes/player/player.gd`: movement, HP, combo, dash, Blade Spin, Dagger Marks, Overclock.
- `scenes/enemy/`: variasi enemy, projectile, dan mini-boss.
- `scenes/level/endless_mode.gd`: endless spawner, kill combo, Flow State, boss milestone.
- `scenes/level/room_base.gd`: campaign room, spawn marker, floor scaling.
- `scenes/level/campaign_manager.gd`: floor progression dan upgrade persistent campaign.
- `scenes/ui/`: HUD, pause menu, settings, floating combat text, game over.

## Cara Menjalankan Project

1. Buka **Godot Engine 4.7+**.
2. Buka direktori project `eclipse-arena`.
3. Jalankan dari main menu atau langsung scene `res://scenes/level/endless_mode.tscn`.

## Status Singkat

- Selesai: hybrid movement, click-to-move, cleave combo, dash, Blade Spin, Dagger Marks, Cyber Overclock, enemy variety, mini-boss, HUD cooldown, HP/game over, campaign upgrade, room floor scaling.
- Belum utama: SFX, polish particle/VFX lanjutan, balancing playtest final.
