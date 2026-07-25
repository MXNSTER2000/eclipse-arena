# Eclipse Arena - Project Summary & Balance Notes

**Tanggal update:** 25 Juli 2026
**Engine:** Godot Engine 4.7
**Genre:** Fast-paced top-down cyberpunk action RPG / hack-and-slash

## Ringkasan

Eclipse Arena adalah action RPG top-down dengan kontrol hybrid WASD, click-to-move, mouse aiming, dan combat cepat di arena lift. Sistem combat aktif sekarang memakai loop:

`Basic Cleave Combo -> Blade Spin -> Dagger Marks -> Enhanced Dash Slash -> Cyber Overclock`

Dokumen lama yang menyebut Cyber Charge, Powered Dash damage, Chain Reset, dan Soul Nova sudah tidak mewakili kode aktif.

## Player Combat

### Stat Dasar

- HP dasar: `100`
- Movement speed dasar: `250`
- Basic attack base damage: `35`
- Crit chance dasar: `25%`
- Crit multiplier: `2x`
- I-frame saat terkena damage: `0.4s`

### Basic Cleave

- Input: `Left Click`
- Auto-lock target radius: `300px`
- Magnet step saat auto-lock: `24px`
- Attack cooldown dasar: `0.22s`
- Combo reset window: `1.0s`
- Hit 1: `1.0x` damage, durasi `0.12s`
- Hit 2: `1.25x` damage, durasi `0.14s`
- Hit 3: `1.85x` damage, radial AoE radius `115px`, selalu crit

### Utility Dash

- Input: `Q` atau `Space`
- Max charge: `3`
- Recharge: `2.0s` per charge
- Speed: `500`
- Duration: `0.12s`
- I-frame awal: `0.15s`
- Damage: `0`
- Efek: scatter/stun ringan ke musuh yang terkena area dash.

### Blade Spin

- Input: `2`
- Cooldown: `5.0s`
- Radius: `190px`
- Base damage: `45`
- Memberi Dagger Marks berdasarkan enemy hit:
  - Minimal 1 mark jika whiff.
  - Jika kena musuh, tambah `min(3, enemies_hit_count)`.
  - Max Dagger Marks: `3`.

### Enhanced Dash Slash

Aktif saat player memakai Basic Cleave dengan Dagger Marks tersedia.

- Konsumsi: `1` Dagger Mark
- Target search fallback: enemy terdekat dalam `360px`
- Base damage: `60`
- Damage type: crit
- Heal: `3 HP`, atau `5 HP` saat Cyber Overclock aktif
- Cooldown refund: Blade Spin cooldown dikurangi `1.0s`

### Cyber Overclock

- Input: `E` atau `3`
- Cooldown: `15.0s`
- Duration: `6.0s`
- I-frame cast: `0.5s`
- Langsung mengisi Dagger Marks ke `3`
- Movement speed: `+30%`
- Attack speed: cooldown/durasi attack menjadi `60%` dari nilai normal
- Basic attack menembakkan Cyber Wave:
  - Base damage: `45`
  - Speed: `750`
  - Range: `400px`
  - Lifesteal: `15%` dari damage

### Flow State

- Aktif saat kill combo mencapai `5`.
- Combo timer: `3.0s`.
- Efek: `+15%` movement speed selama combo aktif.
- Flow State tidak lagi mengubah `max_speed` secara permanen, sehingga tidak dobel dengan multiplier movement.

## Enemy Balance

### Melee Enemy

- HP: `2`
- Speed: `130`
- Attack damage: `5`
- Attack range: `48`
- Telegraph: `0.2s`
- Attack active: `0.12s`
- Cooldown: `0.8s`

### Swarm Enemy

- HP: `1`
- Speed: `185-215`
- Attack damage: `2`
- Attack cooldown: `0.6s`
- Movement: chase + sine weave.

### Ranged Enemy

- HP: `2`
- Speed: `120`
- Attack damage/contact fallback: `4`
- Preferred range: `250`
- Min range: `150`
- Fire rate: `1.5s`
- Projectile damage: `4`
- Projectile speed: `350`
- Projectile lifetime: `4s`

### Charger Enemy

- HP: `5`
- Walk speed: `90`
- Contact damage: `5`
- Charge damage: `8`
- Charge speed: `400`
- Charge distance: `300`
- Telegraph: `0.6s`
- Charge cooldown: `3.0s`
- Stun window after charge: `1.2s`
- Trigger range: `250`

### Mini Boss

- HP: `25`
- Speed: `60`
- Contact damage: `10`
- Slam damage: `12`
- Slam radius: `120`
- Slam range: `100`
- Barrage: `8` projectiles, `4` damage each
- Summon: `3` melee enemies
- Berserk threshold: `40%` HP
- Berserk effect: speed `85`, ability cooldown `2.0s`

## Endless Mode Scaling

- Spawn timer:
  - `0-9` kills: `1.8s`
  - `10+` kills: `1.4s`
  - `25+` kills: `1.0s`
  - `45+` kills: `0.8s`
- Enemy tier:
  - `0-9`: melee only
  - `10+`: melee `70%`, ranged `30%`
  - `20+`: melee `50%`, ranged `30%`, charger `20%`
  - `30+`: melee `35%`, ranged `25%`, charger `20%`, swarm `20%`
- Swarm group size: `3-5`
- Mini-boss milestone: every `50` kills
- Orb drop chance: `40%`
  - Health orb chance: `60%`, heals `5 HP`
  - Energy orb chance: `40%`, currently visual/status only

## Campaign Scaling & Upgrades

### Room Floor Scaling

Campaign room enemies scale after `_ready()` so subclass stat overrides do not wipe scaling.

- Health bonus: `+15` per floor after floor 1
- Attack damage bonus: `+2` per floor after floor 1
- Charger `charge_damage` and boss `slam_damage` also receive the floor damage bonus when present.
- Spawned room enemies receive `target_player`.

### Upgrade Terminal

Upgrades persist through `CampaignManager`:

- Damage package:
  - `+25%` player damage multiplier
  - `+10%` crit chance
- Speed package:
  - `+20%` player `max_speed`
- Nano package:
  - `+25` max HP
  - Full heal on apply

## Combat Text Policy

Damage numbers are emitted by enemy `take_damage()` implementations only. Player skills and Cyber Wave no longer spawn separate damage numbers after calling `take_damage()`, preventing duplicate floating damage text. Heal, status, stun, combo, and mode activation text remain separate.

## File Map

- `scenes/player/player.gd`: player HP, movement, combo, dash, Blade Spin, Dagger Marks, Overclock, Flow State.
- `scenes/items/cyber_wave.gd`: Overclock projectile wave.
- `scenes/items/cyber_orb.gd`: pickup orb behavior.
- `scenes/enemy/enemy.gd`: base melee enemy and shared damage text.
- `scenes/enemy/swarm_enemy.gd`: swarm-specific movement and reduced text noise.
- `scenes/enemy/ranged_enemy.gd`: ranged AI and projectile firing.
- `scenes/enemy/charger_enemy.gd`: charge telegraph, charge hit, stun window.
- `scenes/enemy/mini_boss.gd`: boss ability loop and boss HP signal.
- `scenes/level/endless_mode.gd`: endless spawner, kill combo, Flow State, orb drops, boss milestone.
- `scenes/level/room_base.gd`: campaign room spawning and floor scaling.
- `scenes/level/campaign_manager.gd`: campaign progression and upgrade application.
