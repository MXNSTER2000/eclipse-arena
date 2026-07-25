class_name PlayerMovement
extends Node

signal right_click_moved(target_position: Vector2)

@export var max_speed: float = 250.0
@export var move_arrival_threshold: float = 8.0

@onready var player: Player = owner as Player

var target_move_position: Vector2 = Vector2.ZERO
var is_moving_to_target: bool = false
var analog_input_vector: Vector2 = Vector2.ZERO

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player

func handle_unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_click"):
		set_move_target(player.get_global_mouse_position())

func process_movement(_delta: float) -> void:
	if not is_instance_valid(player):
		return

	# Continuous Right-Click Hold to Move
	if Input.is_action_pressed("move_click") and not _is_player_busy():
		set_move_target(player.get_global_mouse_position())

	# Aim facing direction toward mouse position when not attacking or dashing
	if not _is_player_busy():
		var mouse_pos = player.get_global_mouse_position()
		var facing_dir = (mouse_pos - player.global_position).normalized()
		if is_instance_valid(player.combat):
			player.combat.apply_facing_direction(facing_dir)

func physics_process_movement(delta: float) -> void:
	if not is_instance_valid(player):
		return

	if is_instance_valid(player.combat) and player.combat.parry_punish_timer > 0.0:
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		return

	if is_instance_valid(player.skills) and player.skills.is_dashing:
		return

	if is_instance_valid(player.combat) and player.combat.is_attacking:
		return

	var speed_mult: float = 1.0
	if is_instance_valid(player.skills) and player.skills.is_overclock_active:
		speed_mult = 1.30
	elif is_instance_valid(player.combat) and player.combat.combo_tier >= 1:
		speed_mult = 1.15

	var move_spd = max_speed * speed_mult

	if analog_input_vector != Vector2.ZERO:
		is_moving_to_target = false
		player.velocity = analog_input_vector.normalized() * move_spd
	elif is_moving_to_target:
		var to_target = target_move_position - player.global_position
		if to_target.length() <= move_arrival_threshold:
			is_moving_to_target = false
			player.velocity = Vector2.ZERO
		else:
			player.velocity = to_target.normalized() * move_spd
	else:
		player.velocity = player.velocity.move_toward(Vector2.ZERO, move_spd * 10.0 * delta)

	player.move_and_slide()

func set_move_target(target_pos: Vector2) -> void:
	target_move_position = target_pos
	is_moving_to_target = true
	right_click_moved.emit(target_pos)

func stop_movement_on_cast() -> void:
	is_moving_to_target = false
	if is_instance_valid(player):
		target_move_position = player.global_position
		player.velocity = Vector2.ZERO

func _is_player_busy() -> bool:
	if not is_instance_valid(player):
		return false
	var dashing = player.skills.is_dashing if is_instance_valid(player.skills) else false
	var attacking = player.combat.is_attacking if is_instance_valid(player.combat) else false
	var parrying = player.combat.is_parrying if is_instance_valid(player.combat) else false
	return dashing or attacking or parrying
