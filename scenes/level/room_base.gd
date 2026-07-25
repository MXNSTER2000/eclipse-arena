class_name RoomBase
extends Node2D

@export var enemy_scene: PackedScene = preload("res://scenes/enemy/swarm_enemy.tscn")

@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
var player: Player = null

# HUD Node References
@onready var floor_header_label: Label = get_node_or_null("UI/Control/TopHeaderCard/VBox/FloorHeaderLabel") as Label
@onready var score_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ScoreLabel") as Label
@onready var health_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/TopHP/HealthLabel") as Label
@onready var player_hp_bar: ProgressBar = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/TopHP/PlayerHPBar") as ProgressBar
@onready var combo_badge: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ComboBadge") as Label

@onready var dash_cd_overlay: ColorRect = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownOverlay") as ColorRect
@onready var dash_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownLabel") as Label
@onready var spin_cd_overlay: ColorRect = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownOverlay") as ColorRect
@onready var spin_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownLabel") as Label
@onready var ult_cd_overlay: ColorRect = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownOverlay") as ColorRect
@onready var ult_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownLabel") as Label

@onready var game_over_overlay: Control = get_node_or_null("UI/GameOverOverlay") as Control
@onready var pause_menu: Control = get_node_or_null("UI/PauseMenu") as Control

var spawn_markers: Array[Marker2D] = []
var alive_enemies_count: int = 0
var enemies_defeated_this_floor: int = 0
var combo_count: int = 0
var combo_timer: float = 0.0
var camera_shake_intensity: float = 0.0

func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")

func _ready() -> void:
	# Find Player under YSort_Entities or YSortContainer
	player = get_node_or_null("YSort_Entities/Player") as Player
	if not is_instance_valid(player):
		player = get_node_or_null("YSortContainer/Player") as Player
	if not is_instance_valid(player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0] as Player

	var cm = get_node_or_null("/root/CampaignManager")
	var current_fl = cm.current_floor if cm else 1

	if is_instance_valid(player) and cm:
		cm.apply_buffs_to_player(player)

	# Connect Player Signals
	if is_instance_valid(player):
		player.player_died.connect(_on_player_died)
		player.health_changed.connect(_on_player_health_changed)
		player.dash_charges_updated.connect(_on_dash_charges_updated)
		player.blade_spin_cooldown_updated.connect(_on_blade_spin_cooldown_updated)
		if player.has_signal("ultimate_cooldown_updated"):
			player.ultimate_cooldown_updated.connect(_on_ultimate_cooldown_updated)
		if player.has_signal("hit_impact_occurred"):
			player.hit_impact_occurred.connect(trigger_camera_shake)
			
		_on_player_health_changed(player.current_health, player.max_health)
		_on_dash_charges_updated(player.current_dash_charges, player.max_dash_charges, 1.0)
		if is_instance_valid(camera):
			camera.global_position = player.global_position
			camera.make_current()

	_update_floor_header(current_fl)
	_collect_spawn_markers()
	_spawn_enemies_at_markers(current_fl)

func _collect_spawn_markers() -> void:
	spawn_markers.clear()
	var spawn_parent = get_node_or_null("YSort_Entities/EnemySpawns")
	if not is_instance_valid(spawn_parent):
		spawn_parent = get_node_or_null("YSortContainer/EnemySpawns")
		
	if is_instance_valid(spawn_parent):
		for child in spawn_parent.get_children():
			if child is Marker2D:
				spawn_markers.append(child)
				
	if spawn_markers.is_empty():
		for node in get_tree().get_nodes_in_group("spawn_points"):
			if node is Marker2D:
				spawn_markers.append(node)

func _spawn_enemies_at_markers(floor_num: int) -> void:
	alive_enemies_count = 0
	var ysort_container = get_node_or_null("YSort_Entities")
	if not is_instance_valid(ysort_container):
		ysort_container = get_node_or_null("YSortContainer")
	if not is_instance_valid(ysort_container):
		ysort_container = self

	for marker in spawn_markers:
		var scene_to_spawn = enemy_scene
		if not is_instance_valid(scene_to_spawn):
			scene_to_spawn = preload("res://scenes/enemy/swarm_enemy.tscn")
			
		var enemy_inst = scene_to_spawn.instantiate() as Node2D
		if is_instance_valid(enemy_inst):
			enemy_inst.global_position = marker.global_position
			
			ysort_container.add_child(enemy_inst)
			_apply_floor_scaling_to_enemy(enemy_inst, floor_num)
			if "target_player" in enemy_inst:
				enemy_inst.target_player = player
			alive_enemies_count += 1

			if enemy_inst.has_signal("died"):
				enemy_inst.died.connect(_on_enemy_died)

	_update_ui()
	
	if alive_enemies_count == 0:
		_unlock_elevator()

func _apply_floor_scaling_to_enemy(enemy_inst: Node2D, floor_num: int) -> void:
	var health_bonus := maxi(0, floor_num - 1) * 15
	var damage_bonus := maxi(0, floor_num - 1) * 2

	if health_bonus > 0:
		if "max_health" in enemy_inst:
			enemy_inst.max_health += health_bonus
			if "health" in enemy_inst:
				enemy_inst.health = enemy_inst.max_health
			elif "current_health" in enemy_inst:
				enemy_inst.current_health = enemy_inst.max_health
		elif "health" in enemy_inst:
			enemy_inst.health += health_bonus

	if damage_bonus > 0:
		if "attack_damage" in enemy_inst:
			enemy_inst.attack_damage += damage_bonus
		if "charge_damage" in enemy_inst:
			enemy_inst.charge_damage += damage_bonus
		if "slam_damage" in enemy_inst:
			enemy_inst.slam_damage += damage_bonus

func _on_enemy_died(_inst: Node) -> void:
	alive_enemies_count -= 1
	enemies_defeated_this_floor += 1
	_update_ui()
	
	if alive_enemies_count <= 0:
		_unlock_elevator()

func _unlock_elevator() -> void:
	var elevator = find_child("ElevatorExit", true, false)
	if is_instance_valid(elevator) and elevator.has_method("unlock"):
		elevator.unlock()

func _update_floor_header(floor_num: int) -> void:
	var sector_name = "SECURITY SECTOR"
	if floor_num >= 4 and floor_num <= 6:
		sector_name = "R&D CYBERNETICS LAB"
	elif floor_num >= 7 and floor_num <= 9:
		sector_name = "EXECUTIVE DEFENSE"
	elif floor_num == 10:
		sector_name = "PENTHOUSE SUITE - OVERLORD BOSS"

	var text = "🏢 ECLIPSE TOWER - FLOOR %d / 10 (%s)" % [floor_num, sector_name]
	if is_instance_valid(floor_header_label):
		floor_header_label.text = text

func _process(delta: float) -> void:
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			_update_ui()
			if is_instance_valid(player) and player.has_method("set_flow_buff"):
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

func trigger_camera_shake(intensity: float = 6.0) -> void:
	var sm = _get_settings_manager()
	var scale_factor = sm.screen_shake_scale if is_instance_valid(sm) else 1.0
	camera_shake_intensity = maxf(camera_shake_intensity, intensity * scale_factor)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if is_instance_valid(game_over_overlay) and game_over_overlay.visible:
				return
			if is_instance_valid(pause_menu) and pause_menu.has_method("toggle_pause"):
				pause_menu.toggle_pause()
				get_viewport().set_input_as_handled()

func _update_ui() -> void:
	if score_label:
		score_label.text = "💀 SLAIN: %d" % enemies_defeated_this_floor
	if is_instance_valid(combo_badge):
		if combo_count > 0:
			combo_badge.text = "🔥 %d COMBO" % combo_count
			combo_badge.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1) if combo_count >= 5 else Color(0.0, 0.95, 1.0))
		else:
			combo_badge.text = "🔥 0 COMBO"
			combo_badge.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7))

func _on_player_health_changed(current: int, max_val: int) -> void:
	if is_instance_valid(player_hp_bar):
		player_hp_bar.max_value = max_val
		player_hp_bar.value = current
	if health_label:
		health_label.text = "HEALTH: %d / %d" % [current, max_val]

func _on_dash_charges_updated(current: int, max_val: int, _ratio: float) -> void:
	if is_instance_valid(dash_cd_label):
		dash_cd_label.text = "%d/%d" % [current, max_val]
	if is_instance_valid(dash_cd_overlay):
		dash_cd_overlay.visible = (current == 0)

func _on_blade_spin_cooldown_updated(remaining: float, _duration: float) -> void:
	if is_instance_valid(spin_cd_overlay) and is_instance_valid(spin_cd_label):
		if remaining > 0.0:
			spin_cd_overlay.visible = true
			spin_cd_label.text = "%.1fs" % remaining
		else:
			spin_cd_overlay.visible = false
			spin_cd_label.text = ""

func _on_ultimate_cooldown_updated(remaining: float, duration: float, active_left: float) -> void:
	if is_instance_valid(ult_cd_overlay) and is_instance_valid(ult_cd_label):
		if active_left > 0.0:
			ult_cd_overlay.visible = true
			ult_cd_overlay.anchor_top = 0.0
			ult_cd_overlay.color = Color(1.0, 0.85, 0.1, 0.45)
			ult_cd_label.text = "HYPER %.1fs" % active_left
		elif remaining > 0.0:
			ult_cd_overlay.visible = true
			ult_cd_overlay.color = Color(0, 0, 0, 0.75)
			var ratio = remaining / duration
			ult_cd_overlay.anchor_top = 1.0 - ratio
			ult_cd_label.text = "%.1fs" % remaining
		else:
			ult_cd_overlay.visible = false
			ult_cd_label.text = "READY"

func _on_player_died() -> void:
	if game_over_overlay and game_over_overlay.has_method("show_game_over"):
		game_over_overlay.show_game_over(enemies_defeated_this_floor)
