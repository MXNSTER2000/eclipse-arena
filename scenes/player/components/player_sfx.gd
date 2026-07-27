extends Node

const ToneGen = preload("res://scenes/audio/tone_generator.gd")

@onready var _player: Player = owner as Player

var _previous_health: int = -1
var _previous_dagger_marks: int = -1


func _ready() -> void:
	_create_all_players()
	if not is_instance_valid(_player):
		_player = owner as Player
	if is_instance_valid(_player):
		if not _player.is_node_ready():
			await _player.ready
		_previous_health = _player.current_health
		_previous_dagger_marks = _player.skills.dagger_marks if is_instance_valid(_player.skills) else 0
		_connect_signals()


# ─── PLAYER CREATION ──────────────────────────────────────────────────────────

func _create_all_players() -> void:
	_create_player("AttackHit1",    	ToneGen.sine_wave(0.08, 440.0))
	_create_player("AttackHit2",    	ToneGen.sine_wave(0.08, 520.0))
	_create_player("AttackFinisher",	ToneGen.chord(0.15, [660.0, 880.0]))
	_create_player("Dash",          	ToneGen.sweep(0.18, 300.0, 800.0))
	_create_player("Parry",         	ToneGen.sine_wave(0.05, 1200.0))
	_create_player("PerfectParry",  	ToneGen.chord(0.10, [1600.0, 2000.0]))
	_create_player("BladeSpin",     	ToneGen.saw_wave(0.25, 150.0))
	_create_player("Breach",        	ToneGen.sweep(0.12, 500.0, 1000.0))
	_create_player("Overclock",     	ToneGen.sweep(0.50, 200.0, 1200.0))
	_create_player("CyberWave",     	ToneGen.sine_wave(0.20, 800.0))
	_create_player("PlayerHit",     	ToneGen.sine_wave(0.10, 200.0))
	_create_player("PlayerDie",     	ToneGen.sweep(0.60, 400.0, 80.0))
	_create_player("Execution",     	ToneGen.sweep(0.25, 1000.0, 400.0))
	_create_player("Shuriken",      	ToneGen.sweep(0.14, 700.0, 1400.0))


func _create_player(sfx_name: String, stream: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.name = sfx_name
	p.bus = "SFX"
	p.stream = stream
	add_child(p)


# ─── SIGNAL CONNECTIONS ───────────────────────────────────────────────────────

func _connect_signals() -> void:
	if not is_instance_valid(_player):
		return

	if is_instance_valid(_player.combat):
		_player.combat.hit_impact_occurred.connect(_on_hit_impact)

	if is_instance_valid(_player.skills):
		_player.skills.overclock_active_updated.connect(_on_overclock_active)
		_player.skills.dagger_marks_changed.connect(_on_dagger_marks_changed)

	_player.health_changed.connect(_on_health_changed)
	_player.player_died.connect(_on_player_died)


# ─── SIGNAL HANDLERS ──────────────────────────────────────────────────────────

func _on_hit_impact(intensity: float) -> void:
	if intensity >= 4.0 and intensity < 4.4:
		_play("AttackHit1")
	elif intensity >= 4.4 and intensity < 5.0:
		_play("AttackHit2")
	else:
		var int_val := int(intensity)
		match int_val:
			5:
				_play("Dash")
			7:
				_play("AttackFinisher")
			8:
				_play("BladeSpin")
			9:
				_play("Parry")
			10:
				_play("PerfectParry")
			11:
				_play("Overclock")
			12:
				_play("Execution")
			13:
				_play("CyberWave")
			14:
				_play("Shuriken")


func _on_overclock_active(time_left: float, _duration: float) -> void:
	if time_left > 0.0:
		_play("Overclock")


func _on_dagger_marks_changed(current: int, _max: int) -> void:
	if current < _previous_dagger_marks:
		_play("Breach")
	_previous_dagger_marks = current


func _on_health_changed(current: int, _max: int) -> void:
	if current < _previous_health:
		_play("PlayerHit")
	_previous_health = current


func _on_player_died() -> void:
	_play("PlayerDie")


# ─── PLAY ─────────────────────────────────────────────────────────────────────

func _play(sfx_name: String) -> void:
	var p := get_node_or_null(sfx_name) as AudioStreamPlayer
	if is_instance_valid(p):
		p.play()
