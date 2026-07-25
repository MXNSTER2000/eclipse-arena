class_name TrainingGround
extends Node2D

const TrainingDummyScript = preload("res://scenes/enemy/training_dummy.gd")

@export var dummy_scene: PackedScene = preload("res://scenes/enemy/training_dummy.tscn")
@export var camera_zoom: Vector2 = Vector2(1.0, 1.0)

@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D

# UI HUD References
@onready var dps_label: Label = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/StatsRow/DPSLabel") as Label
@onready var max_hit_label: Label = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/StatsRow/MaxHitLabel") as Label
@onready var total_dmg_label: Label = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/StatsRow/TotalDmgLabel") as Label

@onready var reset_cd_button: Button = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/ButtonsRow/ResetCDButton") as Button
@onready var reset_dps_button: Button = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/ButtonsRow/ResetDPSButton") as Button
@onready var infinite_ult_button: Button = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/ButtonsRow/InfiniteUltButton") as Button
@onready var respawn_dummies_button: Button = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/ButtonsRow/RespawnDummiesButton") as Button
@onready var menu_button: Button = get_node_or_null("UI/Control/TrainingConsole/Margin/VBox/ButtonsRow/MenuButton") as Button

@onready var health_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/TopHP/HealthLabel") as Label
@onready var player_hp_bar: ProgressBar = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/TopHP/PlayerHPBar") as ProgressBar
@onready var dash_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownLabel") as Label
@onready var spin_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownLabel") as Label
@onready var ult_cd_label: Label = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownLabel") as Label
@onready var soul_orbs_container: HBoxContainer = get_node_or_null("UI/Control/DotaConsole/Margin/VBox/BottomRow/RightWing/SoulOrbsContainer") as HBoxContainer

# DPS Tracking
var total_damage_dealt: int = 0
var max_single_hit: int = 0
var damage_entries: Array = [] # Array of Dictionary {time: float, damage: int}
var is_infinite_overclock: bool = false
var camera_shake_intensity: float = 0.0

func _ready() -> void:
	if is_instance_valid(camera):
		camera.zoom = camera_zoom

	if is_instance_valid(player):
		player.player_died.connect(_on_player_died)
		player.health_changed.connect(_on_player_health_changed)

		if is_instance_valid(player.skills):
			player.skills.dash_charges_updated.connect(_on_dash_charges_updated)
			player.skills.dagger_marks_changed.connect(_on_dagger_marks_changed)
			player.skills.blade_spin_cooldown_updated.connect(_on_blade_spin_cooldown_updated)
			player.skills.ultimate_cooldown_updated.connect(_on_ultimate_cooldown_updated)

		if is_instance_valid(player.combat):
			player.combat.hit_impact_occurred.connect(trigger_camera_shake)

	# UI Button Signal Connections
	if reset_cd_button:
		reset_cd_button.pressed.connect(_on_reset_cooldowns_pressed)
	if reset_dps_button:
		reset_dps_button.pressed.connect(_on_reset_dps_pressed)
	if infinite_ult_button:
		infinite_ult_button.pressed.connect(_on_toggle_infinite_overclock_pressed)
	if respawn_dummies_button:
		respawn_dummies_button.pressed.connect(_on_respawn_dummies_pressed)
	if menu_button:
		menu_button.pressed.connect(_on_menu_pressed)

	_spawn_all_dummies()
	_update_stats_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_on_reset_cooldowns_pressed()

func trigger_camera_shake(intensity: float = 6.0) -> void:
	camera_shake_intensity = maxf(camera_shake_intensity, intensity)

func _process(delta: float) -> void:
	# Keep Overclock active if Infinite Overclock mode is enabled
	if is_infinite_overclock and is_instance_valid(player) and is_instance_valid(player.skills):
		player.skills.overclock_active_timer = 999.0
		player.skills.is_overclock_active = true

	# Clean up old damage entries (older than 3.0s)
	var current_time = Time.get_ticks_msec() / 1000.0
	var valid_entries: Array = []
	for entry in damage_entries:
		if current_time - entry.time <= 3.0:
			valid_entries.append(entry)
	damage_entries = valid_entries

	_update_stats_ui()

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

func record_damage(amount: int, _is_crit: bool) -> void:
	total_damage_dealt += amount
	max_single_hit = maxi(max_single_hit, amount)
	damage_entries.append({
		"time": Time.get_ticks_msec() / 1000.0,
		"damage": amount
	})
	_update_stats_ui()

func _update_stats_ui() -> void:
	# Calculate Live DPS over 3.0s window
	var window_damage: int = 0
	for entry in damage_entries:
		window_damage += int(entry.damage)
	var live_dps: float = float(window_damage) / 3.0 if damage_entries.size() > 0 else 0.0

	if dps_label:
		dps_label.text = "DPS: %.1f" % live_dps
	if max_hit_label:
		max_hit_label.text = "MAX HIT: %d" % max_single_hit
	if total_dmg_label:
		total_dmg_label.text = "TOTAL DMG: %d" % total_damage_dealt

func _spawn_all_dummies() -> void:
	# Clear existing dummies
	for d in get_tree().get_nodes_in_group("training_dummies"):
		if is_instance_valid(d):
			d.queue_free()

	if dummy_scene == null:
		return

	# 1. Static Target Dummy
	var d1 = dummy_scene.instantiate() as Node2D
	if d1:
		d1.set("dummy_type", 0) # TrainingDummy.DummyType.STATIC
		d1.global_position = Vector2(-160, -30)
		if d1.has_signal("damage_received"):
			d1.connect("damage_received", record_damage)
		call_deferred("add_child", d1)

	# 2. Attacking Dummy (Parry practice)
	var d2 = dummy_scene.instantiate() as Node2D
	if d2:
		d2.set("dummy_type", 1) # TrainingDummy.DummyType.ATTACKING
		d2.global_position = Vector2(0, -120)
		if d2.has_signal("damage_received"):
			d2.connect("damage_received", record_damage)
		call_deferred("add_child", d2)

	# 3. Low-HP Finisher Dummy
	var d3 = dummy_scene.instantiate() as Node2D
	if d3:
		d3.set("dummy_type", 2) # TrainingDummy.DummyType.LOW_HP
		d3.global_position = Vector2(160, -30)
		if d3.has_signal("damage_received"):
			d3.connect("damage_received", record_damage)
		call_deferred("add_child", d3)

func _on_reset_cooldowns_pressed() -> void:
	if is_instance_valid(player) and is_instance_valid(player.skills):
		player.skills.blade_spin_cooldown_timer = 0.0
		player.skills.ultimate_cooldown_timer = 0.0
		player.skills.current_dash_charges = player.skills.max_dash_charges
		player.skills.dagger_marks = player.skills.max_dagger_marks
		player.current_health = player.max_health
		FloatingText.spawn(get_tree().current_scene, "ALL COOLDOWNS RESET! (R)", player.global_position + Vector2(0, -32), FloatingText.TextType.MARK_DASH)

func _on_reset_dps_pressed() -> void:
	total_damage_dealt = 0
	max_single_hit = 0
	damage_entries.clear()
	_update_stats_ui()
	if is_instance_valid(player):
		FloatingText.spawn(get_tree().current_scene, "DPS METER RESET", player.global_position + Vector2(0, -32), FloatingText.TextType.NORMAL)

func _on_toggle_infinite_overclock_pressed() -> void:
	is_infinite_overclock = not is_infinite_overclock
	if is_infinite_overclock and is_instance_valid(player) and is_instance_valid(player.skills):
		player.skills.perform_ultimate()
		player.skills.overclock_active_timer = 999.0
		if infinite_ult_button:
			infinite_ult_button.text = "INF OVERCLOCK: ON"
	else:
		if is_instance_valid(player) and is_instance_valid(player.skills):
			player.skills.overclock_active_timer = 0.0
			player.skills.is_overclock_active = false
		if infinite_ult_button:
			infinite_ult_button.text = "INF OVERCLOCK: OFF"

func _on_respawn_dummies_pressed() -> void:
	_spawn_all_dummies()
	if is_instance_valid(player):
		FloatingText.spawn(get_tree().current_scene, "DUMMIES RESPAWNED", player.global_position + Vector2(0, -32), FloatingText.TextType.NORMAL)

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_player_health_changed(current: int, max_val: int) -> void:
	if is_instance_valid(player_hp_bar):
		player_hp_bar.max_value = max_val
		player_hp_bar.value = current
	if health_label:
		health_label.text = "HEALTH: %d / %d" % [current, max_val]

func _on_player_died() -> void:
	_on_reset_cooldowns_pressed()

func _on_dash_charges_updated(current: int, max_val: int, _progress: float) -> void:
	if dash_cd_label:
		dash_cd_label.text = "%d/%d" % [current, max_val]

func _on_blade_spin_cooldown_updated(current: float, _max_val: float) -> void:
	if spin_cd_label:
		spin_cd_label.text = "%.1fs" % current if current > 0.0 else "READY"

func _on_dagger_marks_changed(current: int, _max_val: int) -> void:
	if soul_orbs_container:
		for i in range(soul_orbs_container.get_child_count()):
			var orb = soul_orbs_container.get_child(i) as CanvasItem
			if orb:
				orb.modulate = Color(0.0, 0.95, 1.0, 1.0) if i < current else Color(0.15, 0.2, 0.3, 0.4)

func _on_ultimate_cooldown_updated(current: float, _max_val: float, active_left: float) -> void:
	if ult_cd_label:
		if active_left > 0.0:
			ult_cd_label.text = "HYPER %.1fs" % active_left
		elif current > 0.0:
			ult_cd_label.text = "%.1fs" % current
		else:
			ult_cd_label.text = "READY"
