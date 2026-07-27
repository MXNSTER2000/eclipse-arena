class_name SwarmEnemy
extends Enemy

## Phase offset for sine-wave weaving movement, randomized per instance.
var _phase_offset: float = 0.0

func _ready() -> void:
	health = 2
	speed = randf_range(185.0, 215.0)
	attack_damage = 2
	attack_cooldown = 0.6
	
	_phase_offset = randf() * TAU
	
	super()
	_sfx_generators["swarm_hit"] = func(): return ToneGen.sine_wave(0.04, 600.0)
	_sfx_generators["swarm_death"] = func(): return ToneGen.sweep(0.12, 800.0, 200.0)

func _physics_process(delta: float) -> void:
	if attack_timer > 0.0:
		attack_timer -= delta

	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]
	
	if is_instance_valid(target_player):
		var direction: Vector2 = (target_player.global_position - global_position).normalized()
		var perp: Vector2 = Vector2(-direction.y, direction.x)
		var weave_amount = sin((Time.get_ticks_msec() / 1000.0) * 8.0 + _phase_offset) * 80.0
		
		velocity = direction * speed + perp * weave_amount
		move_and_slide()
		
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= 24.0 and attack_timer <= 0.0:
			attack_timer = attack_cooldown
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage)

func take_damage(amount: int, is_crit: bool = false, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	health -= amount
	_play_sfx("swarm_hit")

	if knockback_dir.length_squared() > 0.01:
		current_state = State.KNOCKBACK
		knockback_velocity = knockback_dir.normalized() * 320.0

	# Filter out non-crit swarm damage floating text to keep combat visuals clean
	if is_crit or health <= 0:
		var text_str = "CRIT %d!" % amount if is_crit else "%d" % amount
		var text_type = FloatingText.TextType.CRIT if is_crit else FloatingText.TextType.NORMAL
		FloatingText.spawn(get_tree().current_scene, text_str, global_position + Vector2(0, -18), text_type)

	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(2.5, 0.3, 0.3, 1.0), 0.05)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.05)

	if health <= 0:
		_play_sfx("swarm_death")
		died.emit(self)
		queue_free()
		return true

	return false
