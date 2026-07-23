class_name SwarmEnemy
extends Enemy

## Phase offset for sine-wave weaving movement, randomized per instance.
var _phase_offset: float = 0.0

func _ready() -> void:
	health = 1
	speed = randf_range(185.0, 215.0)
	attack_damage = 2
	attack_cooldown = 0.6
	
	_phase_offset = randf() * TAU
	
	super()

func _physics_process(delta: float) -> void:
	if attack_timer > 0.0:
		attack_timer -= delta

	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]
	
	if is_instance_valid(target_player):
		var direction: Vector2 = (target_player.global_position - global_position).normalized()
		# Perpendicular sine-wave weaving for organic swarm movement
		var perp: Vector2 = Vector2(-direction.y, direction.x)
		var weave_amount = sin((Time.get_ticks_msec() / 1000.0) * 8.0 + _phase_offset) * 80.0
		
		velocity = direction * speed + perp * weave_amount
		move_and_slide()
		
		# Contact attack logic against Player (smaller contact range for smaller enemy)
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= 24.0 and attack_timer <= 0.0:
			attack_timer = attack_cooldown
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage)
