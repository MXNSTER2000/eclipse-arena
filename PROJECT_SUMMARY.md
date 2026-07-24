# Eclipse Arena - Project Summary & Progress

**Tanggal Laporan:** 24 Juli 2026  
**Engine:** Godot Engine 4.7 (Mobile Renderer, Direct3D 12 Driver)  
**Genre:** Fast-Paced Top-Down Cyberpunk Action RPG / Hack-and-Slash  

---

## 1. Ringkasan Proyek (Project Summary)

**Eclipse Arena** adalah game top-down action RPG berkecepatan tinggi dengan estetika sci-fi / cyberpunk. Player mengendalikan seorang pahlawan bertarung melawan gelombang musuh di atas arena lift bergerak (*elevator arena*) maupun ruangan fasilitas Arasaka Cybernetics. Game ini menggabungkan mekanisme kontrol hibrida (WASD & Click-to-Move khas MOBA/ARPG serta Mobile Virtual Joystick), combo resource (*Cyber Charge*), serang balasan secepat kilat (*Chain-Reset Dash*), dan kemampuan ultimate area (*Soul Nova*).

---

## 2. Fitur & Mekanik Game yang Telah Diimplementasikan

### 🎮 Kontrol & Pergerakan (Movement & Controls)
- **Hibrida WASD + Click-to-Move + Mobile Touch:** 
  - Player dapat bergerak menggunakan tombol keyboard (`W`, `A`, `S`, `D`), klik kanan kursor (*MOBA/ARPG style*), atau Virtual Joystick untuk platform mobile.
- **Target Marker:** Indikator visual hijau yang membesar dan memudar (*animated tween*) saat player mengklik lokasi pergerakan.
- **Mouse & Touch Aiming:** Visual arah hadap (*Facing Indicator*) dan area serangan player selalu menghadap ke posisi kursor/target secara dinamis.

### ⚔️ Sistem Pertarungan & Mekanik Resource (Combat & Resource Systems)
- **Basic Cleave Attack (Klik Kiri / Basic Attack):** Serangan tebasan busur 90° berbasis deteksi bentuk fisika `PhysicsShapeQueryParameters2D`. Memberikan 1 poin *Cyber Charge* saat berhasil mengenai musuh.
- **Resource System (Cyber Charge / Soul Orbs):** Maksimal 3 charge yang tersimpan dalam indikator HUD visual (*Soul Orbs*).
- **Powered Dash & Chain Reset (`Q` / `Space`):**
  - **Regular Dash:** Pergerakan cepat tanpa energi.
  - **Powered Dash:** Mengonsumsi 1 *Cyber Charge* untuk mengaktifkan hitbox serangan saat dash (memberikan 2 damage ke musuh yang dilewati).
  - **Chain Reset Mechanic:** Jika musuh terbunuh oleh *Powered Dash*, cooldown dash **langsung di-reset (0.0 detik)** dan memicu efek freeze-frame (*hitstop*) singkat.
- **Soul Nova Ultimate (`E`):** Membutuhkan 3 *Cyber Charge* penuh. Melancarkan ledakan 360° dengan radius 250px yang memberikan 3 damage ke seluruh musuh di sekitarnya.
- **Hitstop / Freeze Frame Effect:** Efek perlambatan waktu sejenak (`Engine.time_scale`) untuk memberikan dampak hit yang sangat memuaskan (*juicy game feel*).
- **Floating Combat Text System:** Teks melayang animasi dengan tipe fleksibel (`NORMAL`, `CRIT`, `MARK_DASH`, `HEAL`) untuk damage player/musuh, status (seperti `STUNNED!`, `MINI-BOSS BERSERK!`), serta pickup item (`+5 HP`, `+25 ENERGY`).
- **Sistem HP Player & Kontrak Kontak Musuh:** Player memiliki `max_health = 100` dengan invincibility frames (0.4s i-frame), visual hit flash merah, dan indikator HP di UI.

### 🤖 Variasi Musuh & AI (Enemy Roster & Wave Spawner)
- **Basic Enemy:** Musuh standar pelacak player dengan serangan kontak.
- **Swarm Enemy:** Musuh kecil berkecepatan tinggi yang menyerang dalam jumlah banyak.
- **Charger Enemy:** Musuh berat dengan mekanik *windup charge* menerjang player.
- **Ranged Enemy:** Musuh jarak jauh yang menembakkan proyektil cyberpunk ke arah player.
- **Mini-Boss:** Musuh elit berukuran besar dengan *state machine* lengkap (*Walking*, *Slam Windup*, *AoE Slamming*, *Summoning Swarm*, *Bullet Barrage*, dan *Phase 2 Berserk State* saat HP < 40%).
- **Endless Wave Spawner:** Spawner memunculkan variasi musuh secara berkala dalam radius cincin (650px - 850px) di luar area pandang kamera.

### 🎒 Pickups & Interactive World
- **Cyber Orbs:** Item drop dari musuh/chest dengan daya tarik magnetik ke player (Pickup HP +5 dan Energy +25).
- **Cyber Wave:** Gelombang pulsa energi pembakar/pembersih area.
- **Elevator Hub & Elevator Exit:** Elevator transisi antar wave/ruangan dengan indikator visual dan deteksi interaksi.
- **Corpo Terminal:** Terminal korporat interaktif untuk lore/pembelian upgrade.

### 🎨 Visual, UI, HUD & Settings
- **Action Bar & Health HUD:** UI bergaya Dota/Diablo di bagian bawah layar yang menampilkan Health Bar (`HEALTH: 100 / 100`), slot keahlian, cooldown overlay transparan, countdown timer angka, dan pip *Soul Orbs*.
- **Main Menu & Pause Menu:** Menu utama cyberpunk, Pause Menu (ESC/P) dengan opsi pengontrolan Audio (Master, SFX, BGM), Fullscreen Toggle, Screen Shake adjustment, dan penulisan konfigurasi ke `user://settings.cfg`.
- **Game Over Overlay:** Layar kematian dengan resume statistik musuh yang dikalahkan, wave yang dicapai, dan tombol Restart/Quit.
- **Mobile Layout & Virtual Joystick:** UI khusus perangkat mobile dengan kontrol joystick analog dan tombol aksi.
- **Camera Tracking:** Kamera 2D yang mengikuti posisi player secara halus (*smooth lerp*).
- **Elevator Background Shader:** Custom shader `.gdshader` dengan efek kisi isometrik 2:1 dan streak kecepatan bergerak yang mensimulasikan platform lift meluncur ke atas.

---

## 3. Struktur File Utama Proyek

```
eclipse-arena/
├── project.godot                     # Konfigurasi proyek & Input Map
├── PROJECT_SUMMARY.md                # Dokumentasi ringkasan proyek & tracker
├── scenes/
│   ├── level/
│   │   ├── endless_mode.tscn         # Mode Utama Endless Arena (Level, Spawner, Camera)
│   │   ├── endless_mode.gd           # Logika Wave Loop, Spawner, & Game Management
│   │   ├── elevator_hub.tscn         # Area Hub Elevator Transisi
│   │   ├── elevator_exit.tscn        # Node Exit Elevator dengan Trigger Interaksi
│   │   ├── room_base.gd              # Base Script untuk Ruangan Campaign
│   │   └── campaign_manager.gd       # Manager Alur Campaign & Ruangan
│   ├── player/
│   │   ├── player.tscn               # Node Player 2D (Hitboxes, Visuals)
│   │   └── player.gd                 # Logika Kontrol, Dash, Combat, HP & Charges
│   ├── enemy/
│   │   ├── enemy.tscn / enemy.gd     # Base Enemy Class & Contact Attack
│   │   ├── swarm_enemy.tscn / .gd    # Musuh Swarm Cepat
│   │   ├── charger_enemy.tscn / .gd  # Musuh Heavy Charger
│   │   ├── ranged_enemy.tscn / .gd   # Musuh Penembak Ranged
│   │   ├── mini_boss.tscn / .gd      # Mini-Boss Multi-Phase & State Machine
│   │   └── projectile/               # Scene Proyektil Musuh
│   ├── items/
│   │   ├── cyber_orb.tscn / .gd      # Health & Energy Magnet Pickup
│   │   └── cyber_wave.tscn / .gd     # Energy Wave Item
│   └── ui/
│       ├── floating_text.gd          # Kelas Floating Combat Text Animasi & Types
│       ├── game_over_overlay.tscn    # Layar Game Over & Result Screen
│       ├── main_menu.tscn / .gd      # Main Menu Game
│       ├── pause_menu.tscn / .gd     # Menu Pause & Pengaturan (Settings)
│       ├── settings_manager.gd       # Pengelolaan Konfigurasi User Config
│       ├── corpo_terminal.tscn / .gd # Terminal Interaktif Lore/Upgrade
│       └── virtual_joystick.tscn     # Kontrol Touch/Joystick Mobile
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
| **Movement** | Mobile Touch / Joystick | ✅ Selesai | Virtual Joystick analog untuk platform touch |
| **Combat** | Basic Cleave Attack | ✅ Selesai | Serangan busur 90° menghadap kursor |
| **Combat** | Cyber Charge System | ✅ Selesai | Penambahan charge dari hit serangan |
| **Combat** | Powered Dash | ✅ Selesai | Dash kecepatan tinggi dengan efek hitbox |
| **Combat** | Dash Kill Chain Reset | ✅ Selesai | Cooldown reset otomatis saat membunuh musuh |
| **Combat** | Soul Nova Skill | ✅ Selesai | Serangan ultimate area 360° |
| **Combat / UI**| Floating Combat Text | ✅ Selesai | Teks damage/status/heal melayang berparameter tipe |
| **Gameplay** | Player Health & Contact Damage | ✅ Selesai | Player HP (100 HP), i-frame 0.4s, dan contact damage |
| **Enemy Variety**| Basic, Swarm, Charger, Ranged | ✅ Selesai | Variasi 4 jenis musuh biasa dengan pola serangan unik |
| **Enemy Variety**| Mini-Boss State Machine | ✅ Selesai | Boss dengan serangan AoE Slam, Summon, Barrage & Berserk Phase |
| **Items / World**| Cyber Orbs & Cyber Wave | ✅ Selesai | Item magnetik HP/Energy drop & Wave Item |
| **Campaign** | Room Base & Campaign Manager | ✅ Selesai | Sistem struktur level/ruangan & elevator exit |
| **Game Over** | Game Over Screen & Restart | ✅ Selesai | Layar kematian cyberpunk, statistik skor akhir, tombol Restart & Quit |
| **UI / System**| Pause Menu & Settings | ✅ Selesai | Toggle ESC / P, kontrol volume (Master, SFX, BGM), Fullscreen, Screen Shake, & save `user://settings.cfg` |
| **UI / World** | Main Menu & Corpo Terminal | ✅ Selesai | Menu utama & terminal interaktif |
| **Game Loop** | Spawner Wave | ✅ Selesai | Spawner melingkar di luar kamera |
| **Game Loop** | Score System | ✅ Selesai | Pencatatan jumlah musuh yang dikalahkan & wave count |
| **UI / HUD** | Action Bar & Health HUD | ✅ Selesai | Slot skill, cooldown overlay, Soul Orbs, dan HP Bar |
| **VFX** | Elevator Shader | ✅ Selesai | Grid isometrik bergerak continuous |
| **VFX** | Hitstop / Freeze Frame | ✅ Selesai | Efek lambat waktu saat kill / ultimate |
| **Audio** | Sound Effects (SFX) | 🔲 Belum | Efek suara tebasan, dash, nova, dan death |

---

## 5. Langkah Selanjutnya (Roadmap & Next Tasks)

1. **Audio Implementation (SFX & BGM):**
   - Menambahkan efek suara (SFX) tebasan pedang, dash, ledakan Soul Nova, hit, dan death.
   - Integrasi BGM Synthwave/Cyberpunk yang dinamis mengikuti intensitas wave.

2. **Visual Juice & GPU Particles:**
   - Menambahkan GPU Particles untuk jejak dash (*trail effect*), percikan api/darah neon saat musuh tertebas.
   - Perbaikan lighting 2D / CanvasModulate untuk suasana cyberpunk yang lebih dramatis.

3. **Campaign Mode Progression & Upgrades:**
   - Pengintegrasian modul upgrade pada `CorpoTerminal` menggunakan Cyber Energy yang dikumpulkan.
