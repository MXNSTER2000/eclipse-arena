static func sine_wave(duration: float, freq: float, sample_rate: int = 22050) -> AudioStreamWAV:
	var num_samples := int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / sample_rate
		var sample := sin(t * freq * TAU)
		var val := int(clampf(sample, -1.0, 1.0) * 16384.0)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	return wav


static func noise_burst(duration: float, sample_rate: int = 22050) -> AudioStreamWAV:
	var num_samples := int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / sample_rate
		var envelope := exp(-t * 30.0)
		var sample := (randf() * 2.0 - 1.0) * envelope
		var val := int(clampf(sample, -1.0, 1.0) * 12000.0)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	return wav


static func sweep(duration: float, freq_start: float, freq_end: float, sample_rate: int = 22050) -> AudioStreamWAV:
	var num_samples := int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / sample_rate
		var progress := t / duration
		var freq := lerpf(freq_start, freq_end, progress)
		var envelope := 1.0 - ease(progress, 2.0)
		var sample := sin(t * freq * TAU) * envelope
		var val := int(clampf(sample, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	return wav


static func chord(duration: float, freqs: Array[float], sample_rate: int = 22050) -> AudioStreamWAV:
	var num_samples := int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / sample_rate
		var sample := 0.0
		for f in freqs:
			sample += sin(t * f * TAU) * (0.6 / float(freqs.size()))
		var envelope := 1.0 - ease(t / duration, 1.5)
		sample *= envelope
		var val := int(clampf(sample, -1.0, 1.0) * 14000.0)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	return wav


static func saw_wave(duration: float, freq: float, sample_rate: int = 22050) -> AudioStreamWAV:
	var num_samples := int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / sample_rate
		var phase := fmod(t * freq, 1.0)
		var sample := (phase * 2.0 - 1.0) * 0.5
		var envelope := 1.0 - ease(t / duration, 0.5)
		sample *= envelope
		var val := int(clampf(sample, -1.0, 1.0) * 12000.0)
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	return wav
