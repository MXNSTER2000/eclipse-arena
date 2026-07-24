# Eclipse Arena - Project Summary & Progress

**Tanggal Laporan:** 24 Juli 2026  
**Engine:** Godot Engine 4.7 (Mobile Renderer, Direct3D 12 Driver)  
**Genre:** Fast-Paced Top-Down Cyberpunk Action RPG / Hack-and-Slash  

---

## 1. Ringkasan Proyek (Project Summary)

**Eclipse Arena** adalah game top-down action RPG berkecepatan tinggi dengan estetika sci-fi / cyberpunk. Player mengendalikan seorang pahlawan bertarung melawan gelombang musuh di atas arena lift bergerak (*elevator arena*). Game ini menggabungkan mekanisme kontrol hibrida (WASD & Click-to-Move khas MOBA/ARPG), combo resource (*Cyber Charge*), serang balasan secepat kilat (*Chain-Reset Dash*), dan kemampuan ultimate area (*Soul Nova*).

---

## 2. Fitur & Mekanik Game yang Telah Diimplementasikan

### 🎮 Kontrol & Pergerakan (Movement & Controls)
- **Hibrida WASD + Click-to-Move:** Player dapat bergerak menggunakan tombol keyboard (`W`, `A`, `S`, `D`) atau mengklik kanan pada layar untuk bergerak ke posisi kursor (*MOBA/ARPG style*).
- **Target Marker:** Indikator visual hijau yang membesar dan memudar (*animated tween*) saat player mengklik kanan lokasi pergerakan.
- **Mouse Aiming:** Visual arah hadap (*Facing Indicator*) dan area serangan player selalu menghadap ke posisi kursor mouse secara dinamis.

### ⚔️ Sistem Pertarungan & Mekanik Resource (Combat & Resource Systems)
- **Basic Cleave Attack (Klik Kiri):** Serangan tebasan busur 90° berbasis deteksi bentuk fisika `PhysicsShapeQueryParameters2D`. Memberikan 1 poin *Cyber Charge* saat berhasil mengenai musuh.
- **Resource System (Cyber Charge / Soul Orbs):** Maksimal 3 charge yang tersimpan dalam indikator HUD visual (*Soul Orbs*).
- **Powered Dash & Chain Reset (`Q` / `Space`):**
  - **Regular Dash:** Pergerakan cepat tanpa energi.
  - **Powered Dash:** Mengonsumsi 1 *Cyber Charge* untuk mengaktifkan hitbox serangan saat dash (memberikan 2 damage ke musuh yang dilewati).
  - **Chain Reset Mechanic:** Jika musuh terbunuh oleh *Powered Dash*, cooldown dash **langsung di-reset (0.0 detik)** dan memicu efek freeze-frame (*hitstop*) singkat.
- **Soul Nova Ultimate (`E`):** Membutuhkan 3 *Cyber Charge* penuh. Melancarkan ledakan 360° dengan radius 250px yang memberikan 3 damage ke seluruh musuh di sekitarnya.
- **Hitstop / Freeze Frame Effect:** Efek perlambatan waktu sejenak (`Engine.time_scale`) untuk memberikan dampak hit yang sangat memuaskan (*juicy game feel*).
- **Floating Combat Text (Damage Numbers):** Teks melayang animasi saat mendamage musuh maupun saat player ter-damage:
  - **Tebasan Biasa:** Angka emas/kuning (`1`).
  - **Dash / Crit / Ultimate Hit:** Angka merah/oranye (*CRIT 2!*, *CRIT 3!*) dengan ukuran lebih besar dan efek pop-in.
  - **Player Ter-Damage:** Angka merah neon dengan tanda minus (`-10`) yang melayang dari posisi player.
- **Sistem HP Player & Kontrak Kontak Musuh:** Player memiliki `max_health = 100` dengan invincibility frames (0.4s i-frame), visual hit flash merah, dan indikator HP di UI.

### 🤖 Musuh & Spawner (Enemy AI & Wave Spawner)
- **Enemy AI & Contact Attack:** Musuh mendeteksi lokasi player, mengejar secara konstan, dan memberikan 10 damage ke player saat terjadi kontak.
- **Hit Reaction & Death:** Flash animasi warna merah saat menerima damage, dan sinyal `died` yang terhubung ke skor game.
- **Endless Wave Spawner:** Spawner memunculkan musuh secara berkala dalam radius cincin (650px - 850px) di luar area pandang kamera.

### 🎨 Visual, HUD & Shader
- **Action Bar & Health HUD:** UI bergaya Dota/Diablo di bagian bawah layar yang menampilkan Health Bar (`HEALTH: 100 / 100`), slot keahlian, cooldown overlay transparan, countdown timer angka, dan pip *Soul Orbs*.
- **Camera Tracking:** Kamera 2D yang mengikuti posisi player secara halus (*smooth lerp*).
- **Elevator Background Shader:** Custom shader `.gdshader` dengan efek kisi isometrik 2:1 dan streak kecepatan bergerak yang mensimulasikan platform lift meluncur ke atas.

### 🧩 Integrasi MCP (Godot AI Plugin)
- Terintegrasi dengan addon `godot_ai` yang memungkinkan agen AI memantau state editor, membaca log runtime, mengontrol scene, dan mengeksekusi pengujian secara otomatis.

---

## 3. Struktur File Utama Proyek

```
eclipse-arena/
├── project.godot                     # Konfigurasi proyek & Input Map
├── scenes/
│   ├── level/
│   │   ├── endless_mode.tscn         # Endless Mode Scene (Level, UI, Spawner, Camera)
│   │   └── endless_mode.gd           # Endless Mode Logika Game Loop, Spawner, & Update HUD
│   ├── player/
│   │   ├── player.tscn               # Node Player 2D (Hitboxes, Visuals)
│   │   └── player.gd                 # Logika Kontrol, Dash, Combat, HP & Charges
│   ├── enemy/
│   │   ├── enemy.tscn                # Node Musuh 2D
│   │   └── enemy.gd                  # AI Pelacak, Attack Player & Logika Health
│   └── ui/
│       ├── floating_text.gd          # Kelas Floating Combat Text Animasi
│       ├── game_over_overlay.tscn    # Scene terpisah untuk Game Over Screen
│       └── game_over_overlay.gd      # Logika & Animasi Game Over Screen
├── shaders/
│   └── elevator_background.gdshader  # Shader Background Lift Isometrik
└── addons/
    └── godot_ai/                     # Addon Godot AI MCP Integration
```

---

## 4. Status Kemajuan Proyek (Progress Tracker)

| Kategori | Fitur | Status | Deskripsi |
| :--- | :--- | :---: | :--- |
| **Movement** | WASD Movement | ✅ Selesai | Movement 8 arah berbasis kecepatan |
| **Movement** | Click-to-Move | ✅ Selesai | Navigasi klik kanan dengan marker visual |
| **Combat** | Basic Cleave Attack | ✅ Selesai | Serangan busur 90° menghadap kursor |
| **Combat** | Cyber Charge System | ✅ Selesai | Penambahan charge dari hit serangan |
| **Combat** | Powered Dash | ✅ Selesai | Dash kecepatan tinggi dengan efek hitbox |
| **Combat** | Dash Kill Chain Reset | ✅ Selesai | Cooldown reset otomatis saat membunuh musuh |
| **Combat** | Soul Nova Skill | ✅ Selesai | Serangan ultimate area 360° |
| **Combat / UI**| Floating Combat Text | ✅ Selesai | Teks damage melayang saat mendamage & terdamage |
| **Gameplay** | Player Health & Contact Damage | ✅ Selesai | Player HP (100 HP), i-frame 0.4s, dan enemy contact damage |
| **Game Over** | Game Over Screen & Restart | ✅ Selesai | Layar kematian cyberpunk, statistik skor akhir, tombol Restart & Quit |
| **UI / System**| Pause Menu & Settings | ✅ Selesai | Toggle ESC / P, kontrol volume (Master, SFX, BGM), Fullscreen, Screen Shake, & save user://settings.cfg |
| **Game Loop** | Spawner Wave | ✅ Selesai | Spawner melingkar di luar kamera |
| **Game Loop** | Score System | ✅ Selesai | Pencatatan jumlah musuh yang dikalahkan |
| **UI / HUD** | Action Bar & Health HUD | ✅ Selesai | Slot skill, cooldown overlay, Soul Orbs, dan HP Bar |
| **VFX** | Elevator Shader | ✅ Selesai | Grid isometrik bergerak continuous |
| **VFX** | Hitstop / Freeze Frame | ✅ Selesai | Efek lambat waktu saat kill / ultimate |
| **Audio** | Sound Effects (SFX) | 🔲 Belum | Efek suara tebasan, dash, nova, dan death |
| **Content** | Variasi Musuh | 🔲 Belum | Musuh jarak jauh, mini-boss, dan boss |

---

## 5. Langkah Selanjutnya (Roadmap & Next Tasks)

1. **Sistem HP Player & Game Over Loop:**
   - Menambahkan komponen darah (Health) pada Player.
   - Menambahkan mekanik musuh memberikan damage ke Player saat kontak/menyerang.
   - Menampilkan UI Game Over ketika HP Player habis dan tombol Restart.

2. **Audio & Visual Juice (Juiciness):**
   - Menambahkan efek suara (SFX) tebasan pedang, dash, ledakan Soul Nova, dan efek hit.
   - Menambahkan GPU Particles untuk jejak dash (*trail effect*), cipratan darah/percikan energi musuh saat terbunuh.
   - Efek *Screen Shake* saat Soul Nova aktif.

3. **Pengembangan Tipe Musuh (Enemy Variety):**
   - **Ranged Enemy:** Musuh menembak proyektil dari kejauhan.
   - **Charger / Heavy Enemy:** Musuh dengan HP tebal yang melakukan charge ke arah player.
