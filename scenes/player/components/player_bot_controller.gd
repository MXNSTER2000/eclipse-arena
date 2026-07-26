class_name PlayerBotController
extends Node

signal bot_state_changed(active: bool)
signal analytics_updated(stats: Dictionary)

@onready var player: Player = owner as Player

@export var is_bot_active: bool = false:
	set(val):
		is_bot_active = val
		bot_state_changed.emit(is_bot_active)
		if not is_bot_active and is_instance_valid(player) and is_instance_valid(player.movement):
			player.movement.stop_movement_on_cast()

# Telemetry Metrics
var total_damage_dealt: float = 0.0
var total_damage_taken: float = 0.0
var total_kills: int = 0
var survival_time: float = 0.0
var parry_successes: int = 0

var parry_cooldown_timer: float = 0.0
var target_enemy: Node2D = null

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player

	# Listen for player health changes to track damage taken
	if is_instance_valid(player):
		player.health_changed.connect(_on_player_health_changed)

func toggle_bot() -> void:
	is_bot_active = not is_bot_active
	if is_bot_active:
		reset_analytics()
		FloatingText.spawn(player.get_tree().current_scene, "[BOT AUTOPLAY ON]", player.global_position + Vector2(0, -48), FloatingText.TextType.MARK_DASH)
	else:
		FloatingText.spawn(player.get_tree().current_scene, "[BOT AUTOPLAY OFF]", player.global_position + Vector2(0, -48), FloatingText.TextType.NORMAL)

func reset_analytics() -> void:
	total_damage_dealt = 0.0
	total_damage_taken = 0.0
	total_kills = 0
	survival_time = 0.0
	parry_successes = 0

func record_damage_dealt(amount: float) -> void:
	if is_bot_active:
		total_damage_dealt += amount

func record_enemy_killed() -> void:
	if is_bot_active:
		total_kills += 1

func record_parry_success() -> void:
	if is_bot_active:
		parry_successes += 1

func _on_player_health_changed(_current: int, _max_val: int) -> void:
	pass

func _physics_process(delta: float) -> void:
	if not is_bot_active or not is_instance_valid(player):
		return

	survival_time += delta

	if parry_cooldown_timer > 0.0:
		parry_cooldown_timer -= delta

	# Emit live stats dictionary for UI
	var dps = total_damage_dealt / maxf(1.0, survival_time)
	analytics_updated.emit({
		"active": is_bot_active,
		"dps": dps,
		"damage_dealt": total_damage_dealt,
		"damage_taken": total_damage_taken,
		"kills": total_kills,
		"survival_time": survival_time,
		"parry_successes": parry_successes
	})

	_process_bot_ai(delta)

func _process_bot_ai(_delta: float) -> void:
	if not is_instance_valid(player):
		return

	# 1. PARRY REACTION CHECK
	var enemies = get_tree().get_nodes_in_group("enemies")
	var telegraphed_enemy: Node2D = null

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D:
			var e_pos = enemy.global_position
			if player.global_position.distance_to(e_pos) <= 160.0:
				var state_val = enemy.get("current_state")
				# State.TELEGRAPHING is typically enum value 1
				if state_val == 1 or (enemy.has_method("is_telegraphing") and enemy.is_telegraphing()):
					telegraphed_enemy = enemy
					break

	if is_instance_valid(telegraphed_enemy) and parry_cooldown_timer <= 0.0:
		if is_instance_valid(player.combat) and not player.combat.is_parrying:
			var facing = (telegraphed_enemy.global_position - player.global_position).normalized()
			player.combat.apply_facing_direction(facing)
			player.combat.perform_parry()
			parry_cooldown_timer = 0.8
			return

	# 2. CHECK NEARBY ORBS IF LOW HEALTH OR CONVENIENT
	var target_orb: Node2D = _find_closest_orb()
	if is_instance_valid(target_orb) and (player.current_health < player.max_health * 0.7 or enemies.size() == 0):
		player.movement.set_move_target(target_orb.global_position)
		return

	# 3. COMBAT TARGET SELECTION
	target_enemy = _find_closest_enemy(enemies)
	if not is_instance_valid(target_enemy):
		return

	var enemy_pos = target_enemy.global_position
	var to_enemy = enemy_pos - player.global_position
	var dist = to_enemy.length()
	var dir = to_enemy.normalized()

	# Aim facing direction
	if is_instance_valid(player.combat):
		player.combat.apply_facing_direction(dir)

	# 4. SKILL & ULTIMATE EXECUTION
	# Overclock (Ultimate) when ready
	if is_instance_valid(player.skills):
		if player.skills.overclock_gauge >= 1.0 and not player.skills.is_overclock_active:
			player.skills.perform_ultimate()

		# Blade Spin (Ripper Spin) when 2+ enemies are in range or surrounded
		var nearby_count = _count_enemies_in_range(enemies, 130.0)
		if nearby_count >= 2 and player.skills.blade_spin_cooldown_timer <= 0.0:
			player.skills.perform_blade_spin()

		# Gap-closer Dash when far away
		if dist > 350.0 and player.skills.current_dash_charges >= 2 and not player.skills.is_dashing:
			player.skills.start_dash()

	# 5. MOVEMENT & BASIC ATTACK
	if dist <= 75.0:
		# In melee attack range
		if is_instance_valid(player.combat) and not player.combat.is_attacking:
			player.combat.perform_basic_attack()

		# Micro-kiting if enemy is about to strike and parry on CD
		if is_instance_valid(player.skills) and player.skills.current_dash_charges >= 1 and randf() < 0.08:
			player.skills.start_dash()
	else:
		# Approach target enemy
		player.movement.set_move_target(enemy_pos)

func _find_closest_enemy(enemies: Array) -> Node2D:
	var closest: Node2D = null
	var min_dist: float = 999999.0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D and enemy.visible:
			var d = player.global_position.distance_to(enemy.global_position)
			if d < min_dist:
				min_dist = d
				closest = enemy
	return closest

func _find_closest_orb() -> Node2D:
	var orbs = get_tree().get_nodes_in_group("cyber_orbs")
	var closest: Node2D = null
	var min_dist: float = 999999.0
	for orb in orbs:
		if is_instance_valid(orb) and orb is Node2D and orb.visible:
			var d = player.global_position.distance_to(orb.global_position)
			if d < min_dist:
				min_dist = d
				closest = orb
	return closest

func _count_enemies_in_range(enemies: Array, range_radius: float) -> int:
	var count = 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D and enemy.visible:
			if player.global_position.distance_to(enemy.global_position) <= range_radius:
				count += 1
	return count
