# 🎮 Eclipse Arena — Ide Improvement Mechanic

Berdasarkan analisis codebase: player combat, enemy AI, endless mode, dan campaign system.

---

## 🔴 Prioritas Tinggi — Core Combat Feel

### 1. Parry / Perfect Guard System
> Mekanik defensif aktif — saat ini player hanya punya dash (dodge) tanpa opsi counter.

- **Input**: `Right Click` tap (bukan hold), atau key `F`
- **Window**: 0.2s parry window setelah input
- **Efek sukses**: Reflect projectile ranged enemy, stun attacker 1s, instant +1 Dagger Mark
- **Efek gagal**: Player locked 0.3s (punish window)
- **Kenapa bagus**: Menambah skill ceiling, bikin combat lebih interaktif — bukan cuma "hit, dash, repeat". Synergy langsung dengan Dagger Mark loop.

### 2. Execution / Finisher pada Enemy Low HP
> Saat enemy HP rendah, bisa di-execute untuk bonus reward.

- **Trigger**: Enemy di bawah 20% HP muncul visual indicator (glow merah)
- **Input**: Tekan `F` dekat enemy yang glow
- **Efek**: Animasi kill instan, guaranteed orb drop, +2 combo count, AoE fear ke enemy terdekat (mereka mundur 1s)
- **Kenapa bagus**: Risk-reward — kamu harus masuk jarak dekat. Bikin gameplay "mancing" enemy ke low HP lebih rewarding.

### 3. Dash Cancel → Attack (Momentum Slash)
> Dash saat ini murni utility (0 damage). Bisa ditambah opsi offensive.

- **Mechanic**: Kalau player menekan `Left Click` selama dash, langsung cancel dash menjadi forward slash
- **Damage**: `1.5x` base attack, selalu knockback besar
- **Trade-off**: Consume 1 extra dash charge, i-frame langsung habis
- **Kenapa bagus**: Bikin dash lebih versatile, reward aggressive play.

---

## 🟡 Prioritas Sedang — Progression & Depth

### 4. Weapon Mastery / Passive Skill Tree (Endless Mode)
> Saat ini endless mode hanya scale spawn rate. Tidak ada power growth untuk player.

- **System**: Setiap 25 kills, player pilih 1 dari 3 random passive buff (roguelike style):
  - 🗡️ *Hemorrhage*: Basic attacks apply bleed (2 damage/sec for 3s, stacks 3x)
  - ⚡ *Chain Lightning*: 20% chance hit splash ke 2 enemy terdekat (50% damage)
  - 🛡️ *Adrenaline*: Setiap kill dibawah 30% HP, heal 10 HP
  - 🔄 *Ricochet Marks*: Enhanced Dash Slash hit enemy kedua terdekat (30% damage)
  - 💨 *Phantom Step*: Dash meninggalkan afterimage yang explode 2s kemudian
  - 🔥 *Overclock Echo*: Cyber Wave pierce melalui enemy (tidak berhenti di hit pertama)
- **Kenapa bagus**: Replayability massif, setiap run terasa berbeda.

### 5. Elite Enemy Modifiers
> Enemy saat ini flat stats. Bikin versi "elite" dengan special modifier.

- **Spawn rule**: Setelah 40+ kills (endless), 15% chance enemy spawn sebagai Elite
- **Visual**: Aura warna + slightly larger size
- **Possible modifiers** (random 1):
  - 🟣 *Shielded*: Immune sampai shield pecah (butuh 3 hit)
  - 🔴 *Berserker*: 2x speed tapi 50% HP
  - 🔵 *Reflective*: 1x reflect damage back ke player saat pertama kali dihit
  - 🟡 *Summoner*: Spawn 2 swarm enemy saat mati
  - 🟢 *Vampiric*: Heal 1 HP per hit ke player
- **Reward**: Guaranteed orb drop + double combo count
- **Kenapa bagus**: Bikin late-game endless lebih unpredictable, force player adaptasi.

### 6. Campaign Upgrade Rework — Branching Paths
> Upgrade terminal saat ini 3 flat packages. Bisa lebih menarik.

- **Tier system**: Floor 1-3 = Tier 1 upgrades, Floor 4-6 = Tier 2, Floor 7-10 = Tier 3
- **Tier 1** (basic buffs): Current packages tetap
- **Tier 2** (skill mods):
  - *Blade Spin → Blade Vortex*: Spin menarik enemy ke pusat (vacuum effect)
  - *Dash → Phase Dash*: Dash through enemies deals 15 damage
  - *Overclock → Overclock Surge*: Duration +3s tapi cooldown +5s
- **Tier 3** (ultimate upgrades):
  - *Cyber Ascension*: Overclock juga memberi flight (ignore collision + AoE pulse setiap 1s)
  - *Mark of the Reaper*: Max Dagger Marks +2, Enhanced Dash Slash chains automatically
  - *Undying Protocol*: 1x revive per floor dengan 30% HP + burst AoE

---

## 🟢 Prioritas Rendah — Polish & Juice

### 7. Environmental Hazards di Arena
> Arena saat ini static platform. Bisa lebih dynamic.

- **Hazard types**:
  - ⚡ *Electrified Zones*: Area random yang pulse damage setiap 2s (damage both player & enemies)
  - 🔥 *Laser Grid*: Laser beams yang rotate, harus dodge (dash i-frame works)
  - 💀 *Void Pits*: Area yang muncul temporary, instant kill enemy yang masuk + big damage ke player
- **Spawn**: Mulai muncul setelah 60+ kills di endless mode
- **Kenapa bagus**: Arena jadi lebih dynamic, positioning matters.

### 8. Combo Reward Tiers (Beyond Kill Streak)
> Combo system saat ini hanya Flow State (+15% speed di 5 combo). Bisa lebih impactful.

| Combo | Reward |
|-------|--------|
| 5 | Flow State (+15% speed) — *sudah ada* |
| 10 | **Frenzy**: +20% attack speed selama combo aktif |
| 15 | **Bloodlust**: Basic attacks heal 1 HP per hit |
| 25 | **Overdrive**: Semua skill cooldown -30% |
| 50 | **Untouchable**: Permanent i-frame 0.1s setiap kill |

### 9. Energy Orb Mechanic (Currently Visual Only!)
> `Energy orb chance: 40%, currently visual/status only` — ini opportunity besar.

- **Proposal**: Energy orb mengisi "Overclock Gauge" sebesar 15% per orb
- **Artinya**: Player yang farming combo bisa dapat Overclock lebih sering
- **Synergy**: Combo kills → orb drops → faster Overclock → more Dagger Marks → more kills → loop!

### 10. Boss Mechanic Expansion
> Mini Boss saat ini punya: Slam, Barrage, Summon, Berserk. Bisa ditambah fase.

- **Phase 2 (40% HP — sudah ada Berserk)**: Tambah "Shockwave Dash" — boss charge ke player seperti Charger tapi AoE shockwave di endpoint
- **Phase 3 (15% HP)**: Boss desperate mode — continuous slam spam + arena shrink (outer ring jadi damage zone)
- **Milestone Boss Variants**: Setiap 100 kills, boss berbeda:
  - Kill 50: Current mini boss
  - Kill 100: Twin boss (2 mini boss tapi 60% HP masing-masing)
  - Kill 150: Speed boss (double speed, half HP, no summon, pure melee aggro)

---

## 🎯 Quick Wins — Bisa Diimplement Cepat

| Ide | Effort | Impact |
|-----|--------|--------|
| Energy Orb → Overclock gauge | ⭐ Low | 🔥 High |
| Combo reward tiers | ⭐ Low | 🔥 High |
| Dash cancel → attack | ⭐⭐ Medium | 🔥 High |
| Elite enemy modifiers | ⭐⭐ Medium | 🔥🔥 Very High |
| Parry system | ⭐⭐⭐ High | 🔥🔥 Very High |
| Roguelike passive buffs | ⭐⭐⭐ High | 🔥🔥🔥 Game-changing |

---

> [!TIP]
> Rekomendasi saya: mulai dari **Energy Orb mechanic** (sudah ada infrastrukturnya, tinggal beri fungsi) dan **Combo Reward Tiers** (extend logic di `_on_enemy_died`). Dua ini low-effort, high-impact, dan langsung bikin gameplay loop lebih satisfying.
