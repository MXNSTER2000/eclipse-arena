# Music Assets for Eclipse Arena

## Stems per theme

Each theme folder must contain exactly 5 stem `.ogg` files:

| File | Layer | Genre reference |
|------|-------|----------------|
| `ambient.ogg` | Dark synth pad / drone | Cyberpunk dark ambient |
| `percussion.ogg` | 808 kicks, hi-hats, percussion | Trap rhythm |
| `bass.ogg` | Reese bass / sub-bass | Cyberpunk / Trap |
| `melody.ogg` | Lead synth / riff | Hyperpop distorted lead |
| `overdrive.ogg` | Chaos layer (noise, chops, extra) | Hyperpop climax |

Additionally, optional stinger `.ogg` files:

| File | When it plays | Max length |
|------|--------------|------------|
| `stinger_overclock_trigger.ogg` | Overclock activated | 2s |
| `stinger_untouchable.ogg` | Combo tier 5 reached | 2s |
| `stinger_boss_warning.ogg` | Boss announcement | 2s |
| `stinger_parry_chime.ogg` | Perfect parry | 0.5s |
| `stinger_breach_execute.ogg` | Breach executed | 1s |
| `stinger_player_die.ogg` | Player death | 2s |

## Specs

- Format: OGG Vorbis, 44100 Hz, stereo
- All 5 stems must be the same length: exactly 8 bars
- All stems start on downbeat of bar 1 (sample-aligned)
- BPM varies per theme (see table below)
- Loops must be seamless (no fade in/out at loop point)
- No DC offset; peaks at -1 dB (leave headroom for mixing)
- Stingers: max 2 seconds, peak at -3 dB (layered over stems)

## Themes & BPM

| Theme | Folder | BPM | Floor |
|-------|--------|-----|-------|
| Underworks | `underworks/` | 140 | 1-4 |
| Data Heart | `data_heart/` | 150 | 5-7 |
| The Lab | `lab/` | 155 | 8-9 |
| The Summit | `summit/` | 160 | 10 |
| Endless | `endless/` | 140 | Endless mode |
