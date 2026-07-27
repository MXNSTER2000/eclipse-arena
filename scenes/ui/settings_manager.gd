extends Node

signal settings_changed

const SAVE_PATH := "user://settings.cfg"

# Audio
var master_volume: float = 1.0
var sfx_volume: float = 1.0
var bgm_volume: float = 1.0

# Video
var fullscreen: bool = false
var screen_shake_scale: float = 1.0

# UI
var show_mobile_controls: bool = false
var basic_attack_auto_lock: bool = true

# Input Keybindings Dictionary (action_name -> Keycode int)
var custom_keybindings: Dictionary = {
	"move_left": KEY_A,
	"move_right": KEY_D,
	"move_up": KEY_W,
	"move_down": KEY_S,
	"dash": KEY_1,
	"skill_blade_spin": KEY_2,
	"skill_shuriken": KEY_3,
	"parry": KEY_F,
	"skill_nova": KEY_4
}

func _ready() -> void:
	_ensure_audio_buses()
	load_settings()
	apply_settings()

func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		var idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("BGM") == -1:
		AudioServer.add_bus()
		var idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, "BGM")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		var idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")

func load_settings() -> void:
	var config = ConfigFile.new()
	var err = config.load(SAVE_PATH)
	if err == OK:
		master_volume = config.get_value("audio", "master_volume", 1.0)
		sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
		bgm_volume = config.get_value("audio", "bgm_volume", 1.0)
		fullscreen = config.get_value("video", "fullscreen", false)
		screen_shake_scale = config.get_value("video", "screen_shake_scale", 1.0)
		show_mobile_controls = config.get_value("ui", "show_mobile_controls", false)
		basic_attack_auto_lock = config.get_value("gameplay", "basic_attack_auto_lock", true)

		for action in custom_keybindings.keys():
			var saved_code = config.get_value("input", action, custom_keybindings[action])
			custom_keybindings[action] = saved_code

func save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "bgm_volume", bgm_volume)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "screen_shake_scale", screen_shake_scale)
	config.set_value("ui", "show_mobile_controls", show_mobile_controls)
	config.set_value("gameplay", "basic_attack_auto_lock", basic_attack_auto_lock)

	for action in custom_keybindings.keys():
		config.set_value("input", action, custom_keybindings[action])

	config.save(SAVE_PATH)
	apply_settings()

func reset_to_defaults() -> void:
	master_volume = 1.0
	sfx_volume = 1.0
	bgm_volume = 1.0
	fullscreen = false
	screen_shake_scale = 1.0
	show_mobile_controls = false
	basic_attack_auto_lock = true
	custom_keybindings = {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_up": KEY_W,
		"move_down": KEY_S,
		"dash": KEY_1,
		"skill_blade_spin": KEY_2,
		"skill_shuriken": KEY_3,
		"parry": KEY_F,
		"skill_nova": KEY_4
	}
	save_settings()

func apply_settings() -> void:
	# Apply Audio Volumes
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("SFX", sfx_volume)
	_set_bus_volume("BGM", bgm_volume)
	_set_bus_volume("Music", bgm_volume)
	
	# Apply Display Mode
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	# Apply Keybindings
	_apply_keybindings()
		
	settings_changed.emit()

func _apply_keybindings() -> void:
	for action in custom_keybindings.keys():
		if InputMap.has_action(action):
			var keycode = custom_keybindings[action]
			# Remove previous keyboard events
			var events = InputMap.action_get_events(action)
			for ev in events:
				if ev is InputEventKey:
					InputMap.action_erase_event(action, ev)
			# Add new key event
			var new_event = InputEventKey.new()
			new_event.keycode = keycode
			new_event.physical_keycode = keycode
			InputMap.action_add_event(action, new_event)

func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx != -1:
		var db = linear_to_db(clampf(value, 0.0001, 1.0))
		AudioServer.set_bus_volume_db(bus_idx, db)
		AudioServer.set_bus_mute(bus_idx, value <= 0.001)
