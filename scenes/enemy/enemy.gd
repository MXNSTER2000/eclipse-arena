class_name Enemy
extends CharacterBody2D

## Emitted when the enemy health reaches zero and dies.
signal died(enemy_instance: Enemy)

@export var health: int = 2
@export var speed: float = 130.0
@export var attack_damage: int = 5
@export var attack_cooldown: float = 0.8
@export var attack_range: float = 48.0
@export var knockback_force: float = 380.0

enum State { CHASING, TELEGRAPHING, ATTACKING, RECOVERING, KNOCKBACK }
var current_state: State = State.CHASING

var target_player: Node2D = null
var state_timer: float = 0.0
var attack_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO

@onready var telegraph_indicator: Polygon2D = get_node_or_null("IsoGroundContainer/TelegraphIndicator")
@onready var visual_swipe: Polygon2D = get_node_or_null("IsoGroundContainer/VisualSwipe")
@onready var visual_capsule: Polygon2D = get_node_or_null("VisualCapsule")

func _ready() -> void:
	add_to_group("enemies")
	if telegraph_indicator:
		telegraph_indicator.visible = false
	if visual_swipe:
		visual_swipe.visible = false

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]

	match current_state:
		State.CHASING:
			_process_chasing(delta)
		State.TELEGRAPHING:
			_process_telegraphing(delta)
		State.ATTACKING:
			_process_attacking(delta)
		State.RECOVERING:
			_process_recovering(delta)
		State.KNOCKBACK:
			_process_knockback(delta)

func _process_chasing(_delta: float) -> void:
	if not is_instance_valid(target_player):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var dist = global_position.distance_to(target_player.global_position)
	if dist <= attack_range:
		_start_telegraph()
		return

	var direction: Vector2 = (target_player.global_position - global_position).normalized()
	var default_map = get_world_2d().navigation_map
	if default_map.is_valid():
		var nav_path = NavigationServer2D.map_get_path(default_map, global_position, target_player.global_position, true)
		if nav_path.size() > 1:
			direction = (nav_path[1] - global_position).normalized()

	velocity = direction * speed
	move_and_slide()

func _start_telegraph() -> void:
	current_state = State.TELEGRAPHING
	state_timer = 0.2 # 0.2s wind-up telegraph
	velocity = Vector2.ZERO

	if is_instance_valid(target_player):
		var facing_angle = (target_player.global_position - global_position).angle()
		if telegraph_indicator:
			telegraph_indicator.rotation = facing_angle
			telegraph_indicator.visible = true
			telegraph_indicator.modulate = Color(1.0, 1.0, 1.0, 0.4)

	# Telegraph visual flash
	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(2.5, 0.4, 0.4, 1.0), 0.1)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.1)

func _process_telegraphing(delta: float) -> void:
	state_timer -= delta
	if telegraph_indicator and is_instance_valid(target_player):
		var facing_angle = (target_player.global_position - global_position).angle()
		telegraph_indicator.rotation = facing_angle
		telegraph_indicator.modulate.a = 0.4 + (1.0 - (state_timer / 0.2)) * 0.5

	if state_timer <= 0.0:
		_execute_attack_swipe()

func _execute_attack_swipe() -> void:
	current_state = State.ATTACKING
	state_timer = 0.12

	if telegraph_indicator:
		telegraph_indicator.visible = false

	var attack_dir = Vector2.RIGHT
	if is_instance_valid(target_player):
		attack_dir = (target_player.global_position - global_position).normalized()
		if visual_swipe:
			visual_swipe.rotation = attack_dir.angle()
			visual_swipe.visible = true
			visual_swipe.modulate = Color(1.0, 0.25, 0.1, 0.95)

	# Deal impact damage + knockback to Player
	if is_instance_valid(target_player):
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= attack_range + 18.0:
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage, attack_dir * knockback_force)

func _process_attacking(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		if visual_swipe:
			visual_swipe.visible = false
		current_state = State.RECOVERING
		state_timer = attack_cooldown

func _process_recovering(delta: float) -> void:
	state_timer -= delta
	velocity = velocity.move_toward(Vector2.ZERO, speed * 5.0 * delta)
	move_and_slide()

	if state_timer <= 0.0:
		current_state = State.CHASING

func _process_knockback(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, speed * 12.0 * delta)
	move_and_slide()

	if knockback_velocity.length_squared() < 100.0:
		current_state = State.CHASING

## Applies damage and optional knockback impulse to the enemy.
func take_damage(amount: int, is_crit: bool = false, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	health -= amount

	if knockback_dir.length_squared() > 0.01:
		current_state = State.KNOCKBACK
		knockback_velocity = knockback_dir.normalized() * 320.0

	# Spawn Floating Combat Text
	var text_color = Color(1.0, 0.3, 0.15) if is_crit else Color(1.0, 0.85, 0.25)
	var text_str = "CRIT %d!" % amount if is_crit else "%d" % amount
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -18), text_str, text_color, is_crit)

	# Visual hit flash
	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(2.5, 0.3, 0.3, 1.0), 0.05)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.05)

	if health <= 0:
		died.emit(self)
		queue_free()
		return true

	return false

## Applies stun and optional scatter impulse to the enemy.
func apply_stun(duration: float = 0.5, scatter_impulse: Vector2 = Vector2.ZERO) -> void:
	current_state = State.KNOCKBACK
	if scatter_impulse.length_squared() > 0.01:
		knockback_velocity = scatter_impulse
	state_timer = duration
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -18), "STUNNED!", Color(0.9, 0.9, 0.2), false)
	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(0.6, 0.6, 0.6, 1.0), 0.08)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.08)
