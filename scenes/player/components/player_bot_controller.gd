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

@export_range(0.0, 0.5, 0.01) var reaction_delay_min: float = 0.08
@export_range(0.0, 0.5, 0.01) var reaction_delay_max: float = 0.25
@export_range(0.0, 1.0, 0.05) var target_switch_chance: float = 0.15
@export_range(0.0, 1.0, 0.05) var skill_variety_chance: float = 0.30

var total_damage_dealt: float = 0.0
var total_damage_taken: float = 0.0
var total_kills: int = 0
var survival_time: float = 0.0
var parry_successes: int = 0
var executions: int = 0
var breach_uses: int = 0
var blade_spin_uses: int = 0
var shuriken_uses: int = 0
var overclock_uses: int = 0
var dash_uses: int = 0
var max_combo: int = 0
var momentum_slash_uses: int = 0

var _reaction_timer: float = 0.0
var _target_enemy: Node2D = null
var _move_noise_offset: float = 0.0
var _panic_mode: bool = false
var _current_combo: int = 0

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player
	if is_instance_valid(player):
		player.health_changed.connect(_on_player_health_changed)
	_move_noise_offset = randf() * TAU

func toggle_bot() -> void:
	is_bot_active = not is_bot_active
	if is_bot_active:
		reset_analytics()
		var tree = player.get_tree()
		if tree:
			FloatingText.spawn(tree.current_scene, "[BOT AUTOPLAY ON]", player.global_position + Vector2(0, -48), FloatingText.TextType.MARK_DASH)
	else:
		var tree = player.get_tree()
		if tree:
			FloatingText.spawn(tree.current_scene, "[BOT AUTOPLAY OFF]", player.global_position + Vector2(0, -48), FloatingText.TextType.NORMAL)

func reset_analytics() -> void:
	total_damage_dealt = 0.0
	total_damage_taken = 0.0
	total_kills = 0
	survival_time = 0.0
	parry_successes = 0
	executions = 0
	breach_uses = 0
	blade_spin_uses = 0
	shuriken_uses = 0
	overclock_uses = 0
	dash_uses = 0
	max_combo = 0
	momentum_slash_uses = 0
	_panic_mode = false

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
	_panic_mode = player.current_health <= int(player.max_health * 0.25)

	var combat = player.combat
	if is_instance_valid(combat):
		_current_combo = combat.combo_count
		max_combo = maxi(max_combo, combat.combo_count)

	_emit_analytics()
	_process_movement(delta)
	_process_actions(delta)

func _emit_analytics() -> void:
	if not analytics_updated.get_connections().is_empty():
		var dps = total_damage_dealt / maxf(1.0, survival_time)
		analytics_updated.emit({
			"active": is_bot_active,
			"dps": dps,
			"damage_dealt": total_damage_dealt,
			"damage_taken": total_damage_taken,
			"kills": total_kills,
			"survival_time": survival_time,
			"parry_successes": parry_successes,
			"executions": executions,
			"breach_uses": breach_uses,
			"blade_spin_uses": blade_spin_uses,
			"shuriken_uses": shuriken_uses,
			"overclock_uses": overclock_uses,
			"dash_uses": dash_uses,
			"max_combo": max_combo,
			"momentum_slash_uses": momentum_slash_uses,
		})

func _process_movement(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.movement):
		return
	if not is_instance_valid(player.skills):
		return

	var skills = player.skills

	if skills.is_dashing:
		if is_instance_valid(_target_enemy) and player.global_position.distance_to(_target_enemy.global_position) <= 65.0:
			if is_instance_valid(player.skills):
				momentum_slash_uses += 1
				player.skills.try_momentum_slash()
		return

	var enemies = get_tree().get_nodes_in_group("enemies")
	_target_enemy = _find_closest_enemy(enemies)

	if _panic_mode:
		if is_instance_valid(_target_enemy):
			var away_dir = (player.global_position - _target_enemy.global_position).normalized()
			player.movement.set_move_target(player.global_position + away_dir * 150.0)
		return

	if _should_collect_orb():
		var orb_target = _best_orb_position()
		if orb_target != Vector2.ZERO:
			player.movement.set_move_target(orb_target)
			return

	if is_instance_valid(_target_enemy):
		var noisy = _noisy_target_pos(_target_enemy.global_position)
		player.movement.set_move_target(noisy)
		var dir = (_target_enemy.global_position - player.global_position).normalized()
		if is_instance_valid(player.combat):
			player.combat.apply_facing_direction(dir)

func _process_actions(delta: float) -> void:
	if not is_instance_valid(player):
		return

	_reaction_timer -= delta
	if _reaction_timer > 0.0:
		return

	var combat = player.combat
	var skills = player.skills
	if not is_instance_valid(combat) or not is_instance_valid(skills):
		return

	if combat.is_parrying or combat.is_attacking:
		_reaction_timer = 0.05
		return
	if skills.is_dashing:
		_reaction_timer = 0.05
		return

	var enemies = get_tree().get_nodes_in_group("enemies")

	var action = _decide_offensive(enemies, combat, skills)
	if action.is_valid:
		_reaction_timer = _human_delay()
		action.execute.call()

func _decide_offensive(enemies: Array, combat, skills) -> Dictionary:
	if not is_instance_valid(_target_enemy):
		return _no_action()

	if skills.is_overclock_active:
		return _decide_overclock_rotation(enemies, combat, skills)

	var dist = player.global_position.distance_to(_target_enemy.global_position)

	# 1. Parry telegraphing threat
	var threat = _find_telegraphing_threat(enemies)
	if is_instance_valid(threat):
		return _action(func():
			combat.apply_facing_direction((threat.global_position - player.global_position).normalized())
			combat.perform_parry())

	# 2. Execution
	var exec_target = _find_executable_enemy(enemies)
	if is_instance_valid(exec_target):
		return _action(func():
			combat.apply_facing_direction((exec_target.global_position - player.global_position).normalized())
			executions += 1
			combat.perform_execution(exec_target))

	# 3. Overclock
	if skills.overclock_gauge >= 1.0:
		return _action(func():
			overclock_uses += 1
			skills.perform_ultimate())

	# 4. Breach
	if skills.dagger_marks > 0 and dist <= skills.enhanced_dash_target_range:
		return _action(func():
			breach_uses += 1
			skills.execute_breach(_target_enemy))

	# 5. Shuriken at range
	if dist > 150.0 and skills.shuriken_cooldown_timer <= 0.0:
		if _variety_check():
			return _action(func():
				shuriken_uses += 1
				skills.perform_eclipse_shuriken())

	# 6. Blade Spin when grouped
	var nearby = _count_enemies_in_range(enemies, 130.0)
	if nearby >= 2 and skills.blade_spin_cooldown_timer <= 0.0:
		return _action(func():
			blade_spin_uses += 1
			skills.perform_blade_spin())

	# 7. Dash to close gap
	if dist > 180.0 and skills.current_dash_charges >= 2:
		var enemy_dir = (_target_enemy.global_position - player.global_position).normalized()
		return _action(func():
			dash_uses += 1
			combat.apply_facing_direction(enemy_dir)
			skills.start_dash())

	# 8. Basic attack
	if dist <= 75.0 and not combat.is_attacking:
		return _action(func():
			combat.perform_basic_attack())

	return _no_action()

func _decide_overclock_rotation(enemies: Array, combat, skills) -> Dictionary:
	if not is_instance_valid(_target_enemy):
		return _no_action()
	var dist = player.global_position.distance_to(_target_enemy.global_position)

	# Breach spam during Overclock
	if skills.dagger_marks > 0 and dist <= skills.enhanced_dash_target_range:
		return _action(func():
			breach_uses += 1
			skills.execute_breach(_target_enemy))

	# Shuriken during Overclock
	if dist > 100.0 and skills.shuriken_cooldown_timer <= 0.0:
		return _action(func():
			shuriken_uses += 1
			skills.perform_eclipse_shuriken())

	# Aggressive Blade Spin
	var nearby = _count_enemies_in_range(enemies, 130.0)
	if nearby >= 1 and skills.blade_spin_cooldown_timer <= 0.0:
		return _action(func():
			blade_spin_uses += 1
			skills.perform_blade_spin())

	# Approach and attack
	if dist <= 75.0 and not combat.is_attacking:
		return _action(func():
			combat.perform_basic_attack())

	if dist > 100.0 and skills.current_dash_charges >= 1:
		return _action(func():
			dash_uses += 1
			skills.start_dash())

	return _no_action()

func _human_delay() -> float:
	if reaction_delay_max <= reaction_delay_min:
		return reaction_delay_min
	return randf_range(reaction_delay_min, reaction_delay_max)

func _variety_check() -> bool:
	return skill_variety_chance <= 0.0 or randf() >= skill_variety_chance

func _noisy_target_pos(base: Vector2) -> Vector2:
	var t = Time.get_ticks_msec() / 1000.0
	var dx = sin(t * 3.0 + _move_noise_offset) * 20.0
	var dy = cos(t * 2.5 + _move_noise_offset * 1.3) * 15.0
	return base + Vector2(dx, dy)

func _find_telegraphing_threat(enemies: Array) -> Node2D:
	var closest: Node2D = null
	var min_dist = 160.0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D:
			var dist = player.global_position.distance_to(enemy.global_position)
			if dist <= min_dist:
				if _is_telegraphing(enemy):
					min_dist = dist
					closest = enemy
	return closest

func _is_telegraphing(enemy: Node2D) -> bool:
	if enemy.has_method("is_telegraphing") and enemy.is_telegraphing():
		return true
	var state = enemy.get("current_state")
	if state != null and typeof(state) == TYPE_INT and state == 1:
		return true
	return false

func _find_executable_enemy(_enemies: Array = []) -> Node2D:
	if is_instance_valid(player.combat) and player.combat.has_method("find_executable_enemy_in_range"):
		return player.combat.find_executable_enemy_in_range(120.0)
	return null

func _should_collect_orb() -> bool:
	if _panic_mode:
		return true
	var low_hp = player.current_health < player.max_health * 0.6
	var low_gauge = false
	if is_instance_valid(player.skills):
		low_gauge = player.skills.overclock_gauge < 0.3
	return low_hp or low_gauge

func _best_orb_position() -> Vector2:
	var orbs = get_tree().get_nodes_in_group("cyber_orbs")
	if orbs.is_empty():
		return Vector2.ZERO

	var best_orb: Node2D = null
	var best_score = -999.0

	for orb in orbs:
		if not is_instance_valid(orb) or not orb.visible:
			continue
		var dist = player.global_position.distance_to(orb.global_position)
		var score = -dist
		var orb_type = orb.get("type")
		if orb_type != null:
			var is_health = int(orb_type) == 0
			if is_health and player.current_health < player.max_health * 0.6:
				score += 500.0
			elif not is_health and is_instance_valid(player.skills) and player.skills.overclock_gauge < 0.5:
				score += 400.0
		if score > best_score:
			best_score = score
			best_orb = orb

	if is_instance_valid(best_orb):
		return best_orb.global_position
	return Vector2.ZERO

func _find_closest_enemy(enemies: Array) -> Node2D:
	var closest: Node2D = null
	var min_dist: float = INF
	for enemy in enemies:
		if _enemy_valid(enemy):
			var d = player.global_position.distance_to(enemy.global_position)
			if d < min_dist:
				min_dist = d
				closest = enemy
	if is_instance_valid(closest) and target_switch_chance > 0.0 and randf() < target_switch_chance:
		var alt = _find_different_enemy(enemies, closest)
		if is_instance_valid(alt):
			return alt
	return closest

func _find_different_enemy(enemies: Array, current: Node2D) -> Node2D:
	var candidates: Array[Node2D] = []
	for e in enemies:
		if _enemy_valid(e) and e != current:
			candidates.append(e)
	if candidates.is_empty():
		return current
	return candidates[randi() % candidates.size()]

func _enemy_valid(enemy: Node2D) -> bool:
	return is_instance_valid(enemy) and enemy is Node2D and enemy.visible

func _count_enemies_in_range(enemies: Array, range_radius: float) -> int:
	var count = 0
	for enemy in enemies:
		if _enemy_valid(enemy) and player.global_position.distance_to(enemy.global_position) <= range_radius:
			count += 1
	return count

func _action(callable: Callable) -> Dictionary:
	return {"is_valid": true, "execute": callable}

func _no_action() -> Dictionary:
	return {"is_valid": false, "execute": Callable()}

func set_difficulty(preset: String) -> void:
	match preset:
		"easy":
			reaction_delay_min = 0.2
			reaction_delay_max = 0.4
			target_switch_chance = 0.3
			skill_variety_chance = 0.5
		"medium":
			reaction_delay_min = 0.1
			reaction_delay_max = 0.25
			target_switch_chance = 0.15
			skill_variety_chance = 0.3
		"hard":
			reaction_delay_min = 0.03
			reaction_delay_max = 0.1
			target_switch_chance = 0.05
			skill_variety_chance = 0.1

func get_report() -> Dictionary:
	return {
		"survival_time": survival_time,
		"kills": total_kills,
		"damage_dealt": total_damage_dealt,
		"damage_taken": total_damage_taken,
		"dps": total_damage_dealt / maxf(1.0, survival_time),
		"parry_successes": parry_successes,
		"executions": executions,
		"breach_uses": breach_uses,
		"blade_spin_uses": blade_spin_uses,
		"shuriken_uses": shuriken_uses,
		"overclock_uses": overclock_uses,
		"dash_uses": dash_uses,
		"momentum_slash_uses": momentum_slash_uses,
		"max_combo": max_combo,
	}


