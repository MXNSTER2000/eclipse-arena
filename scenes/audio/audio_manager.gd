extends Node

const MusicSynthGen = preload("res://scenes/audio/music_synth.gd")

enum MusicLevel { EXPLORE = 0, ALERT = 1, COMBAT = 2, FIERCE = 3, CLIMAX = 4 }



const STEM_COUNT := 5
const STINGER_COUNT := 3
const BUS_MUSIC := "Music"
const FADE_DURATION := 0.6

const LEVEL_THRESHOLDS := {
	MusicLevel.ALERT:  [0.15, 0.08],
	MusicLevel.COMBAT: [0.40, 0.25],
	MusicLevel.FIERCE: [0.65, 0.50],
	MusicLevel.CLIMAX: [0.85, 0.70],
}

const LEVEL_VOLUMES := {
	MusicLevel.EXPLORE: [-4.0, -80.0, -80.0, -80.0, -80.0],
	MusicLevel.ALERT:   [-2.0, -4.0,  -80.0, -80.0, -80.0],
	MusicLevel.COMBAT:  [ 0.0,  0.0,   -4.0,  -80.0, -80.0],
	MusicLevel.FIERCE:  [ 0.0,  0.0,    0.0,   -4.0,  -80.0],
	MusicLevel.CLIMAX:  [ 0.0,  1.0,    1.0,    0.0,   -2.0],
}

const THEME_META := {
	"underworks":  { "name": "Underworks",  "bpm": 140 },
	"data_heart":  { "name": "Data Heart",  "bpm": 150 },
	"lab":         { "name": "The Lab",     "bpm": 155 },
	"summit":      { "name": "The Summit",  "bpm": 160 },
	"endless":     { "name": "Endless",     "bpm": 140 },
}

const FLOOR_THEMES := {
	1:  "underworks",
	2:  "underworks",
	3:  "underworks",
	4:  "underworks",
	5:  "data_heart",
	6:  "data_heart",
	7:  "data_heart",
	8:  "lab",
	9:  "lab",
	10: "summit",
}

const STEM_NAMES := ["ambient", "percussion", "bass", "melody", "overdrive"]

var stem_players: Array[AudioStreamPlayer] = []
var stinger_pool: Array[AudioStreamPlayer] = []

var intensity: float = 0.0
var current_level: int = MusicLevel.EXPLORE

var current_theme: String = ""
var _theme_loaded: bool = false

var _player: Player
var _skills: PlayerSkills
var _combat: PlayerCombat
var _overclock_active: bool = false
var _overclock_gauge: float = 0.0
var _combo_tier: int = 0

var _level_change_tweens: Array[Tween] = []


func _ready() -> void:
	_ensure_bus()
	_create_stem_players()
	_create_stinger_pool()
	get_tree().node_added.connect(_on_node_added)


# ─── BUS SETUP ────────────────────────────────────────────────────────────────

func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, BUS_MUSIC)
		AudioServer.set_bus_send(idx, "Master")


func _create_stem_players() -> void:
	for i in range(STEM_COUNT):
		var p := AudioStreamPlayer.new()
		p.name = "Stem" + STEM_NAMES[i].capitalize()
		p.bus = BUS_MUSIC
		p.volume_db = -80.0
		add_child(p)
		stem_players.append(p)


func _create_stinger_pool() -> void:
	for i in range(STINGER_COUNT):
		var p := AudioStreamPlayer.new()
		p.name = "Stinger" + str(i + 1)
		p.bus = BUS_MUSIC
		add_child(p)
		stinger_pool.append(p)


# ─── PLAYER DETECTION ─────────────────────────────────────────────────────────

func _on_node_added(node: Node) -> void:
	if node is Player:
		_disconnect_player()
		_player = node
		_skills = node.get_node_or_null("PlayerSkills") as PlayerSkills
		_combat = node.get_node_or_null("PlayerCombat") as PlayerCombat
		_connect_player()


func _connect_player() -> void:
	if not is_instance_valid(_player):
		return
	if is_instance_valid(_skills):
		_skills.overclock_gauge_changed.connect(_on_overclock_gauge)
		_skills.overclock_active_updated.connect(_on_overclock_active)
	if is_instance_valid(_combat):
		_combat.combo_tier_changed.connect(_on_combo_tier)
	_player.player_died.connect(_on_player_died)


func _disconnect_player() -> void:
	if not is_instance_valid(_player):
		return
	if is_instance_valid(_skills):
		if _skills.overclock_gauge_changed.is_connected(_on_overclock_gauge):
			_skills.overclock_gauge_changed.disconnect(_on_overclock_gauge)
		if _skills.overclock_active_updated.is_connected(_on_overclock_active):
			_skills.overclock_active_updated.disconnect(_on_overclock_active)
	if is_instance_valid(_combat):
		if _combat.combo_tier_changed.is_connected(_on_combo_tier):
			_combat.combo_tier_changed.disconnect(_on_combo_tier)
	if _player.player_died.is_connected(_on_player_died):
		_player.player_died.disconnect(_on_player_died)


var _stinger_cache: Dictionary = {}


# ─── THEME ────────────────────────────────────────────────────────────────────

func set_theme(theme_key: String) -> void:
	if theme_key == current_theme and _theme_loaded:
		return
	if not THEME_META.has(theme_key):
		return

	current_theme = theme_key
	_theme_loaded = false

	var loaded_any := false
	for i in range(STEM_COUNT):
		var path_wav := "res://audio/music/%s/%s.wav" % [theme_key, STEM_NAMES[i]]
		var path_ogg := "res://audio/music/%s/%s.ogg" % [theme_key, STEM_NAMES[i]]
		if ResourceLoader.exists(path_wav):
			stem_players[i].stream = ResourceLoader.load(path_wav)
			loaded_any = true
		elif ResourceLoader.exists(path_ogg):
			stem_players[i].stream = ResourceLoader.load(path_ogg)
			loaded_any = true
		else:
			stem_players[i].stream = null

	if not loaded_any:
		var generated_stems: Dictionary = MusicSynthGen.generate_theme_stems(theme_key)
		for i in range(STEM_COUNT):
			var stem_name: String = STEM_NAMES[i]
			if generated_stems.has(stem_name):
				stem_players[i].stream = generated_stems[stem_name]

	for i in range(STEM_COUNT):
		stem_players[i].volume_db = -80.0

	_stinger_cache = MusicSynthGen.generate_stingers(theme_key)


	_theme_loaded = true
	_update_layer_volumes()
	_play_all_stems()


func _play_all_stems() -> void:
	for p in stem_players:
		if p.stream:
			p.play()


func start_music(theme_key: String = "underworks") -> void:
	set_theme(theme_key)


static func theme_for_floor(floor_num: int) -> String:
	return FLOOR_THEMES.get(floor_num, "underworks")


func stop_music(fade_seconds: float = 1.0) -> void:
	for p in stem_players:
		_create_fade(p, "volume_db", -80.0, fade_seconds)
	for p in stinger_pool:
		p.stop()


func is_playing() -> bool:
	return _theme_loaded and stem_players[0].playing


# ─── INTENSITY ────────────────────────────────────────────────────────────────

const _COMBO_BOOSTS := [0.0, 0.15, 0.30, 0.50, 0.70, 1.0]

func _get_combo_boost() -> float:
	return _COMBO_BOOSTS[_combo_tier]

func _process(_delta: float) -> void:
	_update_intensity()


func _update_intensity() -> void:
	var enemy_count := 0
	if is_instance_valid(get_tree()):
		enemy_count = get_tree().get_nodes_in_group("enemies").size()

	var enemy_intensity: float = clampf(enemy_count / 6.0, 0.0, 1.0)
	var combo_boost: float = _get_combo_boost()
	var gauge_anticipation: float = _overclock_gauge * 0.5
	var raw: float = maxf(maxf(enemy_intensity, combo_boost), gauge_anticipation)

	if _overclock_active:
		raw = 1.0

	intensity = lerpf(intensity, raw, 0.05)
	_update_level()


func _update_level() -> void:
	var new_level := current_level

	for level in range(MusicLevel.CLIMAX, MusicLevel.ALERT, -1):
		if current_level < level and intensity > LEVEL_THRESHOLDS[level][0]:
			new_level = level
			break
		elif current_level >= level and intensity < LEVEL_THRESHOLDS[level][1]:
			new_level = level - 1
			break

	if new_level != current_level:
		current_level = new_level
		_update_layer_volumes()


func _update_layer_volumes() -> void:
	_kill_level_tweens()
	var level_vols: Array = LEVEL_VOLUMES[current_level]
	for i in range(STEM_COUNT):
		var t := _create_fade(stem_players[i], "volume_db", level_vols[i], FADE_DURATION)
		_level_change_tweens.append(t)


func _create_fade(node: Object, property: String, target: Variant, duration: float) -> Tween:
	var t := create_tween()
	t.tween_property(node, property, target, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return t


func _kill_level_tweens() -> void:
	for t in _level_change_tweens:
		if is_instance_valid(t) and t.is_running():
			t.kill()
	_level_change_tweens.clear()


# ─── SIGNAL HANDLERS ──────────────────────────────────────────────────────────

func _on_overclock_gauge(gauge: float) -> void:
	_overclock_gauge = gauge


func _on_overclock_active(time_left: float, _duration: float) -> void:
	_overclock_active = time_left > 0.0
	if _overclock_active:
		play_stinger("overclock_trigger")


func _on_combo_tier(tier: int) -> void:
	_combo_tier = tier
	if tier == 5:
		play_stinger("untouchable")


func _on_player_died() -> void:
	stop_music(2.0)


# ─── STINGERS ─────────────────────────────────────────────────────────────────

func play_stinger(stinger_name: String) -> void:
	var stream: AudioStream = null
	var path_wav := "res://audio/music/%s/stinger_%s.wav" % [current_theme, stinger_name]
	var path_ogg := "res://audio/music/%s/stinger_%s.ogg" % [current_theme, stinger_name]

	if ResourceLoader.exists(path_wav):
		stream = ResourceLoader.load(path_wav)
	elif ResourceLoader.exists(path_ogg):
		stream = ResourceLoader.load(path_ogg)
	elif _stinger_cache.has(stinger_name):
		stream = _stinger_cache[stinger_name]

	if not is_instance_valid(stream):
		return

	for p in stinger_pool:
		if not p.playing:
			p.stream = stream
			p.play()
			return

	stinger_pool[0].stream = stream
	stinger_pool[0].play()
