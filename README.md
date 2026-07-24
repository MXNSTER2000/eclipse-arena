# Eclipse Arena ⚔️⚡

**Eclipse Arena** adalah game Top-Down Cyberpunk Action RPG berbasis **Godot Engine 4.7** yang menampilkan pertempuran cepat di atas platform lift meluncur (*Elevator Arena*). Game ini menggunakan mekanisme kontrol hibrida, sistem energi *Cyber Charge*, *Chain-Reset Dash*, dan skill *Soul Nova*.

---

## 🎮 Kontrol Game

| Aksi | Tombol / Input | Deskripsi |
| :--- | :--- | :--- |
| **Movement (WASD)** | `W`, `A`, `S`, `D` | Pergerakan bebas 8 arah |
| **Click to Move** | `Klik Kanan` (Hold / Click) | Navigasi otomatis ke lokasi kursor |
| **Basic Cleave Attack** | `Klik Kiri` | Tebasan busur 90° ke arah kursor (Gain 1 Cyber Charge on hit) |
| **Powered Dash** | `Q` atau `Spasi` | Dash cepat. Mengonsumsi 1 Charge untuk merusak musuh. **Reset CD on kill!** |
| **Soul Nova (Ultimate)** | `E` | Melancarkan ledakan 360° (membutuhkan 3 Cyber Charges) |

---

## 📁 Struktur Proyek

- 📜 **`PROJECT_SUMMARY.md`**: Dokumentasi detail mengenai fitur, arsitektur, dan status progress proyek.
- 🎮 **`scenes/level/endless_mode.tscn`**: Scene Endless Mode tempat arena spawner, kamera, dan UI Action Bar.
- 🗡️ **`scenes/player/player.gd`**: Karakter utama dengan sistem movement, combat cleave, dash, charge, dan soul nova.
- 👾 **`scenes/enemy/enemy.gd`**: AI musuh pelacak player dan mekanisme menerima damage/kematian.
- 🎨 **`shaders/elevator_background.gdshader`**: Shader latar belakang lift isometrik 2:1 berkecepatan tinggi.

---

## 🚀 Cara Menjalankan Project

1. Buka **Godot Engine 4.7+**.
2. Impor atau buka proyek pada direktori `eclipse-arena`.
3. Tekan **F5** atau klik tombol **Play** di kanan atas editor (Scene utama: `res://scenes/ui/main_menu.tscn` / `res://scenes/level/endless_mode.tscn`).

---

## 📋 Status Progress Singkat

- ✅ Movement Hybrid WASD + Click-to-Move
- ✅ Basic 90° Cleave Attack + Charge Generation
- ✅ Powered Dash + Instant Reset On Kill
- ✅ Soul Nova 360° Ultimate
- ✅ Spawner Wave Melingkar
- ✅ HUD Action Bar & Cooldown Overlay
- ✅ Elevator Background Shader Isometrik
- 🔲 Sistem HP Player & Game Over (*In Progress*)
- 🔲 SFX Audio & GPU Particle Effects (*In Progress*)
