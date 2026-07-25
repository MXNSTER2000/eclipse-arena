extends Node2D

@export var enemy_scene: PackedScene = preload("res://scenes/enemy/enemy.tscn")
@export var ranged_enemy_scene: PackedScene = preload("res://scenes/enemy/ranged_enemy.tscn")
@export var charger_enemy_scene: PackedScene = preload("res://scenes/enemy/charger_enemy.tscn")
@export var swarm_enemy_scene: PackedScene = preload("res://scenes/enemy/swarm_enemy.tscn")
@export var mini_boss_scene: PackedScene = preload("res://scenes/enemy/mini_boss.tscn")

@onready var camera: Camera2D = $Camera2D
@onready var player: Player = $Player
@onready var wave_timer: Timer = $WaveSpawner/Timer
@onready var score_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ScoreLabel") as Label
@onready var health_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/TopHP/HealthLabel") as Label
@onready var player_hp_bar: ProgressBar = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/TopHP/PlayerHPBar") as ProgressBar
@onready var combo_badge: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ComboBadge") as Label

# Dota / Diablo HUD References
@onready var move_marker: Node2D = $MoveTargetMarker
@onready var dash_cd_overlay: ColorRect = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownOverlay") as ColorRect
@onready var dash_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownLabel") as Label
@onready var spin_cd_overlay: ColorRect = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownOverlay") as ColorRect
@onready var spin_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownLabel") as Label
@onready var ult_cd_overlay: ColorRect = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownOverlay") as ColorRect
@onready var ult_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownLabel") as Label
@onready var soul_orbs_container: HBoxContainer = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/RightWing/SoulOrbsContainer") as HBoxContainer

@onready var mobile_layout: Control = $UI/Control/MobileLayout

# Boss Health Bar UI References (Safe Null-Check)
@onready var boss_health_bar: Control = get_node_or_null("UI/Control/BossHealthBar") as Control
@onready var boss_hp_bar: ProgressBar = get_node_or_null("UI/Control/BossHealthBar/VBoxContainer/ProgressBar") as ProgressBar
@onready var boss_hp_label: Label = get_node_or_null("UI/Control/BossHealthBar/VBoxContainer/HPTextLabel") as Label

# Game Over & Pause Menu Reference
@onready var game_over_overlay: Control = $UI/GameOverOverlay
@onready var pause_menu: Control = get_node_or_null("UI/PauseMenu") as Control
@onready var kill_streak_banner: Label = get_node_or_null("UI/Control/KillStreakBanner") as Label

const CYBER_ORB_SCENE = preload("res://scenes/items/cyber_orb.tscn")

var enemies_defeated: int = 0
var next_boss_kill_milestone: int = 50
var active_boss: Node = null
var marker_tween: Tween = null
var camera_shake_intensity: float = 0.0

var combo_count: int = 0
var combo_timer: float = 0.0

func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")

func _ready() -> void:
	if wave_timer:
		wave_timer.timeout.connect(_on_wave_timer_timeout)
		wave_timer.start(1.8)
	
	if is_instance_valid(player):
		player.player_died.connect(_on_player_died)
		player.health_changed.connect(_on_player_health_changed)

		if is_instance_valid(player.skills):
			player.skills.dash_charges_updated.connect(_on_dash_charges_updated)
			player.skills.dagger_marks_changed.connect(_on_dagger_marks_changed)
			player.skills.blade_spin_cooldown_updated.connect(_on_blade_spin_cooldown_updated)
			player.skills.ultimate_cooldown_updated.connect(_on_ultimate_cooldown_updated)
			_on_dagger_marks_changed(player.skills.dagger_marks, player.skills.max_dagger_marks)
			_on_dash_charges_updated(player.skills.current_dash_charges, player.skills.max_dash_charges, 1.0)

		if is_instance_valid(player.movement):
			player.movement.right_click_moved.connect(_on_right_click_moved)

		if is_instance_valid(player.combat):
			player.combat.hit_impact_occurred.connect(trigger_camera_shake)

		_on_player_health_changed(player.current_health, player.max_health)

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

func trigger_camera_shake(intensity: float = 6.0) -> void:
	var sm = _get_settings_manager()
	var scale_factor = sm.screen_shake_scale if is_instance_valid(sm) else 1.0
	camera_shake_intensity = maxf(camera_shake_intensity, intensity * scale_factor)

func _update_wave_spawn_rate() -> void:
	if not is_instance_valid(wave_timer):
		return
	if enemies_defeated >= 45:
		wave_timer.wait_time = 0.8
	elif enemies_defeated >= 25:
		wave_timer.wait_time = 1.0
	elif enemies_defeated >= 10:
		wave_timer.wait_time = 1.4
	else:
		wave_timer.wait_time = 1.8

@onready var cyber_circuits: Node2D = get_node_or_null("DungeonPlatform/PlatformVisual/CyberCircuits") as Node2D

func _process(delta: float) -> void:
	if is_instance_valid(cyber_circuits):
		var pulse = (sin(Time.get_ticks_msec() / 1000.0 * 2.5) + 1.0) / 2.0
		cyber_circuits.modulate.a = 0.45 + pulse * 0.45

	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			_update_ui()
			if is_instance_valid(player):
				if player.has_method("update_combo_tier"):
					player.update_combo_tier(0)
				elif player.has_method("set_flow_buff"):
					player.set_flow_buff(false)

	if is_instance_valid(player) and is_instance_valid(camera):
		var mouse_pos = get_global_mouse_position()
		var look_ahead = (mouse_pos - player.global_position) * 0.15
		look_ahead = look_ahead.limit_length(100.0)
		var target_pos = player.global_position + look_ahead
		camera.global_position = camera.global_position.lerp(target_pos, 10.0 * delta)
		
		if camera_shake_intensity > 0.0:
			camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * camera_shake_intensity
			camera_shake_intensity = move_toward(camera_shake_intensity, 0.0, 30.0 * delta)
		else:
			camera.offset = Vector2.ZERO

func _on_wave_timer_timeout() -> void:
	if not is_instance_valid(player):
		return
	
	_spawn_enemy()

func _get_random_spawn_pos() -> Vector2:
	var best_pos: Vector2 = Vector2.ZERO
	var min_dist_to_player: float = 240.0

	for attempts in range(25):
		var rx: float = randf_range(-0.85, 0.85)
		var max_ry: float = (1.0 - absf(rx)) * 0.85
		var ry: float = randf_range(-max_ry, max_ry)

		var candidate = Vector2(rx * 840.0, ry * 420.0)

		if is_instance_valid(player):
			if candidate.distance_to(player.global_position) >= min_dist_to_player:
				return candidate
			best_pos = candidate
		else:
			return candidate

	return best_pos

func _spawn_enemy() -> void:
	# Select enemy scene based on kill count (gradual ramp-up)
	var scene_to_spawn: PackedScene = enemy_scene
	var spawn_count: int = 1
	
	if enemies_defeated >= 30: # Tier 4: Melee (35%), Ranged (25%), Charger (20%), Swarm (20%)
		var roll = randf()
		if roll < 0.35:
			scene_to_spawn = enemy_scene
		elif roll < 0.60:
			scene_to_spawn = ranged_enemy_scene
		elif roll < 0.80:
			scene_to_spawn = charger_enemy_scene
		else:
			scene_to_spawn = swarm_enemy_scene
			spawn_count = randi_range(3, 5) # Swarms appear in groups!
	elif enemies_defeated >= 20: # Tier 3: Melee (50%), Ranged (30%), Charger (20%)
		var roll = randf()
		if roll < 0.50:
			scene_to_spawn = enemy_scene
		elif roll < 0.80:
			scene_to_spawn = ranged_enemy_scene
		else:
			scene_to_spawn = charger_enemy_scene
	elif enemies_defeated >= 10: # Tier 2: Melee (70%), Ranged (30%)
		if randf() < 0.30:
			scene_to_spawn = ranged_enemy_scene
		else:
			scene_to_spawn = enemy_scene
	else: # Tier 1: Melee only (0..9 kills)
		scene_to_spawn = enemy_scene

	if scene_to_spawn == null:
		scene_to_spawn = enemy_scene

	for i in range(spawn_count):
		var enemy_inst = scene_to_spawn.instantiate()
		if enemy_inst:
			enemy_inst.global_position = _get_random_spawn_pos()
			enemy_inst.target_player = player
			enemy_inst.died.connect(_on_enemy_died)
			if enemies_defeated >= 40 and randf() < 0.15 and enemy_inst.has_method("make_elite"):
				enemy_inst.make_elite()
			add_child(enemy_inst)

func _spawn_mini_boss() -> void:
	if mini_boss_scene == null or not is_instance_valid(player):
		return
		
	var boss_inst = mini_boss_scene.instantiate()
	if boss_inst:
		boss_inst.global_position = _get_random_spawn_pos()
		boss_inst.target_player = player
		boss_inst.died.connect(_on_enemy_died)
		
		# Connect boss health bar events
		boss_inst.boss_health_changed.connect(_on_boss_health_changed)
		boss_inst.boss_defeated.connect(_on_boss_defeated)
		
		active_boss = boss_inst
		
		if is_instance_valid(boss_health_bar):
			boss_health_bar.visible = true
			if is_instance_valid(boss_hp_bar):
				boss_hp_bar.max_value = boss_inst.max_health
				boss_hp_bar.value = boss_inst.health
			if is_instance_valid(boss_hp_label):
				boss_hp_label.text = "HP: %d / %d" % [boss_inst.health, boss_inst.max_health]
				
		add_child(boss_inst)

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

func _on_enemy_died(enemy_inst = null) -> void:
	enemies_defeated += 1
	_update_ui()
	_update_wave_spawn_rate()
	
	combo_count += 1
	combo_timer = 3.0
	if is_instance_valid(player):
		if player.has_method("update_combo_tier"):
			player.update_combo_tier(combo_count)
		elif player.has_method("set_flow_buff"):
			player.set_flow_buff(combo_count >= 5)

	if is_instance_valid(enemy_inst):
		var pos = enemy_inst.global_position
		_spawn_death_particle_burst(pos)
		
		# 40% Chance to drop Cyber Orbs (HP or Energy)
		if randf() < 0.40:
			var orb = CYBER_ORB_SCENE.instantiate()
			orb.global_position = pos
			orb.type = CyberOrb.OrbType.HEALTH if randf() < 0.6 else CyberOrb.OrbType.ENERGY
			call_deferred("add_child", orb)

	var announcement = ""
	match combo_count:
		2: announcement = "DOUBLE KILL!"
		3: announcement = "TRIPLE KILL!"
		5: announcement = "PENTA KILL!"
		10: announcement = "RAMPAGE x10!"
		20: announcement = "GODLIKE x20!"

	if announcement != "":
		_show_kill_streak_banner(announcement)
	
	# Check mini-boss spawn milestone (every 50 kills)
	if enemies_defeated >= next_boss_kill_milestone:
		next_boss_kill_milestone += 50
		_spawn_mini_boss()

func _show_kill_streak_banner(text: String) -> void:
	if not is_instance_valid(kill_streak_banner):
		return
	kill_streak_banner.text = text
	kill_streak_banner.visible = true
	kill_streak_banner.modulate.a = 1.0
	kill_streak_banner.scale = Vector2(1.25, 1.25)
	
	var tween = kill_streak_banner.create_tween()
	tween.set_parallel(true)
	tween.tween_property(kill_streak_banner, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(kill_streak_banner, "modulate:a", 0.0, 0.28).set_delay(0.85)
	tween.chain().tween_callback(func(): if is_instance_valid(kill_streak_banner): kill_streak_banner.visible = false)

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
	ring.scale = Vector2(1.0, 0.5) # Iso 2:1 ground alignment!
	add_child(ring)
	
	var tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(3.5, 1.75), 0.25)
	tween.tween_property(ring, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(ring.queue_free)

func _update_ui() -> void:
	if score_label:
		score_label.text = "💀 SLAIN: %d" % enemies_defeated
	if is_instance_valid(combo_badge):
		if combo_count > 0:
			combo_badge.text = "🔥 %d COMBO" % combo_count
			if combo_count >= 5:
				combo_badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
			else:
				combo_badge.add_theme_color_override("font_color", Color(0.0, 0.95, 1.0))
		else:
			combo_badge.text = "🔥 0 COMBO"
			combo_badge.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7))

func _on_player_health_changed(current: int, max_val: int) -> void:
	if is_instance_valid(player_hp_bar):
		player_hp_bar.max_value = max_val
		player_hp_bar.value = current
	if health_label:
		health_label.text = "HEALTH: %d / %d" % [current, max_val]
		if current <= 30:
			health_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
		else:
			health_label.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4))

func _on_player_died() -> void:
	if game_over_overlay and game_over_overlay.has_method("show_game_over"):
		game_over_overlay.show_game_over(enemies_defeated)

func _on_right_click_moved(target_pos: Vector2) -> void:
	if move_marker:
		move_marker.global_position = target_pos
		move_marker.visible = true
		move_marker.scale = Vector2(0.6, 0.6)
		move_marker.modulate = Color(0.0, 0.95, 1.0, 1.0)
		
		if marker_tween and marker_tween.is_running():
			marker_tween.kill()
			
		marker_tween = create_tween()
		marker_tween.set_parallel(true)
		marker_tween.tween_property(move_marker, "scale", Vector2(1.3, 1.3), 0.25)
		marker_tween.tween_property(move_marker, "modulate:a", 0.0, 0.25)
		marker_tween.chain().tween_callback(func(): move_marker.visible = false)

func _on_dash_charges_updated(current: int, max_val: int, _progress: float) -> void:
	if dash_cd_label:
		dash_cd_label.text = "%d/%d" % [current, max_val]
		if current < max_val:
			dash_cd_label.add_theme_color_override("font_color", Color(0.0, 0.95, 1.0))
		else:
			dash_cd_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))

func _on_blade_spin_cooldown_updated(current: float, max_val: float) -> void:
	if not is_instance_valid(spin_cd_overlay) or not is_instance_valid(spin_cd_label):
		return
		
	if current > 0.0:
		spin_cd_overlay.visible = true
		var ratio = current / max_val
		spin_cd_overlay.anchor_top = 1.0 - ratio
		spin_cd_label.text = "%.1fs" % current
	else:
		spin_cd_overlay.visible = false
		spin_cd_label.text = "READY"

func _on_dagger_marks_changed(current: int, _max_val: int) -> void:
	if soul_orbs_container:
		for i in range(soul_orbs_container.get_child_count()):
			var orb = soul_orbs_container.get_child(i) as CanvasItem
			if orb:
				if i < current:
					orb.modulate = Color(0.0, 0.95, 1.0, 1.0) # Neon Cyan Dagger Marks
				else:
					orb.modulate = Color(0.15, 0.2, 0.3, 0.4)

func _on_ultimate_cooldown_updated(current: float, max_val: float, active_left: float) -> void:
	if not is_instance_valid(ult_cd_overlay) or not is_instance_valid(ult_cd_label):
		return

	if active_left > 0.0:
		ult_cd_overlay.visible = true
		ult_cd_overlay.anchor_top = 0.0
		ult_cd_overlay.color = Color(1.0, 0.85, 0.1, 0.45) # Active Overclock Mode Gold Glow
		ult_cd_label.text = "HYPER %.1fs" % active_left
	elif current > 0.0:
		ult_cd_overlay.visible = true
		ult_cd_overlay.color = Color(0, 0, 0, 0.75)
		var ratio = current / max_val
		ult_cd_overlay.anchor_top = 1.0 - ratio
		ult_cd_label.text = "%.1fs" % current
	else:
		ult_cd_overlay.visible = false
		ult_cd_label.text = "READY"
