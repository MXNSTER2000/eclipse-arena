class_name Player
extends CharacterBody2D

## Emitted whenever cyber_charge amount updates.
signal cyber_charge_changed(current_charge: int, max_charge: int)
## Emitted every frame while dash skill is on cooldown.
signal dash_cooldown_updated(current_cooldown: float, max_cooldown: float)
## Emitted when player right-clicks to move (target position).
signal right_click_moved(target_position: Vector2)

@export var max_speed: float = 250.0
@export var dash_speed: float = 850.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.4

@export var max_cyber_charge: int = 3
@export var cyber_charge: int = 0:
	set(val):
		cyber_charge = clampi(val, 0, max_cyber_charge)
		cyber_charge_changed.emit(cyber_charge, max_cyber_charge)
		_update_charge_visuals()

@onready var basic_attack_area: Area2D = $BasicAttackArea
@onready var dash_hitbox_area: Area2D = $DashHitboxArea
@onready var charge_container: Node2D = $ChargeVisuals
@onready var facing_indicator: Node2D = $FacingIndicator

var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var is_powered_dash: bool = false
var dash_enemies_hit: Array[Enemy] = []
var attack_tween: Tween = null

# Click to Move variables
var target_move_position: Vector2 = Vector2.ZERO
var is_moving_to_target: bool = false
var move_arrival_threshold: float = 8.0

func _ready() -> void:
	add_to_group("player")
	basic_attack_area.monitoring = true
	dash_hitbox_area.monitoring = true
	basic_attack_area.visible = false
	dash_hitbox_area.visible = false
	_update_charge_visuals()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("basic_attack"):
		if not is_dashing:
			_perform_basic_attack()
	elif event.is_action_pressed("dash"):
		if not is_dashing and dash_cooldown_timer <= 0.0:
			_start_dash()
	elif event.is_action_pressed("skill_nova"):
		if not is_dashing and cyber_charge >= 3:
			_perform_soul_nova()
	elif event.is_action_pressed("move_click"):
		_set_move_target(get_global_mouse_position())

func _process(_delta: float) -> void:
	# Continuous Right-Click Hold to Move
	if Input.is_action_pressed("move_click") and not is_dashing:
		_set_move_target(get_global_mouse_position())

	# Aim attack arc and facing indicator toward mouse position
	var mouse_pos = get_global_mouse_position()
	var facing_dir = (mouse_pos - global_position).normalized()
	if facing_dir.length_squared() > 0.01:
		var angle = facing_dir.angle()
		basic_attack_area.rotation = angle
		if facing_indicator:
			facing_indicator.rotation = angle

func _physics_process(delta: float) -> void:
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta
		dash_cooldown_updated.emit(dash_cooldown_timer, dash_cooldown)
	else:
		dash_cooldown_updated.emit(0.0, dash_cooldown)

	if is_dashing:
		_process_dash(delta)
		return

	_handle_movement()

func _set_move_target(target_pos: Vector2) -> void:
	target_move_position = target_pos
	is_moving_to_target = true
	right_click_moved.emit(target_pos)

func _handle_movement() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if input_dir != Vector2.ZERO:
		# Keyboard WASD overrides click-to-move
		is_moving_to_target = false
		velocity = input_dir.normalized() * max_speed
	elif is_moving_to_target:
		# Click-to-Move navigation towards target mouse position
		var to_target = target_move_position - global_position
		if to_target.length() <= move_arrival_threshold:
			is_moving_to_target = false
			velocity = Vector2.ZERO
		else:
			velocity = to_target.normalized() * max_speed
	else:
		velocity = velocity.move_toward(Vector2.ZERO, max_speed * 10.0 * get_physics_process_delta_time())

	move_and_slide()

func _perform_basic_attack() -> void:
	var hit_any_enemy: bool = false
	var bodies = basic_attack_area.get_overlapping_bodies()
	
	# Direct physics space query fallback for instant 90° arc detection
	var col_poly = basic_attack_area.get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
	if col_poly and col_poly.polygon.size() > 0:
		var query = PhysicsShapeQueryParameters2D.new()
		var poly_shape = ConvexPolygonShape2D.new()
		poly_shape.points = col_poly.polygon
		query.shape = poly_shape
		query.transform = col_poly.global_transform
		query.collision_mask = basic_attack_area.collision_mask
		query.collide_with_bodies = true
		query.collide_with_areas = false
		
		var results = get_world_2d().direct_space_state.intersect_shape(query)
		for res in results:
			var collider = res.get("collider")
			if collider and not bodies.has(collider):
				bodies.append(collider)

	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			body.take_damage(1)
			hit_any_enemy = true

	if hit_any_enemy:
		cyber_charge += 1

	# 90° AOE Cleave feedback visual flash
	basic_attack_area.visible = true
	basic_attack_area.modulate = Color(1.0, 0.35, 0.08, 0.95)
	
	if attack_tween and attack_tween.is_running():
		attack_tween.kill()
		
	attack_tween = create_tween()
	attack_tween.tween_property(basic_attack_area, "modulate:a", 0.0, 0.14)
	attack_tween.tween_callback(func():
		basic_attack_area.visible = false
	)

func _start_dash() -> void:
	var mouse_pos = get_global_mouse_position()
	var move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if move_input != Vector2.ZERO:
		dash_direction = move_input.normalized()
	else:
		dash_direction = (mouse_pos - global_position).normalized()
		if dash_direction == Vector2.ZERO:
			dash_direction = Vector2.RIGHT

	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	dash_enemies_hit.clear()

	if cyber_charge > 0:
		cyber_charge -= 1
		is_powered_dash = true
		dash_hitbox_area.rotation = dash_direction.angle()
		dash_hitbox_area.visible = true
	else:
		is_powered_dash = false
		dash_hitbox_area.visible = false

func _perform_soul_nova() -> void:
	cyber_charge = 0
	_apply_hitstop(0.08)
	
	# Blast all enemies within 250px 360° Nova radius
	var query = PhysicsShapeQueryParameters2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 250.0
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 2
	
	var results = get_world_2d().direct_space_state.intersect_shape(query)
	for res in results:
		var collider = res.get("collider")
		if collider is Enemy or (collider.is_in_group("enemies") and collider.has_method("take_damage")):
			collider.take_damage(3)

func _process_dash(delta: float) -> void:
	dash_timer -= delta
	velocity = dash_direction * dash_speed
	move_and_slide()

	if is_powered_dash:
		_check_dash_collisions()

	if dash_timer <= 0.0:
		_end_dash()

func _check_dash_collisions() -> void:
	var kill_occurred: bool = false
	var bodies = dash_hitbox_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy and not dash_enemies_hit.has(body):
			dash_enemies_hit.append(body)
			var killed = body.take_damage(2)
			if killed:
				kill_occurred = true

	if kill_occurred:
		# CHAIN RESET MECHANIC: Instantly reset dash cooldown
		dash_cooldown_timer = 0.0
		_apply_hitstop(0.05)

func _end_dash() -> void:
	is_dashing = false
	dash_hitbox_area.visible = false

func _apply_hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	var timer = get_tree().create_timer(duration * 0.05, true, false, true)
	await timer.timeout
	Engine.time_scale = 1.0

func _update_charge_visuals() -> void:
	if not is_node_ready() or not charge_container:
		return
	for i in range(charge_container.get_child_count()):
		var pip = charge_container.get_child(i) as CanvasItem
		if pip:
			pip.visible = (i < cyber_charge)
