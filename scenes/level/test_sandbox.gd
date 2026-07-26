class_name TestSandbox
extends Node2D

const TrainingDummyScript = preload("res://scenes/enemy/training_dummy.gd")

@export var dummy_scene: PackedScene = preload("res://scenes/enemy/training_dummy.tscn")

@onready var player: Player = $Player

# UI References
@onready var dps_label: Label = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/StatsRow/DPSLabel") as Label
@onready var max_hit_label: Label = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/StatsRow/MaxHitLabel") as Label
@onready var total_dmg_label: Label = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/StatsRow/TotalDmgLabel") as Label

@onready var reset_cd_button: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/ButtonsRow/ResetCDButton") as Button
@onready var reset_dps_button: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/ButtonsRow/ResetDPSButton") as Button
@onready var infinite_ult_button: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/ButtonsRow/InfiniteUltButton") as Button
@onready var respawn_dummies_button: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/ButtonsRow/RespawnDummiesButton") as Button
@onready var menu_button: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/ButtonsRow/MenuButton") as Button

# Zone Teleport Buttons
@onready var tp_dialogue_btn: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/TeleportRow/TPDialogue") as Button
@onready var tp_combat_btn: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/TeleportRow/TPCombat") as Button
@onready var tp_systems_btn: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/TeleportRow/TPSystems") as Button
@onready var tp_movement_btn: Button = get_node_or_null("UI/Control/DebugConsole/Margin/VBox/TeleportRow/TPMovement") as Button

# Zone Spawn / Teleport Targets
@onready var tp_target_dialogue: Marker2D = get_node_or_null("Zones/DialogueBay/TPTarget") as Marker2D
@onready var tp_target_combat: Marker2D = get_node_or_null("Zones/CombatArena/TPTarget") as Marker2D
@onready var tp_target_systems: Marker2D = get_node_or_null("Zones/SystemsHub/TPTarget") as Marker2D
@onready var tp_target_movement: Marker2D = get_node_or_null("Zones/MovementZone/TPTarget") as Marker2D

# DPS Tracking
var total_damage_dealt: int = 0
var max_single_hit: int = 0
var damage_entries: Array = []
var is_infinite_overclock: bool = false

func _ready() -> void:
	if is_instance_valid(player):
		player.player_died.connect(_on_player_died)
		player.health_changed.connect(_on_player_health_changed)

		if is_instance_valid(player.skills):
			player.skills.dash_charges_updated.connect(_on_dash_charges_updated)
			player.skills.dagger_marks_changed.connect(_on_dagger_marks_changed)
			player.skills.blade_spin_cooldown_updated.connect(_on_blade_spin_cooldown_updated)
			player.skills.overclock_gauge_changed.connect(_on_overclock_gauge_changed)
			player.skills.overclock_active_updated.connect(_on_overclock_active_updated)

		if is_instance_valid(player.combat):
			player.combat.hit_impact_occurred.connect(trigger_camera_shake)

	# Setup Debug Console Signal Connections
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

	# Teleport Buttons
	if tp_dialogue_btn:
		tp_dialogue_btn.pressed.connect(func(): teleport_player(tp_target_dialogue.global_position if tp_target_dialogue else Vector2(-400, -200)))
	if tp_combat_btn:
		tp_combat_btn.pressed.connect(func(): teleport_player(tp_target_combat.global_position if tp_target_combat else Vector2(400, -200)))
	if tp_systems_btn:
		tp_systems_btn.pressed.connect(func(): teleport_player(tp_target_systems.global_position if tp_target_systems else Vector2(-400, 200)))
	if tp_movement_btn:
		tp_movement_btn.pressed.connect(func(): teleport_player(tp_target_movement.global_position if tp_target_movement else Vector2(400, 200)))

	_spawn_all_dummies()
	_update_stats_ui()

	var elevator = get_node_or_null("Zones/SystemsHub/ElevatorExit")
	if elevator and elevator.has_method("unlock"):
		elevator.unlock()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_on_reset_cooldowns_pressed()

func trigger_camera_shake(intensity: float = 6.0) -> void:
	if is_instance_valid(player) and is_instance_valid(player.camera) and player.camera.has_method("trigger_shake"):
		player.camera.trigger_shake(intensity)

func _process(_delta: float) -> void:
	if is_infinite_overclock and is_instance_valid(player) and is_instance_valid(player.skills):
		player.skills.overclock_active_timer = 999.0
		player.skills.is_overclock_active = true

	var current_time = Time.get_ticks_msec() / 1000.0
	var valid_entries: Array = []
	for entry in damage_entries:
		if current_time - entry.time <= 3.0:
			valid_entries.append(entry)
	damage_entries = valid_entries

	_update_stats_ui()

func record_damage(amount: int, _is_crit: bool) -> void:
	total_damage_dealt += amount
	max_single_hit = maxi(max_single_hit, amount)
	damage_entries.append({
		"time": Time.get_ticks_msec() / 1000.0,
		"damage": amount
	})
	_update_stats_ui()

func handle_sandbox_event(event_name: String) -> void:
	match event_name:
		"spawn_dummies":
			_on_respawn_dummies_pressed()
		"heal_player":
			if is_instance_valid(player):
				player.current_health = player.max_health
				if player.has_signal("health_changed"):
					player.health_changed.emit(player.current_health, player.max_health)
		"infinite_overclock":
			is_infinite_overclock = true
			if is_instance_valid(player) and is_instance_valid(player.skills):
				player.skills.trigger_overclock()
			if infinite_ult_button:
				infinite_ult_button.text = "INF OVERCLOCK: ON"

func teleport_player(pos: Vector2) -> void:
	if is_instance_valid(player):
		player.global_position = pos

func _update_stats_ui() -> void:
	var window_damage: int = 0
	for entry in damage_entries:
		window_damage += int(entry.damage)
	var current_dps: float = float(window_damage) / 3.0

	if dps_label:
		dps_label.text = "DPS (3s): " + str(snappedf(current_dps, 0.1))
	if max_hit_label:
		max_hit_label.text = "MAX HIT: " + str(max_single_hit)
	if total_dmg_label:
		total_dmg_label.text = "TOTAL: " + str(total_damage_dealt)

func _on_reset_cooldowns_pressed() -> void:
	if is_instance_valid(player) and is_instance_valid(player.skills):
		player.skills.dash_recharge_timer = 0.0
		player.skills.blade_spin_cooldown_timer = 0.0
		player.skills.overclock_gauge = 1.0
		player.skills.current_dash_charges = player.skills.max_dash_charges
		player.skills.dagger_marks = player.skills.max_dagger_marks
		player.current_health = player.max_health

func _on_reset_dps_pressed() -> void:
	total_damage_dealt = 0
	max_single_hit = 0
	damage_entries.clear()
	_update_stats_ui()

func _on_toggle_infinite_overclock_pressed() -> void:
	is_infinite_overclock = not is_infinite_overclock
	if infinite_ult_button:
		infinite_ult_button.text = "INF OVERCLOCK: " + ("ON" if is_infinite_overclock else "OFF")

func _on_respawn_dummies_pressed() -> void:
	for child in get_children():
		if child is CharacterBody2D and child.script == TrainingDummyScript:
			child.queue_free()
	_spawn_all_dummies()

func _spawn_all_dummies() -> void:
	var dummy_positions = [
		Vector2(300, -250),
		Vector2(450, -250),
		Vector2(375, -150)
	]
	for pos in dummy_positions:
		var dummy = dummy_scene.instantiate()
		dummy.position = pos
		add_child(dummy)
		if dummy.has_signal("damage_taken"):
			dummy.damage_taken.connect(record_damage)

func _on_player_died() -> void:
	await get_tree().create_timer(1.5).timeout
	if is_instance_valid(player):
		player.current_health = player.max_health
		player.global_position = Vector2.ZERO
		if player.has_signal("health_changed"):
			player.health_changed.emit(player.current_health, player.max_health)

func _on_player_health_changed(_cur: float, _max_hp: float) -> void:
	pass

func _on_dash_charges_updated(_c: int, _m: int, _progress: float = 0.0) -> void:
	pass

func _on_dagger_marks_changed(_count: int, _max_marks: int = 3) -> void:
	pass

func _on_blade_spin_cooldown_updated(_rem: float, _dur: float) -> void:
	pass

func _on_overclock_gauge_changed(_cur: float) -> void:
	pass

func _on_overclock_active_updated(_left: float, _duration: float = 0.0) -> void:
	pass

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
