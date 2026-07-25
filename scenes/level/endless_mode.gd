extends Node2D

@export var enemy_scene: PackedScene = preload("res://scenes/enemy/enemy.tscn")
@export var ranged_enemy_scene: PackedScene = preload("res://scenes/enemy/ranged_enemy.tscn")
@export var charger_enemy_scene: PackedScene = preload("res://scenes/enemy/charger_enemy.tscn")
@export var swarm_enemy_scene: PackedScene = preload("res://scenes/enemy/swarm_enemy.tscn")
@export var mini_boss_scene: PackedScene = preload("res://scenes/enemy/mini_boss.tscn")
@export var camera_zoom: Vector2 = Vector2(1.7, 1.7)
@export var breather_min: float = 5.0
@export var breather_max: float = 7.0

@onready var player: Player = $Player
@onready var camera: Camera2D = get_node_or_null("Player/PlayerCamera") as Camera2D if get_node_or_null("Player/PlayerCamera") else get_node_or_null("Camera2D") as Camera2D
@onready var game_hud: GameHUD = get_node_or_null("UI/GameHUD") as GameHUD
@onready var mobile_layout: Control = $UI/Control/MobileLayout

# Boss Health Bar UI
@onready var boss_health_bar: Control = get_node_or_null("UI/Control/BossHealthBar") as Control
@onready var boss_hp_bar: ProgressBar = get_node_or_null("UI/Control/BossHealthBar/VBoxContainer/ProgressBar") as ProgressBar
@onready var boss_hp_label: Label = get_node_or_null("UI/Control/BossHealthBar/VBoxContainer/HPTextLabel") as Label

# Overlay references
@onready var game_over_overlay: Control = $UI/GameOverOverlay
@onready var pause_menu: Control = get_node_or_null("UI/PauseMenu") as Control
@onready var kill_streak_banner: Label = get_node_or_null("UI/Control/KillStreakBanner") as Label

const CYBER_ORB_SCENE = preload("res://scenes/items/cyber_orb.tscn")

# ─── Wave State Machine ──────────────────────────────────────────────────────
enum WaveState { BREATHING, SPAWNING, ACTIVE, BOSS_WARNING, BOSS_ACTIVE, BOSS_REWARD }
enum ThreatLevel { ALPHA, BETA, GAMMA, DELTA, OMEGA }

var wave_state: WaveState = WaveState.BREATHING
var current_wave: int = 0
var enemies_defeated: int = 0
var enemies_in_wave: int = 0
var enemies_spawned_in_wave: int = 0
var enemies_killed_in_wave: int = 0
var active_boss: Node = null

# Breather timer
var state_timer: float = 0.0
var breather_duration: float = 5.0

# Staggered spawning within a wave
var spawn_group_delay: float = 0.0
var groups_in_wave: int = 0
var current_group: int = 0

# Camera shake
var camera_shake_intensity: float = 0.0

# Wave info label (created dynamically)
var wave_info_label: Label = null

func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")

# ─── THREAT LEVEL ────────────────────────────────────────────────────────────

func get_threat_level() -> ThreatLevel:
	if current_wave <= 5:
		return ThreatLevel.ALPHA
	elif current_wave <= 10:
		return ThreatLevel.BETA
	elif current_wave <= 15:
		return ThreatLevel.GAMMA
	elif current_wave <= 20:
		return ThreatLevel.DELTA
	else:
		return ThreatLevel.OMEGA

func get_threat_level_name(level: ThreatLevel) -> String:
	match level:
		ThreatLevel.ALPHA: return "ALPHA"
		ThreatLevel.BETA: return "BETA"
		ThreatLevel.GAMMA: return "GAMMA"
		ThreatLevel.DELTA: return "DELTA"
		ThreatLevel.OMEGA: return "OMEGA"
		_: return "OMEGA"

func is_boss_wave() -> bool:
	return current_wave > 0 and current_wave % 10 == 0

# ─── INIT ────────────────────────────────────────────────────────────────────

func _ready() -> void:
	if is_instance_valid(camera):
		camera.zoom = camera_zoom

	if is_instance_valid(player):
		player.player_died.connect(_on_player_died)
		if is_instance_valid(player.combat):
			player.combat.hit_impact_occurred.connect(trigger_camera_shake)

	# Create wave info label dynamically (no scene edit needed)
	wave_info_label = Label.new()
	wave_info_label.name = "WaveInfoLabel"
	wave_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wave_info_label.add_theme_font_size_override("font_size", 18)
	wave_info_label.modulate = Color(0.0, 0.95, 1.0, 0.8)
	wave_info_label.position = Vector2(10, 10)
	if is_instance_valid(game_hud):
		game_hud.add_child(wave_info_label)

	# Mobile controls
	if is_instance_valid(mobile_layout) and is_instance_valid(player):
		if mobile_layout.has_signal("analog_vector_changed"):
			mobile_layout.connect("analog_vector_changed", func(vec: Vector2):
				if is_instance_valid(player) and is_instance_valid(player.movement):
					player.movement.analog_input_vector = vec
			)

	if is_instance_valid(boss_health_bar):
		boss_health_bar.visible = false

	var sm = _get_settings_manager()
	if is_instance_valid(sm):
		sm.settings_changed.connect(_on_settings_changed)
		_on_settings_changed()

	if is_instance_valid(player) and is_instance_valid(camera):
		camera.global_position = player.global_position
		camera.make_current()

	_update_ui()

	# Start the first breather, then wave 1
	start_breather()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if is_instance_valid(game_over_overlay) and game_over_overlay.visible:
				return
			if is_instance_valid(pause_menu) and pause_menu.has_method("toggle_pause"):
				pause_menu.toggle_pause()
				get_viewport().set_input_as_handled()

func _on_settings_changed() -> void:
	var sm = _get_settings_manager()
	if is_instance_valid(mobile_layout) and is_instance_valid(sm):
		mobile_layout.visible = sm.show_mobile_controls

# ─── WAVE STATE MACHINE (processed in _process) ─────────────────────────────

func _process(_delta: float) -> void:
	if is_instance_valid(cyber_circuits):
		var pulse = (sin(Time.get_ticks_msec() / 1000.0 * 2.5) + 1.0) / 2.0
		cyber_circuits.modulate.a = 0.45 + pulse * 0.45

	if is_instance_valid(wave_info_label):
		match wave_state:
			WaveState.BREATHING:
				var remaining = ceili(state_timer)
				wave_info_label.text = "WAVE %d - %s" % [maxi(1, current_wave + 1), get_threat_level_name(get_threat_level())]
				wave_info_label.text += "\nNEXT WAVE IN %ds" % remaining
			WaveState.SPAWNING, WaveState.ACTIVE:
				wave_info_label.text = "WAVE %d - %s" % [current_wave, get_threat_level_name(get_threat_level())]
				wave_info_label.text += "\nTHREATS: %d" % [enemies_in_wave - enemies_killed_in_wave]
			WaveState.BOSS_WARNING:
				wave_info_label.text = "WARNING - HIGH-THREAT ENTITY"
			WaveState.BOSS_ACTIVE:
				wave_info_label.text = "BOSS WAVE %d" % current_wave
			WaveState.BOSS_REWARD:
				wave_info_label.text = "THREAT NEUTRALIZED"
func _physics_process(delta: float) -> void:
	match wave_state:
		WaveState.BREATHING:
			state_timer -= delta
			if state_timer <= 0.0:
				start_next_wave()

		WaveState.SPAWNING:
			spawn_group_delay -= delta
			if spawn_group_delay <= 0.0 and current_group < groups_in_wave:
				_spawn_wave_group()
				current_group += 1
				if current_group < groups_in_wave:
					spawn_group_delay = randf_range(1.0, 2.5)
				else:
					# All groups spawned — switch to ACTIVE
					wave_state = WaveState.ACTIVE

		WaveState.ACTIVE:
			# Waiting for all enemies to be killed
			pass

		WaveState.BOSS_WARNING:
			state_timer -= delta
			if state_timer <= 0.0:
				_spawn_boss()

		WaveState.BOSS_ACTIVE:
			# Waiting for boss to die
			pass

		WaveState.BOSS_REWARD:
			state_timer -= delta
			if state_timer <= 0.0:
				start_breather()

# ─── WAVE CONTROL ────────────────────────────────────────────────────────────

func start_breather() -> void:
	wave_state = WaveState.BREATHING
	breather_duration = randf_range(breather_min, breather_max)
	state_timer = breather_duration

	# Check if next wave would be a new threat level
	var next_wave = current_wave + 1
	var is_new_threat = (next_wave == 1 or next_wave == 6 or next_wave == 11 or next_wave == 16 or next_wave == 21)
	if is_new_threat:
		var level_name = get_threat_level_name(get_threat_level())
		_show_banner("THREAT LEVEL: %s" % level_name, Color(0.0, 0.95, 1.0, 1.0))

func start_next_wave() -> void:
	current_wave += 1
	enemies_killed_in_wave = 0
	enemies_spawned_in_wave = 0

	if is_boss_wave():
		# Boss wave — show warning, then spawn boss alone
		wave_state = WaveState.BOSS_WARNING
		state_timer = 2.0
		_show_banner("WARNING — HIGH-THREAT ENTITY", Color(1.0, 0.2, 0.2, 1.0))
	else:
		# Regular wave
		wave_state = WaveState.SPAWNING
		var level = get_threat_level()
		var wave_composition = _get_wave_composition()

		enemies_in_wave = wave_composition.total_count
		groups_in_wave = wave_composition.group_count
		current_group = 0
		spawn_group_delay = 0.5  # Small delay before first group

		_show_banner("WAVE %d — %s" % [current_wave, get_threat_level_name(level)], Color(0.0, 0.95, 1.0, 1.0))

func _show_banner(text: String, color: Color) -> void:
	if not is_instance_valid(kill_streak_banner):
		return
	kill_streak_banner.text = text
	kill_streak_banner.modulate = color
	kill_streak_banner.visible = true
	kill_streak_banner.scale = Vector2(1.25, 1.25)

	var tween = kill_streak_banner.create_tween()
	tween.set_parallel(true)
	tween.tween_property(kill_streak_banner, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(kill_streak_banner, "modulate:a", 0.0, 0.35).set_delay(1.5)
	tween.chain().tween_callback(func():
		if is_instance_valid(kill_streak_banner):
			kill_streak_banner.visible = false
	)

# ─── WAVE COMPOSITION ────────────────────────────────────────────────────────

func _get_wave_composition() -> Dictionary:
	var level = get_threat_level()
	var result = { "total_count": 0, "group_count": 0 }
	match level:
		ThreatLevel.ALPHA:
			result.total_count = randi_range(3, 4)
			result.group_count = randi_range(1, 2)
		ThreatLevel.BETA:
			result.total_count = randi_range(4, 6)
			result.group_count = 2
		ThreatLevel.GAMMA:
			result.total_count = randi_range(6, 9)
			result.group_count = randi_range(2, 3)
		ThreatLevel.DELTA:
			result.total_count = randi_range(9, 13)
			result.group_count = 3
		ThreatLevel.OMEGA:
			result.total_count = randi_range(12, 18)
			result.group_count = 3
	return result

func _spawn_wave_group() -> void:
	var level = get_threat_level()
	var remaining = enemies_in_wave - enemies_spawned_in_wave
	var count_in_group = maxi(1, ceili(float(remaining) / float(maxi(1, groups_in_wave - current_group))))
	count_in_group = mini(count_in_group, remaining)

	for i in range(count_in_group):
		if enemies_spawned_in_wave >= enemies_in_wave:
			break
		_spawn_single_enemy(level)
		enemies_spawned_in_wave += 1

func _spawn_single_enemy(level: ThreatLevel) -> void:
	var scene_to_spawn: PackedScene = enemy_scene
	var spawn_as_swarm: bool = false

	match level:
		ThreatLevel.ALPHA:
			scene_to_spawn = enemy_scene
		ThreatLevel.BETA:
			if randf() < 0.30:
				scene_to_spawn = ranged_enemy_scene
		ThreatLevel.GAMMA:
			var roll = randf()
			if roll < 0.50:
				scene_to_spawn = enemy_scene
			elif roll < 0.75:
				scene_to_spawn = ranged_enemy_scene
			else:
				scene_to_spawn = charger_enemy_scene
		ThreatLevel.DELTA:
			var roll = randf()
			if roll < 0.30:
				scene_to_spawn = enemy_scene
			elif roll < 0.50:
				scene_to_spawn = ranged_enemy_scene
			elif roll < 0.70:
				scene_to_spawn = charger_enemy_scene
			else:
				scene_to_spawn = swarm_enemy_scene
				spawn_as_swarm = true
		ThreatLevel.OMEGA:
			var roll = randf()
			if roll < 0.25:
				scene_to_spawn = enemy_scene
			elif roll < 0.45:
				scene_to_spawn = ranged_enemy_scene
			elif roll < 0.60:
				scene_to_spawn = charger_enemy_scene
			else:
				scene_to_spawn = swarm_enemy_scene
				spawn_as_swarm = true

	if scene_to_spawn == null:
		scene_to_spawn = enemy_scene

	var spawn_count = 1
	if spawn_as_swarm:
		spawn_count = randi_range(3, 5)

	for j in range(spawn_count):
		var enemy_inst = scene_to_spawn.instantiate()
		if enemy_inst:
			enemy_inst.global_position = _get_random_spawn_pos()
			enemy_inst.target_player = player
			enemy_inst.died.connect(_on_enemy_died)
			if level >= ThreatLevel.GAMMA and randf() < 0.15 and enemy_inst.has_method("make_elite"):
				enemy_inst.make_elite()
			add_child(enemy_inst)

# ─── BOSS ────────────────────────────────────────────────────────────────────

func _spawn_boss() -> void:
	if mini_boss_scene == null or not is_instance_valid(player):
		start_breather()
		return

	var boss_inst = mini_boss_scene.instantiate()
	if boss_inst:
		boss_inst.global_position = _get_random_spawn_pos()
		boss_inst.target_player = player

		boss_inst.boss_health_changed.connect(_on_boss_health_changed)
		boss_inst.boss_defeated.connect(_on_boss_defeated)

		active_boss = boss_inst

		# Scale boss for later waves
		var wave_mult = 1.0 + (current_wave - 10) * 0.1
		boss_inst.max_health = ceili(boss_inst.max_health * wave_mult)
		boss_inst.speed *= 1.0 + (current_wave - 10) * 0.05

		if is_instance_valid(boss_health_bar):
			boss_health_bar.visible = true
			var boss_max = boss_inst.max_health
			if is_instance_valid(boss_hp_bar):
				boss_hp_bar.max_value = boss_max
				boss_hp_bar.value = boss_inst.health
			if is_instance_valid(boss_hp_label):
				boss_hp_label.text = "HP: %d / %d" % [boss_inst.health, boss_max]

		add_child(boss_inst)
		wave_state = WaveState.BOSS_ACTIVE
func _on_boss_health_changed(current: int, max_val: int) -> void:
	if is_instance_valid(boss_hp_bar):
		boss_hp_bar.max_value = max_val
		boss_hp_bar.value = current
	if is_instance_valid(boss_hp_label):
		boss_hp_label.text = "HP: %d / %d" % [current, max_val]

func _on_boss_defeated() -> void:
	active_boss = null
	if is_instance_valid(boss_health_bar):
		boss_health_bar.visible = false

	# Boss reward: Overclock Cell + score + banner
	var orb = CYBER_ORB_SCENE.instantiate()
	orb.global_position = player.global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
	orb.type = CyberOrb.OrbType.OVERCLOCK
	call_deferred("add_child", orb)

	enemies_defeated += 1  # Count boss as a kill
	_update_ui()
	_show_banner("THREAT NEUTRALIZED — +500 SCORE", Color(1.0, 0.85, 0.1, 1.0))

	wave_state = WaveState.BOSS_REWARD
	state_timer = 2.0

# ─── ENEMY DEATH ─────────────────────────────────────────────────────────────

func _on_enemy_died(enemy_inst = null) -> void:
	enemies_defeated += 1
	enemies_killed_in_wave += 1
	_update_ui()

	if is_instance_valid(player) and is_instance_valid(player.combat) and player.combat.has_method("register_combo_hit"):
		player.combat.register_combo_hit(1)

	if is_instance_valid(enemy_inst):
		var pos = enemy_inst.global_position
		_spawn_death_particle_burst(pos)

		if randf() < 0.40:
			var orb = CYBER_ORB_SCENE.instantiate()
			orb.global_position = pos
			orb.type = CyberOrb.OrbType.HEALTH if randf() < 0.6 else CyberOrb.OrbType.OVERCLOCK
			call_deferred("add_child", orb)

	# Kill streak announcements
	var announcement = ""
	if not is_boss_wave():
		match enemies_killed_in_wave:
			2: announcement = "DOUBLE KILL!"
			3: announcement = "TRIPLE KILL!"
			4: announcement = "QUADRA KILL!"
			5: announcement = "PENTA KILL!"
			10: announcement = "RAMPAGE x10!"
			20: announcement = "GODLIKE x20!"

		if announcement != "":
			_show_banner(announcement, Color(1.0, 0.85, 0.1, 1.0))

	# Check if wave is complete
	if (wave_state == WaveState.ACTIVE or wave_state == WaveState.SPAWNING) and enemies_killed_in_wave >= enemies_in_wave:
		start_breather()

# ─── UTILITY ─────────────────────────────────────────────────────────────────

func _get_random_spawn_pos() -> Vector2:
	var max_x = 750.0
	var max_y = 350.0
	var min_dist_from_player = 220.0
	var best_pos = global_position
	var max_found_dist = -1.0

	var player_pos = player.global_position if is_instance_valid(player) else Vector2.ZERO

	for i in range(30):
		var rx = randf_range(-max_x, max_x)
		var limit_y = max_y * (1.0 - abs(rx) / max_x)
		var ry = randf_range(-limit_y, limit_y)
		var candidate = Vector2(rx, ry)

		var dist = candidate.distance_to(player_pos)
		if dist >= min_dist_from_player:
			return candidate

		if dist > max_found_dist:
			max_found_dist = dist
			best_pos = candidate

	return best_pos

func _spawn_death_particle_burst(pos: Vector2) -> void:
	var ring = Line2D.new()
	var points = PackedVector2Array()
	var num_pts = 12
	for i in range(num_pts + 1):
		var angle = (i % num_pts) * (TAU / num_pts)
		points.append(Vector2(cos(angle), sin(angle)) * 8.0)
	ring.points = points
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.25, 0.15, 0.95)
	ring.global_position = pos
	ring.scale = Vector2(1.0, 0.5)
	add_child(ring)
	var tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(3.5, 1.75), 0.25)
	tween.tween_property(ring, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(ring.queue_free)

func trigger_camera_shake(intensity: float = 6.0) -> void:
	if is_instance_valid(player) and is_instance_valid(player.camera) and player.camera.has_method("trigger_shake"):
		player.camera.trigger_shake(intensity)
	else:
		var sm = _get_settings_manager()
		var scale_factor = sm.screen_shake_scale if is_instance_valid(sm) else 1.0
		camera_shake_intensity = maxf(camera_shake_intensity, intensity * scale_factor)

func _update_ui() -> void:
	if is_instance_valid(game_hud):
		game_hud.update_score(enemies_defeated)

func _on_player_died() -> void:
	if game_over_overlay and game_over_overlay.has_method("show_game_over"):
		game_over_overlay.show_game_over(enemies_defeated)

# ─── CYBER CIRCUITS PULSE ────────────────────────────────────────────────────
@onready var cyber_circuits: Node2D = get_node_or_null("DungeonPlatform/PlatformVisual/CyberCircuits") as Node2D
