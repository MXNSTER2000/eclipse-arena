class_name PlayerCombat
extends Node

signal combo_tier_changed(tier: int)
signal combo_updated(count: int, tier: int)
signal hit_impact_occurred(intensity: float)

@export var attack_cooldown: float = 0.22
@export var attack_duration: float = 0.14
@export var basic_finisher_aoe_radius: float = 115.0
@export var parry_window_duration: float = 0.20
@export var parry_cooldown_duration: float = 0.60
@export var execution_range: float = 120.0

@onready var player: Player = owner as Player

# Basic Attack State
var is_attacking: bool:
	get:
		return is_instance_valid(player) and player.current_state == Player.State.ATTACKING
	set(val):
		if not is_instance_valid(player): return
		if val:
			player.change_state(Player.State.ATTACKING)
		elif player.current_state == Player.State.ATTACKING:
			player.change_state(Player.State.IDLE)

var attack_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var combo_step: int = 0
var combo_reset_timer: float = 0.0
var attack_facing_direction: Vector2 = Vector2.RIGHT

# Parry & Guard State
var is_parrying: bool:
	get:
		return is_instance_valid(player) and player.current_state == Player.State.PARRYING
	set(val):
		if not is_instance_valid(player): return
		if val:
			player.change_state(Player.State.PARRYING)
		elif player.current_state == Player.State.PARRYING:
			player.change_state(Player.State.IDLE)

var is_parrying_successful: bool = false
var parry_window_timer: float = 0.0
var parry_cooldown_timer: float = 0.0
var parry_punish_timer: float = 0.0

# Combo Tiers: 0: None, 1: Flow (5), 2: Frenzy (10), 3: Bloodlust (15), 4: Overdrive (25), 5: Untouchable (50)
var combo_tier: int = 0
var combo_count: int = 0
var combo_timer: float = 0.0

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player

func handle_unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("basic_attack"):
		if is_instance_valid(player.skills) and player.skills.is_dashing:
			player.skills.try_momentum_slash()
		elif attack_cooldown_timer <= 0.0:
			perform_basic_attack()
	elif (InputMap.has_action("parry") and event.is_action_pressed("parry")) or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F):
		perform_parry()

func process_combat(_delta: float) -> void:
	if not is_instance_valid(player):
		return

	if is_instance_valid(player.bot_controller) and player.bot_controller.is_bot_active:
		return

	# Continuous Left-Click Hold to Attack
	if Input.is_action_pressed("basic_attack"):
		if is_instance_valid(player.skills) and player.skills.is_dashing:
			player.skills.try_momentum_slash()
		elif attack_cooldown_timer <= 0.0 and not is_attacking:
			perform_basic_attack()

	if is_attacking:
		apply_facing_direction(attack_facing_direction)

func physics_process_combat(delta: float) -> void:
	# Combo Timer Decay
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			update_combo_tier(combo_count)

	# Timers
	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_step = 0

	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta

	if parry_window_timer > 0.0:
		parry_window_timer -= delta
		if parry_window_timer <= 0.0:
			is_parrying = false
			parry_punish_timer = 0.3

	if parry_punish_timer > 0.0:
		parry_punish_timer -= delta

	if parry_cooldown_timer > 0.0:
		parry_cooldown_timer -= delta

	if is_attacking:
		_process_attack_pause(delta)

func _process_attack_pause(delta: float) -> void:
	if not is_instance_valid(player):
		return
	attack_timer -= delta
	player.velocity = player.velocity.move_toward(Vector2.ZERO, player.movement.max_speed * 15.0 * delta)
	player.move_and_slide()
	if attack_timer <= 0.0:
		is_attacking = false

func apply_facing_direction(facing_dir: Vector2) -> void:
	if facing_dir.length_squared() <= 0.01:
		return

	attack_facing_direction = facing_dir.normalized()
	var angle = attack_facing_direction.angle()
	if player and player.basic_attack_area:
		player.basic_attack_area.rotation = angle
	if player and player.facing_indicator:
		player.facing_indicator.rotation = angle

func perform_basic_attack() -> void:
	if is_attacking or attack_cooldown_timer > 0.0:
		return

	player.movement.stop_movement_on_cast()
	is_attacking = true

	var atk_speed_mult: float = 1.0
	if is_instance_valid(player.skills) and player.skills.is_overclock_active:
		atk_speed_mult *= 0.60
	if combo_tier >= 2:
		atk_speed_mult *= 0.80

	var cur_cooldown = attack_cooldown * atk_speed_mult
	var cur_duration = attack_duration * atk_speed_mult
	attack_timer = cur_duration
	attack_cooldown_timer = cur_cooldown

	var nearest_enemy = _find_nearest_target_in_range(300.0) if _is_basic_attack_auto_lock_enabled() else null
	var facing_dir: Vector2
	if is_instance_valid(nearest_enemy):
		facing_dir = (nearest_enemy.global_position - player.global_position).normalized()
		player.global_position += facing_dir * 24.0
	else:
		var mouse_pos = player.get_global_mouse_position()
		facing_dir = (mouse_pos - player.global_position).normalized()

	apply_facing_direction(facing_dir)

	var exec_target = find_executable_enemy_in_range(execution_range)
	if is_instance_valid(exec_target):
		perform_execution(exec_target)
		return

	if is_instance_valid(player.skills) and player.skills.dagger_marks > 0:
		var dash_target = _find_nearest_target_in_range(player.skills.enhanced_dash_target_range)
		if is_instance_valid(dash_target):
			player.skills.execute_breach(dash_target)
			return

	if is_instance_valid(player.skills) and player.skills.is_overclock_active:
		player.skills.fire_cyber_wave(facing_dir)

	var damage_multiplier: float = 1.0
	var is_finisher: bool = false
	var current_step: int = combo_step

	match combo_step:
		0:
			damage_multiplier = 1.0
		1:
			damage_multiplier = 1.25
		2:
			damage_multiplier = 1.5
			is_finisher = true

	combo_step = (combo_step + 1) % 3
	combo_reset_timer = 1.0

	if is_finisher:
		hit_impact_occurred.emit(7.0)
	elif current_step == 0:
		hit_impact_occurred.emit(4.0)
	else:
		hit_impact_occurred.emit(4.5)

	var bodies: Array = []
	if is_finisher:
		var aoe_query = PhysicsShapeQueryParameters2D.new()
		var circle_shape = CircleShape2D.new()
		circle_shape.radius = basic_finisher_aoe_radius
		aoe_query.shape = circle_shape
		aoe_query.transform = Transform2D(0.0, player.global_position)
		aoe_query.collision_mask = player.basic_attack_area.collision_mask
		aoe_query.collide_with_bodies = true
		aoe_query.collide_with_areas = false

		var aoe_results = player.get_world_2d().direct_space_state.intersect_shape(aoe_query)
		for res in aoe_results:
			var collider = res.get("collider")
			if collider and not bodies.has(collider):
				bodies.append(collider)
	else:
		bodies = player.basic_attack_area.get_overlapping_bodies()

	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var knock_dir = (body.global_position - player.global_position).normalized()
			var base_dmg = player.scaled_player_damage(int(round(player.base_attack_damage * damage_multiplier)))
			var is_crit = randf() < player.crit_chance
			var final_dmg = base_dmg * (2 if is_crit else 1)

			body.take_damage(final_dmg, is_crit, knock_dir * (380.0 if is_finisher else 240.0))

			if is_crit and is_finisher:
				VFXLib.crit_impact(player.get_tree().current_scene, body.global_position)
			else:
				VFXLib.normal_impact(player.get_tree().current_scene, body.global_position)

			if is_instance_valid(player.bot_controller) and player.bot_controller.has_method("record_damage_dealt"):
				player.bot_controller.record_damage_dealt(final_dmg)

			if is_instance_valid(player.skills) and player.skills.is_overclock_active and player.current_health < player.max_health:
				var heal = int(round(final_dmg * 0.15))
				if heal > 0:
					player.current_health += heal
					FloatingText.spawn(player.get_tree().current_scene, "+%d" % heal, player.global_position + Vector2(0, -18), FloatingText.TextType.HEAL)
					VFXLib.lifesteal_flow(player.get_tree().current_scene, body.global_position, player.global_position)

	if is_finisher:
		Engine.time_scale = 0.35
		var ramp = player.create_tween()
		ramp.tween_method(func(v): Engine.time_scale = v, 0.35, 1.0, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	_play_attack_visuals(is_finisher)

func _play_attack_visuals(is_finisher: bool) -> void:
	if player.attack_tween and player.attack_tween.is_running():
		player.attack_tween.kill()

	player.basic_attack_area.visible = false
	player.blade_spin_area.visible = false

	var is_oc = is_instance_valid(player.skills) and player.skills.is_overclock_active

	if is_finisher:
		VFXLib.cleave_finisher(player.basic_attack_area, player.blade_spin_area, is_oc)
	else:
		VFXLib.cleave_hit(player.basic_attack_area, combo_step, is_oc)

func perform_parry() -> void:
	if is_instance_valid(player.skills) and player.skills.is_dashing:
		return
	if is_parrying or parry_cooldown_timer > 0.0 or parry_punish_timer > 0.0:
		return

	player.movement.stop_movement_on_cast()
	is_parrying = true
	parry_window_timer = parry_window_duration
	parry_cooldown_timer = parry_cooldown_duration

	hit_impact_occurred.emit(9.0)

	FloatingText.spawn(player.get_tree().current_scene, "PARRY STANCE", player.global_position + Vector2(0, -28), FloatingText.TextType.NORMAL)

	if is_instance_valid(VFXLib):
		VFXLib.parry_stance_aura(player)

func execute_perfect_parry(_attacker_source = null) -> void:
	is_parrying = false
	is_parrying_successful = true
	parry_window_timer = 0.0
	player.invincibility_timer = 0.4

	if is_instance_valid(player.bot_controller) and player.bot_controller.has_method("record_parry_success"):
		player.bot_controller.record_parry_success()

	if is_instance_valid(player.skills):
		player.skills.dagger_marks = min(player.skills.max_dagger_marks, player.skills.dagger_marks + 1)

	hit_impact_occurred.emit(10.0)
	player.apply_hitstop(0.08)

	FloatingText.spawn(player.get_tree().current_scene, "PERFECT PARRY! +1 TAG", player.global_position + Vector2(0, -36), FloatingText.TextType.MARK_DASH)

	if is_instance_valid(VFXLib) and is_instance_valid(player.get_tree()):
		VFXLib.perfect_parry_ring(player.get_tree().current_scene, player.global_position)

	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.visible:
			var dist = player.global_position.distance_to(enemy.global_position)
			if dist <= 180.0:
				var push_dir = (enemy.global_position - player.global_position).normalized()
				if enemy.has_method("apply_stun"):
					enemy.apply_stun(1.0, push_dir * 350.0)

	var timer = player.get_tree().create_timer(0.3)
	timer.timeout.connect(func(): is_parrying_successful = false)

func find_executable_enemy_in_range(range_px: float = 120.0) -> Node2D:
	var nearest: Node2D = null
	var min_dist: float = range_px
	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.visible:
			var max_hp = enemy.max_health if "max_health" in enemy else (enemy.health if "health" in enemy else 30)
			var cur_hp = enemy.health if "health" in enemy else 0
			if cur_hp > 0 and (cur_hp <= maxi(1, int(round(float(max_hp) * 0.25))) or cur_hp <= 5) and max_hp > 5:
				var dist = player.global_position.distance_to(enemy.global_position)
				if dist < min_dist:
					min_dist = dist
					nearest = enemy
	return nearest

func perform_execution(target: Node2D) -> void:
	if not is_instance_valid(target):
		return

	player.movement.stop_movement_on_cast()
	player.change_state(Player.State.EXECUTING)
	player.invincibility_timer = 0.6

	player.global_position = target.global_position - (target.global_position - player.global_position).normalized() * 16.0

	hit_impact_occurred.emit(12.0)
	player.apply_hitstop(0.12)

	FloatingText.spawn(player.get_tree().current_scene, "EXECUTION FINISHER!", player.global_position + Vector2(0, -40), FloatingText.TextType.CRIT)

	if target.has_method("take_damage"):
		target.take_damage(999, true)

	var orb = player.CYBER_ORB_SCENE.instantiate()
	orb.global_position = target.global_position
	orb.type = CyberOrb.OrbType.HEALTH if randf() < 0.5 else CyberOrb.OrbType.OVERCLOCK
	player.get_tree().current_scene.call_deferred("add_child", orb)

	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy != target and enemy.visible:
			var dist = player.global_position.distance_to(enemy.global_position)
			if dist <= 220.0:
				var fear_dir = (enemy.global_position - player.global_position).normalized()
				if enemy.has_method("apply_stun"):
					enemy.apply_stun(1.0, fear_dir * 400.0)

	var exec_timer = player.get_tree().create_timer(0.6)
	exec_timer.timeout.connect(func():
		if is_instance_valid(player) and player.current_state == Player.State.EXECUTING:
			player.change_state(Player.State.IDLE)
	)

func register_combo_hit(amount: int = 1) -> void:
	combo_count += amount
	combo_timer = 3.5
	update_combo_tier(combo_count)

	if is_instance_valid(player) and is_instance_valid(player.skills):
		player.skills.overclock_gauge += 0.02

		if combo_tier >= 3:
			player.skills.dagger_marks = min(player.skills.max_dagger_marks, player.skills.dagger_marks + 1)

func update_combo_tier(count: int) -> void:
	combo_count = count
	var old_tier = combo_tier
	if count >= 50:
		combo_tier = 5
	elif count >= 25:
		combo_tier = 4
	elif count >= 15:
		combo_tier = 3
	elif count >= 10:
		combo_tier = 2
	elif count >= 5:
		combo_tier = 1
	else:
		combo_tier = 0

	combo_tier_changed.emit(combo_tier)
	combo_updated.emit(combo_count, combo_tier)

	if old_tier != combo_tier and combo_tier > 0:
		var banner = ""
		match combo_tier:
			1: banner = "REDLINE ACTIVE! (+15% SPEED)"
			2: banner = "FRENZY! (+20% ATK SPEED)"
			3: banner = "BLOODLUST! (+1 TAG PER KILL)"
			4: banner = "OVERDRIVE! (50% SKILL CD)"
			5: banner = "UNTOUCHABLE! (FULL MARKS + INVINCIBILITY)"
		FloatingText.spawn(player.get_tree().current_scene, banner, player.global_position + Vector2(0, -36), FloatingText.TextType.MARK_DASH)
		if is_instance_valid(player) and is_instance_valid(player.skills):
			player.skills.add_combo_gauge_burst(combo_tier)

			if combo_tier == 5:
				player.skills.dagger_marks = player.skills.max_dagger_marks

	if combo_tier == 5:
		player.invincibility_timer = maxf(player.invincibility_timer, 0.5)

func _find_nearest_target_in_range(range_px: float = 280.0) -> Node2D:
	var nearest: Node2D = null
	var min_dist: float = range_px
	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.visible:
			var dist = player.global_position.distance_to(enemy.global_position)
			if dist < min_dist:
				min_dist = dist
				nearest = enemy
	return nearest

func _is_basic_attack_auto_lock_enabled() -> bool:
	var sm = player.get_node_or_null("/root/SettingsManager")
	if sm and "basic_attack_auto_lock" in sm:
		return sm.basic_attack_auto_lock
	return true





