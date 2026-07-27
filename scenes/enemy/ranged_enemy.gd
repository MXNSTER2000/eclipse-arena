class_name RangedEnemy
extends Enemy

@export var preferred_range: float = 250.0
@export var min_range: float = 150.0
@export var fire_rate: float = 1.5
@export var projectile_scene: PackedScene = preload("res://scenes/enemy/projectile/enemy_projectile.tscn")

var _fire_timer: float = 0.0

func _ready() -> void:
	# Override base stats
	health = 20
	speed = 120
	attack_damage = 4
	super._ready()
	_sfx_generators["shoot"] = func(): return ToneGen.sweep(0.12, 800.0, 400.0)

func _physics_process(delta: float) -> void:
	if health <= 0:
		return
		
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]
			
	if not is_instance_valid(target_player):
		return
	
	_handle_attack_timer(delta)
	_handle_fire_timer(delta)
	_handle_movement(delta)

func _handle_attack_timer(delta: float) -> void:
	if attack_timer > 0:
		attack_timer -= delta

func _handle_fire_timer(delta: float) -> void:
	_fire_timer -= delta
	if _fire_timer <= 0:
		var distance = global_position.distance_to(target_player.global_position)
		if distance <= 400.0:
			_fire_projectile()
			_fire_timer = fire_rate

func _fire_projectile() -> void:
	_play_sfx("shoot")
	if projectile_scene:
		var proj = projectile_scene.instantiate()
		proj.global_position = global_position
		proj.direction = global_position.direction_to(target_player.global_position)
		get_tree().current_scene.add_child(proj)

func _handle_movement(_delta: float) -> void:
	var distance = global_position.distance_to(target_player.global_position)
	var dir = global_position.direction_to(target_player.global_position)
	
	if distance > preferred_range:
		# Move towards player
		velocity = dir * speed
	elif distance < min_range:
		# Move away from player
		velocity = -dir * speed
	else:
		# Stop and face player
		velocity = Vector2.ZERO
		
	move_and_slide()

# Disable contact damage from base Enemy class if it was implemented via Area2D or similar
func _on_hurtbox_body_entered(_body: Node2D) -> void:
	pass

func _on_hurtbox_body_exited(_body: Node2D) -> void:
	pass
