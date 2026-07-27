class_name Player
extends CharacterBody2D

## Emitted whenever health updates.
signal health_changed(current_health: int, max_health: int)
## Emitted when player health reaches zero.
signal player_died
## Emitted whenever player state changes.
signal state_changed(old_state: int, new_state: int)

enum State { IDLE, MOVING, ATTACKING, DASHING, PARRYING, EXECUTING, STUNNED }
var current_state: State = State.IDLE

const CYBER_WAVE_SCENE = preload("res://scenes/items/cyber_wave.tscn")
const CYBER_ORB_SCENE = preload("res://scenes/items/cyber_orb.tscn")

@export var max_health: int = 100
@export var current_health: int = 100:
	set(val):
		current_health = clampi(val, 0, max_health)
		health_changed.emit(current_health, max_health)

@export var base_attack_damage: int = 10
@export_range(0.0, 1.0, 0.001) var crit_chance: float = 0.001

var attack_damage_multiplier: float = 1.0
var invincibility_timer: float = 0.0
var attack_tween: Tween = null
var spin_tween: Tween = null

const PlayerMovementScript = preload("res://scenes/player/components/player_movement.gd")
const PlayerCombatScript = preload("res://scenes/player/components/player_combat.gd")
const PlayerSkillsScript = preload("res://scenes/player/components/player_skills.gd")
const PlayerCameraScript = preload("res://scenes/player/components/player_camera.gd")
const PlayerBotControllerScript = preload("res://scenes/player/components/player_bot_controller.gd")
const BotAnalyticsOverlayScript = preload("res://scenes/ui/bot_analytics_overlay.gd")

@onready var movement: Node = $PlayerMovement
@onready var combat: Node = $PlayerCombat
@onready var skills: Node = $PlayerSkills
@onready var sfx: Node = $PlayerSFX
@onready var camera: Node = get_node_or_null("PlayerCamera")
@onready var bot_controller: Node = get_node_or_null("PlayerBotController")

@onready var basic_attack_area: Area2D = $IsoGroundContainer/BasicAttackArea
@onready var blade_spin_area: Area2D = $IsoGroundContainer/BladeSpinArea
@onready var dash_hitbox_area: Area2D = $DashHitboxArea
@onready var charge_container: Node2D = $ChargeVisuals
@onready var facing_indicator: Node2D = $FacingIndicator

var bot_overlay: Control = null
var is_interacting: bool = false:
	set(val):
		is_interacting = val
		if val:
			change_state(State.STUNNED)
			velocity = Vector2.ZERO
			if is_instance_valid(movement) and movement.has_method("stop_movement_on_cast"):
				movement.stop_movement_on_cast()
		elif current_state == State.STUNNED:
			change_state(State.IDLE)

func change_state(new_state: State) -> bool:
	if current_state == new_state:
		return true

	# Executing state cannot be interrupted until finished
	if current_state == State.EXECUTING and new_state != State.IDLE:
		return false

	var old = current_state
	current_state = new_state
	state_changed.emit(old, new_state)
	return true

func is_busy() -> bool:
	return current_state in [State.ATTACKING, State.DASHING, State.PARRYING, State.EXECUTING, State.STUNNED] or is_interacting

func _ready() -> void:
	add_to_group("player")
	if basic_attack_area:
		basic_attack_area.monitoring = true
		basic_attack_area.visible = false
	if blade_spin_area:
		blade_spin_area.monitoring = true
		blade_spin_area.visible = false
	if dash_hitbox_area:
		dash_hitbox_area.monitoring = true
		dash_hitbox_area.visible = false

	if bot_controller == null:
		bot_controller = PlayerBotControllerScript.new()
		bot_controller.name = "PlayerBotController"
		add_child(bot_controller)

	call_deferred("_setup_bot_overlay")

	update_charge_visuals()

func _setup_bot_overlay() -> void:
	var scene = get_tree().current_scene
	if is_instance_valid(scene):
		var hud = scene.get_node_or_null("UI")
		if not hud:
			hud = scene
		bot_overlay = BotAnalyticsOverlayScript.new()
		hud.add_child(bot_overlay)
		if is_instance_valid(bot_controller):
			bot_controller.analytics_updated.connect(bot_overlay.update_analytics)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F4:
			if is_instance_valid(bot_controller):
				bot_controller.toggle_bot()
				get_viewport().set_input_as_handled()
				return

	if is_instance_valid(bot_controller) and bot_controller.is_bot_active:
		return

	if is_instance_valid(movement):
		movement.handle_unhandled_input(event)
	if is_instance_valid(combat):
		combat.handle_unhandled_input(event)
	if is_instance_valid(skills):
		skills.handle_unhandled_input(event)

func _process(delta: float) -> void:
	if is_instance_valid(movement):
		movement.process_movement(delta)
	if is_instance_valid(combat):
		combat.process_combat(delta)

func _physics_process(delta: float) -> void:
	if invincibility_timer > 0.0:
		invincibility_timer -= delta

	if is_instance_valid(skills):
		skills.physics_process_skills(delta)

	if is_instance_valid(combat):
		combat.physics_process_combat(delta)

	if is_instance_valid(movement):
		movement.physics_process_movement(delta)

func take_damage(amount: int, knockback_vector: Vector2 = Vector2.ZERO, attacker_source = null) -> bool:
	if current_state in [State.DASHING, State.EXECUTING] or invincibility_timer > 0.0:
		return false

	if current_state == State.PARRYING and is_instance_valid(combat) and combat.parry_window_timer > 0.0:
		combat.execute_perfect_parry(attacker_source)
		return false

	invincibility_timer = 0.4
	current_health -= amount

	if knockback_vector != Vector2.ZERO:
		velocity = knockback_vector
		move_and_slide()

	apply_hitstop(0.04)

	FloatingText.spawn(get_tree().current_scene, "-%d" % amount, global_position + Vector2(0, -22), FloatingText.TextType.CRIT)

	VFXLib.hit_flash(self)

	if current_health <= 0:
		player_died.emit()

	return true

func scaled_player_damage(base_damage: int) -> int:
	return maxi(1, int(round(float(base_damage) * attack_damage_multiplier)))

func apply_hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	var timer = get_tree().create_timer(duration * 0.05, true, false, true)
	await timer.timeout
	Engine.time_scale = 1.0

func update_charge_visuals() -> void:
	if not is_node_ready() or not charge_container:
		return
	var mark_cnt = skills.dagger_marks if is_instance_valid(skills) else 0
	var max_marks = skills.max_dagger_marks if is_instance_valid(skills) else 3
	for i in range(charge_container.get_child_count()):
		var pip = charge_container.get_child(i) as CanvasItem
		if pip:
			pip.visible = (i < mark_cnt)
			if mark_cnt >= max_marks and i < mark_cnt:
				pip.modulate = Color(1.0, 0.9, 0.3, 1.0)
			else:
				pip.modulate = Color(1.0, 1.0, 1.0, 1.0)

# Backward-compatibility helpers for orb / combo calls
func add_overclock_cell(ratio: float = 0.20) -> void:
	if is_instance_valid(skills):
		skills.add_overclock_cell(ratio)

func set_redline(active: bool) -> void:
	if is_instance_valid(combat):
		combat.update_combo_tier(5 if active else 0)

func update_combo_tier(count: int) -> void:
	if is_instance_valid(combat):
		combat.update_combo_tier(count)
