# 0003 — Adaptive Music System (Vertical Layering)

The game uses a **vertical layering** adaptive music system inspired by DOOM 2016/Eternal: 5 simultaneous stems (ambient, percussion, bass, melody, overdrive) whose volumes are driven by a smoothed combat-intensity value. Player actions conduct the music.

**Status:** Accepted

## Context

The project has no music system. Existing audio architecture is limited to `SettingsManager` which creates `Master → [SFX, BGM]` buses programmatically. The combat system exposes rich signals (`combo_tier_changed`, `overclock_gauge_changed`, `overclock_active_updated`, `hit_impact_occurred`, `player_died`, `wave_state`) but no centralized intensity tracker exists.

Genre direction: cyberpunk / hyperpop / trap at 140-160 BPM.

## Decision

### Architecture

- New `AudioManager` autoload (`res://scenes/audio/audio_manager.gd`)
- Bus layout updated: `Master → [SFX, BGM, Music]`
- 5 `AudioStreamPlayer` nodes as stem layers under AudioManager
- `IntensityEngine` sub-system with smoothing + hysteresis
- `StingerPool` (3 recycled players) for one-shot events

### Vertical Layering

All stems are authored at the same BPM and exact same length (8 bars). They start together via `play()` and stay sample-aligned forever. Only volume changes per layer.

| Stem | Genre role | Content |
|------|-----------|---------|
| `stem_ambient` | Cyberpunk dark pad | Drone, minor chords, atmosphere |
| `stem_percussion` | Trap 808 | Kicks, hi-hat rolls, rhythm engine |
| `stem_bass` | Reese / sub-bass | Low-end weight |
| `stem_melody` | Hyperpop lead | Distorted/pitch-shifted melody |
| `stem_overdrive` | Chaos layer | Noise, vocal chops, climax |

### Intensity Engine

Raw intensity combines: enemy count (0-6+), combo tier (0-5), overclock gauge (0.0-1.0). Smoothed with `lerpf(raw, 0.05)`. Mapped to 5 discrete levels via hysteresis table.

| Level | Label | Threshold up | Threshold down | Active layers |
|-------|-------|-------------|---------------|---------------|
| 0 | Explore | — | — | ambient |
| 1 | Alert | > 0.15 | < 0.08 | + percussion |
| 2 | Combat | > 0.40 | < 0.25 | + bass |
| 3 | Fierce | > 0.65 | < 0.50 | + melody |
| 4 | Climax | > 0.85 | < 0.70 | + overdrive |

### Stingers & Events

One-shot stingers triggered by specific gameplay events: overclock activate, combo tier 5, perfect parry, breach execute, boss warning, boss defeat, player death.

### Theme System

Per-floor-cluster theme (underworks, data_heart, lab, summit) — each with 5 stems + stinger set. Crossfade between themes on floor transition (2s).

### File Naming

```
[theme]_[layer].ogg
[theme]_stinger_[event].ogg
```

OGG Vorbis, 44100 Hz, stereo, 8-bar loops, seamless looping.

## Consequences

- Pros: DOOM-style reactivity, clear composer workflow, low CPU cost (5 simultaneous streams), engine-agnostic stems
- Cons: requires authored stems (cannot use existing pre-mixed tracks), 4-5 stems per theme × 4 themes = 20 stem files minimum

## Implementation Phases

1. Foundation: AudioManager autoload, bus setup, stem players
2. Intensity Engine: signal hooks, smoothing, hysteresis, layer crossfade
3. Stingers: event hooks, stinger pool, ducking
4. Multi-theme: theme switching, campaign floor binding
