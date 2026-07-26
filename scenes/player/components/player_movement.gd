class_name PlayerMovement
extends Node

signal right_click_moved(target_position: Vector2)

@export var max_speed: float = 250.0
@export var move_arrival_threshold: float = 8.0
@export var movement_acceleration: float = 1200.0
@export var analog_deadzone: float = 0.15
@export var brake_distance: float = 40.0
@export var brake_force: float = 2.5

@onready var player: Player = owner as Player
@onready var move_marker: Node2D = owner.get_node("MoveTargetMarker") as Node2D
@onready var marker_ring: Line2D = move_marker.get_node("MarkerRing") as Line2D
@onready var crosshair: Line2D = move_marker.get_node("Crosshair") as Line2D

var target_move_position: Vector2 = Vector2.ZERO
var is_moving_to_target: bool = false
var analog_input_vector: Vector2 = Vector2.ZERO
var marker_tween: Tween = null

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player
	if is_instance_valid(move_marker):
		move_marker.top_level = true

func handle_unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_click"):
		set_move_target(player.get_global_mouse_position())

func process_movement(_delta: float) -> void:
	if not is_instance_valid(player):
		return

	if is_instance_valid(player.bot_controller) and player.bot_controller.is_bot_active:
		if is_instance_valid(move_marker):
			move_marker.visible = false
		return

	var is_busy = _is_player_busy()

	# Keep marker at world position (prevents camera-drag when player moves)
	if is_instance_valid(move_marker) and move_marker.visible:
		move_marker.global_position = target_move_position

	# Continuous Right-Click Hold to Move
	if Input.is_action_pressed("move_click") and not is_busy:
		var mouse_pos = player.get_global_mouse_position()
		# Only update target when cursor moves significantly to avoid spamming the marker animation
		if target_move_position.distance_squared_to(mouse_pos) > 16.0:
			set_move_target(mouse_pos)

	# Aim facing direction toward mouse position when not attacking or dashing
	if not is_busy:
		var mouse_pos = player.get_global_mouse_position()
		var facing_dir = (mouse_pos - player.global_position).normalized()
		if is_instance_valid(player.combat):
			player.combat.apply_facing_direction(facing_dir)

func physics_process_movement(delta: float) -> void:
	if not is_instance_valid(player):
		return

	if player.is_interacting:
		player.velocity = Vector2.ZERO
		is_moving_to_target = false
		player.move_and_slide()
		return

	if is_instance_valid(player.combat) and player.combat.parry_punish_timer > 0.0:
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		return

	if is_instance_valid(player.skills) and player.skills.is_dashing:
		player.move_and_slide()
		return

	if is_instance_valid(player.combat) and player.combat.is_attacking:
		return

	var speed_mult: float = 1.0
	if is_instance_valid(player.skills) and player.skills.is_overclock_active:
		speed_mult = 1.30
	elif is_instance_valid(player.combat) and player.combat.combo_tier >= 1:
		speed_mult = 1.15

	var move_spd = max_speed * speed_mult
	var accel = movement_acceleration * speed_mult

	if analog_input_vector.length() > analog_deadzone:
		is_moving_to_target = false
		var target_velocity = analog_input_vector.normalized() * move_spd
		player.velocity = player.velocity.move_toward(target_velocity, accel * delta)
	elif is_moving_to_target:
		var to_target = target_move_position - player.global_position
		var distance = to_target.length()
		if distance <= move_arrival_threshold:
			is_moving_to_target = false
			player.velocity = player.velocity.move_toward(Vector2.ZERO, accel * delta)
		else:
			var target_velocity = to_target.normalized() * move_spd
			var effective_accel = accel
			if distance < brake_distance:
				var speed_scale = distance / brake_distance
				target_velocity *= speed_scale
				effective_accel = lerp(accel * brake_force, accel, speed_scale)
			player.velocity = player.velocity.move_toward(target_velocity, effective_accel * delta)
	else:
		player.velocity = player.velocity.move_toward(Vector2.ZERO, accel * delta)

	player.move_and_slide()

func set_move_target(target_pos: Vector2) -> void:
	target_move_position = target_pos
	is_moving_to_target = true
	right_click_moved.emit(target_pos)

	if is_instance_valid(player) and is_instance_valid(player.bot_controller) and player.bot_controller.is_bot_active:
		if is_instance_valid(move_marker):
			move_marker.visible = false
		return

	# Animate the move target marker at the clicked position
	if is_instance_valid(move_marker):
		move_marker.global_position = target_pos
		move_marker.visible = true
		move_marker.modulate = Color(0.0, 0.95, 1.0, 1.0)
		# Animate child rings (parent scale stays isometric 2:1)
		if is_instance_valid(marker_ring):
			marker_ring.scale = Vector2(0.6, 0.6)
		if is_instance_valid(crosshair):
			crosshair.scale = Vector2(0.6, 0.6)

		if is_instance_valid(marker_tween) and marker_tween.is_running():
			marker_tween.kill()

		marker_tween = create_tween()
		marker_tween.set_parallel(true)
		if is_instance_valid(marker_ring):
			marker_tween.tween_property(marker_ring, "scale", Vector2(1.3, 1.3), 0.25)
		if is_instance_valid(crosshair):
			marker_tween.tween_property(crosshair, "scale", Vector2(1.3, 1.3), 0.25)
		marker_tween.tween_property(move_marker, "modulate:a", 0.0, 0.25)
		marker_tween.chain().tween_callback(func():
			if is_instance_valid(move_marker):
				move_marker.visible = false
		)

func stop_movement_on_cast() -> void:
	is_moving_to_target = false
	if is_instance_valid(player):
		target_move_position = player.global_position
		player.velocity = Vector2.ZERO

func _is_player_busy() -> bool:
	if not is_instance_valid(player):
		return false
	var interacting = player.is_interacting
	var dashing = player.skills.is_dashing if is_instance_valid(player.skills) else false
	var attacking = player.combat.is_attacking if is_instance_valid(player.combat) else false
	var parrying = player.combat.is_parrying if is_instance_valid(player.combat) else false
	return interacting or dashing or attacking or parrying
