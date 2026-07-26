extends Node

const MusicSynthGen = preload("res://scenes/audio/music_synth.gd")


func test_music_synth_stem_generation() -> void:
	var stems: Dictionary = MusicSynthGen.generate_theme_stems("underworks")
	assert(stems.size() == 5, "Should generate 5 stems")
	for stem_name in MusicSynthGen.STEM_NAMES:
		assert(stems.has(stem_name), "Missing stem: " + stem_name)
		var stream: AudioStreamWAV = stems[stem_name] as AudioStreamWAV
		assert(is_instance_valid(stream), "Stream should be valid for " + stem_name)
		assert(stream.mix_rate == 22050, "Mix rate should be 22050")
		assert(stream.data.size() > 0, "Data size should be positive for " + stem_name)


func test_music_synth_stingers_generation() -> void:
	var stingers: Dictionary = MusicSynthGen.generate_stingers("underworks")
	assert(stingers.size() == 6, "Should generate 6 stingers")
	assert(stingers.has("overclock_trigger"), "Missing overclock_trigger stinger")
	assert(stingers.has("untouchable"), "Missing untouchable stinger")
	for key in stingers.keys():
		var stream: AudioStreamWAV = stingers[key] as AudioStreamWAV
		assert(is_instance_valid(stream), "Stinger stream should be valid for " + key)


func test_audio_manager_synth_integration() -> void:
	AudioManager.set_theme("underworks")
	assert(AudioManager.current_theme == "underworks", "Current theme should be underworks")
	assert(AudioManager.stem_players.size() == 5, "Stem players should have size 5")
	for p in AudioManager.stem_players:
		assert(is_instance_valid(p.stream), "Stem player stream should be populated by synth")
