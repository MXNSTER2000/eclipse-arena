class_name MusicSynth
extends Node

const SAMPLE_RATE := 22050
const STEM_NAMES := ["ambient", "percussion", "bass", "melody", "overdrive"]

const THEME_CONFIG := {
	"underworks": {
		"bpm": 140.0,
		"root_freq": 73.42, # D2
		"scale": [0, 3, 5, 7, 10, 12, 15, 17], # D Minor Pentatonic / Dorian
	},
	"data_heart": {
		"bpm": 150.0,
		"root_freq": 87.31, # F2
		"scale": [0, 3, 5, 7, 10, 12, 14, 15],
	},
	"lab": {
		"bpm": 155.0,
		"root_freq": 92.50, # F#2
		"scale": [0, 2, 3, 7, 8, 10, 12, 14],
	},
	"summit": {
		"bpm": 160.0,
		"root_freq": 110.00, # A2
		"scale": [0, 3, 5, 7, 10, 12, 15, 17],
	},
	"endless": {
		"bpm": 140.0,
		"root_freq": 82.41, # E2
		"scale": [0, 3, 5, 7, 10, 12, 14, 15],
	}
}


# ─── STEM GENERATION ─────────────────────────────────────────────────────────

static func generate_theme_stems(theme_key: String) -> Dictionary:
	var config: Dictionary = THEME_CONFIG.get(theme_key, THEME_CONFIG["underworks"])
	var bpm: float = config["bpm"]
	var root_freq: float = config["root_freq"]
	var scale: Array = config["scale"]

	var duration: float = (60.0 / bpm) * 32.0 # 8 bars = 32 beats
	var num_samples := int(duration * SAMPLE_RATE)
	var seconds_per_beat := 60.0 / bpm

	var result := {}
	result["ambient"] = _gen_ambient_stem(num_samples, seconds_per_beat, root_freq, scale)
	result["percussion"] = _gen_percussion_stem(num_samples, seconds_per_beat)
	result["bass"] = _gen_bass_stem(num_samples, seconds_per_beat, root_freq, scale)
	result["melody"] = _gen_melody_stem(num_samples, seconds_per_beat, root_freq, scale)
	result["overdrive"] = _gen_overdrive_stem(num_samples, seconds_per_beat, root_freq, scale)
	return result


static func _create_wav(data: PackedByteArray, num_samples: int, loop: bool = true) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = num_samples
	return wav


static func _midi_to_freq(root_freq: float, semitones: int) -> float:
	return root_freq * pow(2.0, float(semitones) / 12.0)


# 1. AMBIENT: Dark Reese Synth Drone (Detuned Saw Oscillators with LFO Filter Sweep)
static func _gen_ambient_stem(num_samples: int, _spb: float, root_freq: float, scale: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var f_base := root_freq * 2.0 # Root pitch (e.g. D3 ~146.8 Hz)
	var f_fifth := _midi_to_freq(f_base, scale[2]) # 5th interval

	# Detune offsets for classic Reese chorusing
	var detune_1 := 0.994
	var detune_2 := 1.006
	var detune_3 := 1.012

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE

		# Slow LFO filter/brightness modulation (0.2 Hz)
		var cutoff_lfo := sin(t * 0.2 * TAU) * 0.5 + 0.5 # 0.0 to 1.0
		var filter_gain := 0.4 + 0.6 * cutoff_lfo

		# Osc 1: Base Sawtooth detuned 1
		var phase1 := fmod(t * f_base * detune_1, 1.0)
		var saw1 := (phase1 * 2.0 - 1.0)

		# Osc 2: Base Sawtooth detuned 2
		var phase2 := fmod(t * f_base * detune_2, 1.0)
		var saw2 := (phase2 * 2.0 - 1.0)

		# Osc 3: Sub Saw detuned 3
		var phase3 := fmod(t * f_base * 0.5 * detune_3, 1.0)
		var sub_saw := (phase3 * 2.0 - 1.0)

		# Osc 4: Soft 5th interval drone
		var phase4 := fmod(t * f_fifth * 0.997, 1.0)
		var fifth_saw := (phase4 * 2.0 - 1.0)

		# Sub Sine for heavy fundamental weight
		var sub_sine := sin(t * (f_base * 0.5) * TAU)

		# Combine with Reese chorusing & filter modulation
		var reese := (saw1 + saw2) * 0.35 + fifth_saw * 0.2 + sub_saw * 0.25
		reese *= filter_gain # Apply LFO cutoff simulation

		var sample := reese * 0.6 + sub_sine * 0.4
		var val := int(clampf(sample * 0.55, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, true)



# 2. PERCUSSION: 808 Kick, Snare, Hi-Hat patterns
static func _gen_percussion_stem(num_samples: int, spb: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var sixteenth_pos := fmod(t, spb / 4.0)
		var current_sixteenth := int(t / (spb / 4.0)) % 16

		var sample := 0.0

		# Kick on beats 0, 2 (and 8th syncopation on sixteenth 10, 14)
		if current_sixteenth in [0, 6, 8, 14]:
			var k_env := exp(-sixteenth_pos * 25.0)
			var k_freq := lerpf(120.0, 40.0, clampf(sixteenth_pos * 40.0, 0.0, 1.0))
			sample += sin(sixteenth_pos * k_freq * TAU) * k_env * 0.9

		# Snare / Clap on beats 1, 3 (sixteenth 4, 12)
		if current_sixteenth in [4, 12]:
			var s_env := exp(-sixteenth_pos * 35.0)
			var s_noise := (randf() * 2.0 - 1.0) * s_env
			var s_body := sin(sixteenth_pos * 180.0 * TAU) * exp(-sixteenth_pos * 40.0)
			sample += (s_noise * 0.6 + s_body * 0.4) * 0.7

		# Hi-hats every 16th note
		var h_env := exp(-sixteenth_pos * 80.0)
		var h_noise := (randf() * 2.0 - 1.0) * h_env
		sample += h_noise * 0.25

		var val := int(clampf(sample, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, true)


# 3. BASS: Reese / Sub bass syncopated line
static func _gen_bass_stem(num_samples: int, spb: float, root_freq: float, scale: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var eighth := spb / 2.0

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var eighth_index := int(t / eighth) % 16
		var eighth_pos := fmod(t, eighth)

		var note_idx: int = scale[eighth_index % scale.size()]
		var freq := _midi_to_freq(root_freq, note_idx)

		var env := exp(-eighth_pos * 4.0)
		var phase := fmod(t * freq, 1.0)
		var saw := (phase * 2.0 - 1.0)
		var sub := sin(t * (freq * 0.5) * TAU)

		var sample := (saw * 0.5 + sub * 0.5) * env * 0.65
		var val := int(clampf(sample, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, true)


# 4. MELODY: Arpeggiated pulse lead riff
static func _gen_melody_stem(num_samples: int, spb: float, root_freq: float, scale: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var sixteenth := spb / 4.0

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var step := int(t / sixteenth) % 32
		var pos := fmod(t, sixteenth)

		# Arpeggio sequence pattern
		var scale_pos: int = scale[(step * 3 + int(step / 4.0)) % scale.size()]
		var freq := _midi_to_freq(root_freq * 4.0, scale_pos)

		var env := exp(-pos * 18.0)
		var pulse := 1.0 if fmod(t * freq, 1.0) > 0.35 else -1.0
		var sample := pulse * env * 0.45

		var val := int(clampf(sample, -1.0, 1.0) * 12000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, true)


# 5. OVERDRIVE: Hyperpop distorted chaos lead layer
static func _gen_overdrive_stem(num_samples: int, spb: float, root_freq: float, scale: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var sixteenth := spb / 4.0

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var step := int(t / sixteenth) % 32
		var pos := fmod(t, sixteenth)

		var scale_pos: int = scale[(step * 5 + 2) % scale.size()]
		var freq := _midi_to_freq(root_freq * 4.0, scale_pos)

		var env := exp(-pos * 12.0)
		var phase := fmod(t * freq, 1.0)
		var saw := (phase * 2.0 - 1.0)
		var dist := clampf(saw * 2.5, -1.0, 1.0) # Hard clip distortion
		var noise := (randf() * 2.0 - 1.0) * exp(-pos * 40.0)

		var sample := (dist * 0.7 + noise * 0.3) * env * 0.5
		var val := int(clampf(sample, -1.0, 1.0) * 13000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, true)


# ─── STINGERS GENERATION ──────────────────────────────────────────────────────

static func generate_stingers(_theme_key: String) -> Dictionary:
	var result := {}
	result["overclock_trigger"] = _gen_overclock_stinger()
	result["untouchable"] = _gen_untouchable_stinger()
	result["boss_warning"] = _gen_boss_warning_stinger()
	result["parry_chime"] = _gen_parry_stinger()
	result["breach_execute"] = _gen_breach_stinger()
	result["player_die"] = _gen_die_stinger()
	return result


static func _gen_overclock_stinger() -> AudioStreamWAV:
	var duration := 1.5
	var num_samples := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var p := t / duration
		var freq := lerpf(200.0, 1200.0, p)
		var env := 1.0 - ease(p, 0.5)
		var s1 := sin(t * freq * TAU)
		var s2 := sin(t * freq * 1.5 * TAU) * 0.5
		var val := int(clampf((s1 + s2) * env * 0.5, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, false)


static func _gen_untouchable_stinger() -> AudioStreamWAV:
	var duration := 1.2
	var num_samples := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var freqs := [1046.5, 1318.5, 1567.98, 2093.0] # C6, E6, G6, C7 arpeggio

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var idx := int(t * 12.0) % freqs.size()
		var freq: float = freqs[idx]
		var env := exp(-fmod(t, 0.08) * 30.0) * (1.0 - t / duration)
		var s := sin(t * freq * TAU) * env * 0.6
		var val := int(clampf(s, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, false)


static func _gen_boss_warning_stinger() -> AudioStreamWAV:
	var duration := 2.0
	var num_samples := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var pulse := sin(t * 8.0 * TAU) * 0.5 + 0.5
		var f := 65.41 # C2 brass stab
		var saw := (fmod(t * f, 1.0) * 2.0 - 1.0)
		var env := (1.0 - t / duration) * pulse
		var val := int(clampf(saw * env * 0.7, -1.0, 1.0) * 15000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, false)


static func _gen_parry_stinger() -> AudioStreamWAV:
	var duration := 0.4
	var num_samples := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 20.0)
		var s := (sin(t * 1800.0 * TAU) + sin(t * 2400.0 * TAU) * 0.5) * env * 0.5
		var val := int(clampf(s, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, false)


static func _gen_breach_stinger() -> AudioStreamWAV:
	var duration := 0.8
	var num_samples := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var p := t / duration
		var freq := lerpf(600.0, 150.0, p)
		var env := 1.0 - p
		var s := sin(t * freq * TAU) * env * 0.6
		var val := int(clampf(s, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, false)


static func _gen_die_stinger() -> AudioStreamWAV:
	var duration := 2.0
	var num_samples := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / SAMPLE_RATE
		var p := t / duration
		var freq := lerpf(400.0, 50.0, p)
		var env := 1.0 - p
		var noise := (randf() * 2.0 - 1.0) * 0.3
		var s := (sin(t * freq * TAU) * 0.7 + noise) * env * 0.6
		var val := int(clampf(s, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	return _create_wav(data, num_samples, false)
