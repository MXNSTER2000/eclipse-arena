class_name PlayerSkills
extends Node

signal dash_charges_updated(current_charges: int, max_charges: int, recharge_progress: float)
signal dagger_marks_changed(current_marks: int, max_marks: int)
signal blade_spin_cooldown_updated(current_cooldown: float, max_cooldown: float)
signal ultimate_cooldown_updated(current_cooldown: float, max_cooldown: float, active_time_left: float)

@export var max_dash_charges: int = 3
@export var dash_recharge_time: float = 2.0
@export var dash_speed: float = 500.0
@export var dash_duration: float = 0.12

@export var max_dagger_marks: int = 3
@export var blade_spin_cooldown: float = 5.0

@export var ultimate_cooldown: float = 15.0
@export var overclock_duration: float = 6.0

# Skill Ranges & AoE Radii
@export var blade_spin_radius: float = 120.0
@export var enhanced_dash_target_range: float = 120.0
@export var enhanced_dash_distance: float = 80.0
@export var momentum_slash_step_distance: float = 36.0
@export var momentum_slash_knockback: float = 360.0
@export var cyber_wave_spawn_offset: float = 20.0

@onready var player: Player = owner as Player

# Dash State
var current_dash_charges: int = 3:
	set(val):
		current_dash_charges = clampi(val, 0, max_dash_charges)
		dash_charges_updated.emit(current_dash_charges, max_dash_charges, dash_recharge_timer / dash_recharge_time)

var dash_recharge_timer: float = 0.0
var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var trail_spawn_timer: float = 0.0

# Dagger Marks & Blade Spin State
var dagger_marks: int = 0:
	set(val):
		dagger_marks = clampi(val, 0, max_dagger_marks)
		dagger_marks_changed.emit(dagger_marks, max_dagger_marks)
		if is_instance_valid(player):
			player.update_charge_visuals()

var blade_spin_cooldown_timer: float = 0.0

# Cyber Overclock Ultimate State
var ultimate_cooldown_timer: float = 0.0
var overclock_active_timer: float = 0.0
var is_overclock_active: bool = false

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player

func handle_unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash"):
		if not is_dashing and current_dash_charges > 0:
			start_dash()
	elif event.is_action_pressed("skill_blade_spin"):
		if not is_dashing and blade_spin_cooldown_timer <= 0.0:
			perform_blade_spin()
	elif event.is_action_pressed("skill_nova") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_E or event.keycode == KEY_3)):
		if not is_dashing and ultimate_cooldown_timer <= 0.0:
			perform_ultimate()

func physics_process_skills(delta: float) -> void:
	if not is_instance_valid(player):
		return

	# Cyber Overclock Mode timer handling
	if overclock_active_timer > 0.0:
		overclock_active_timer -= delta
		is_overclock_active = true
		if overclock_active_timer <= 0.0:
			is_overclock_active = false
			player.modulate = Color.WHITE
			FloatingText.spawn(player.get_tree().current_scene, "OVERCLOCK ENDED", player.global_position + Vector2(0, -32), FloatingText.TextType.NORMAL)
	else:
		is_overclock_active = false

	# Ultimate Cooldown System
	if ultimate_cooldown_timer > 0.0:
		ultimate_cooldown_timer -= delta
		ultimate_cooldown_updated.emit(ultimate_cooldown_timer, ultimate_cooldown, overclock_active_timer)
	else:
		ultimate_cooldown_updated.emit(0.0, ultimate_cooldown, overclock_active_timer)

	# Dash Recharge System
	if current_dash_charges < max_dash_charges:
		dash_recharge_timer += delta
		if dash_recharge_timer >= dash_recharge_time:
			dash_recharge_timer = 0.0
			current_dash_charges += 1
		else:
			dash_charges_updated.emit(current_dash_charges, max_dash_charges, dash_recharge_timer / dash_recharge_time)
	else:
		dash_charges_updated.emit(current_dash_charges, max_dash_charges, 1.0)

	# Blade Spin Cooldown System (accelerated by Overdrive - Combo Tier >= 4)
	if blade_spin_cooldown_timer > 0.0:
		var cd_mult: float = 1.30 if (is_instance_valid(player.combat) and player.combat.combo_tier >= 4) else 1.0
		blade_spin_cooldown_timer = maxf(0.0, blade_spin_cooldown_timer - delta * cd_mult)
		blade_spin_cooldown_updated.emit(blade_spin_cooldown_timer, blade_spin_cooldown)
	else:
		blade_spin_cooldown_updated.emit(0.0, blade_spin_cooldown)

	if is_dashing:
		_process_dash(delta)

func start_dash() -> void:
	if current_dash_charges <= 0:
		return

	player.movement.stop_movement_on_cast()
	current_dash_charges -= 1
	var mouse_pos = player.get_global_mouse_position()
	var move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if move_input != Vector2.ZERO:
		dash_direction = move_input.normalized()
	else:
		dash_direction = (mouse_pos - player.global_position).normalized()
		if dash_direction == Vector2.RIGHT or dash_direction == Vector2.ZERO:
			dash_direction = (mouse_pos - player.global_position).normalized()

	is_dashing = true
	if is_instance_valid(player.combat):
		player.combat.is_attacking = false
	player.invincibility_timer = 0.15
	dash_timer = dash_duration
	trail_spawn_timer = 0.0
	_spawn_dash_trail_ghost()

func _process_dash(delta: float) -> void:
	dash_timer -= delta
	player.velocity = dash_direction * dash_speed
	player.move_and_slide()

	if player.dash_hitbox_area:
		player.dash_hitbox_area.rotation = dash_direction.angle()
		var right_vec = Vector2(-dash_direction.y, dash_direction.x)
		var bodies = player.dash_hitbox_area.get_overlapping_bodies()
		for body in bodies:
			if body != player and (body.is_in_group("enemies") or body is Enemy):
				var to_enemy = body.global_position - player.global_position
				var side_dir = right_vec if to_enemy.dot(right_vec) >= 0.0 else -right_vec
				if body.has_method("apply_stun"):
					body.apply_stun(0.5, side_dir * 320.0)
				elif body.has_method("take_damage"):
					body.take_damage(0, false, side_dir * 320.0)

	trail_spawn_timer -= delta
	if trail_spawn_timer <= 0.0:
		trail_spawn_timer = 0.025
		_spawn_dash_trail_ghost()

	if dash_timer <= 0.0:
		end_dash()

func end_dash() -> void:
	is_dashing = false

func try_momentum_slash() -> void:
	if not is_dashing or current_dash_charges <= 0:
		return

	current_dash_charges -= 1
	is_dashing = false
	player.invincibility_timer = 0.0

	var attack_dir = dash_direction
	if player.movement.analog_input_vector != Vector2.ZERO:
		attack_dir = player.movement.analog_input_vector.normalized()
	else:
		var mouse_pos = player.get_global_mouse_position()
		if mouse_pos.distance_to(player.global_position) > 10.0:
			attack_dir = (mouse_pos - player.global_position).normalized()

	player.combat.apply_facing_direction(attack_dir)
	player.global_position += attack_dir * momentum_slash_step_distance

	var base_dmg = player.scaled_player_damage(int(round(player.base_attack_damage * 1.5)))
	var is_crit = (randf() < player.crit_chance * 1.5)
	var final_dmg = base_dmg * (2 if is_crit else 1)

	FloatingText.spawn(player.get_tree().current_scene, "MOMENTUM SLASH!", player.global_position + Vector2(0, -32), FloatingText.TextType.CRIT)
	player.combat.hit_impact_occurred.emit(8.0)

	var bodies = player.basic_attack_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var knock_dir = (body.global_position - player.global_position).normalized()
			body.take_damage(final_dmg, is_crit, knock_dir * momentum_slash_knockback)
			if is_instance_valid(player.combat) and player.combat.combo_tier >= 3 and player.current_health < player.max_health:
				player.current_health = min(player.max_health, player.current_health + 1)

	player.basic_attack_area.visible = true
	player.basic_attack_area.modulate = Color(1.0, 0.4, 0.0, 0.95)
	var tween = player.create_tween()
	tween.tween_property(player.basic_attack_area, "modulate:a", 0.0, 0.16)
	tween.tween_callback(func():
		if is_instance_valid(player.basic_attack_area):
			player.basic_attack_area.visible = false
	)

	player.combat.attack_cooldown_timer = 0.15

func _spawn_dash_trail_ghost() -> void:
	var scene = player.get_tree().current_scene
	if not is_instance_valid(scene):
		return

	var ghost = Node2D.new()
	ghost.global_position = player.global_position
	ghost.z_index = player.z_index - 1

	var cape = player.get_node_or_null("Cape") as Polygon2D
	var capsule = player.get_node_or_null("VisualCapsule") as Polygon2D

	if cape:
		ghost.add_child(cape.duplicate())
	if capsule:
		ghost.add_child(capsule.duplicate())

	ghost.modulate = Color(1.0, 0.85, 0.1, 0.85) if is_overclock_active else Color(0.0, 0.95, 1.0, 0.75)
	scene.add_child(ghost)

	var tween = ghost.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.2)
	tween.tween_property(ghost, "scale", Vector2(0.9, 0.9), 0.2)
	tween.chain().tween_callback(ghost.queue_free)

func perform_blade_spin() -> void:
	if blade_spin_cooldown_timer > 0.0:
		return

	player.movement.stop_movement_on_cast()
	blade_spin_cooldown_timer = blade_spin_cooldown

	player.basic_attack_area.visible = false
	player.blade_spin_area.visible = true
	player.blade_spin_area.scale = Vector2(0.4, 0.4)
	player.blade_spin_area.modulate = Color(0.0, 0.95, 1.0, 0.95)

	var enemies_hit_count: int = 0
	var bodies = player.blade_spin_area.get_overlapping_bodies()

	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			enemies_hit_count += 1
			var knock_dir = (body.global_position - player.global_position).normalized()
			var base_dmg = player.scaled_player_damage(45)
			var is_crit = (randf() < player.crit_chance)
			var final_dmg = base_dmg * (2 if is_crit else 1)

			body.take_damage(final_dmg, is_crit, knock_dir * 380.0)

	var added_marks = 1 if enemies_hit_count == 0 else min(3, enemies_hit_count)
	dagger_marks = min(max_dagger_marks, dagger_marks + added_marks)

	player.combat.hit_impact_occurred.emit(8.0)
	player.apply_hitstop(0.04)

	FloatingText.spawn(player.get_tree().current_scene, "LAM BLADE SPIN! +%d MARK" % added_marks, player.global_position + Vector2(0, -32), FloatingText.TextType.MARK_DASH)

	if player.spin_tween and player.spin_tween.is_running():
		player.spin_tween.kill()

	player.spin_tween = player.create_tween()
	player.spin_tween.set_parallel(true)
	player.spin_tween.tween_property(player.blade_spin_area, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	player.spin_tween.tween_property(player.blade_spin_area, "modulate:a", 0.0, 0.22)
	player.spin_tween.chain().tween_callback(func():
		if is_instance_valid(player.blade_spin_area):
			player.blade_spin_area.visible = false
	)

func execute_lam_enhanced_dash_slash(target_or_dir) -> void:
	dagger_marks -= 1

	var dash_dir = Vector2.RIGHT
	if target_or_dir is Node2D and is_instance_valid(target_or_dir):
		dash_dir = (target_or_dir.global_position - player.global_position).normalized()
	elif target_or_dir is Vector2:
		dash_dir = target_or_dir.normalized()
	else:
		var target = player.combat._find_nearest_target_in_range(enhanced_dash_target_range)
		if is_instance_valid(target):
			dash_dir = (target.global_position - player.global_position).normalized()

	player.global_position += dash_dir * enhanced_dash_distance

	var heal_amount = 5 if is_overclock_active else 3
	if player.current_health < player.max_health:
		player.current_health = min(player.max_health, player.current_health + heal_amount)

	blade_spin_cooldown_timer = maxf(0.0, blade_spin_cooldown_timer - 1.0)

	var base_dmg = player.scaled_player_damage(60)
	var final_dmg = base_dmg * 2

	FloatingText.spawn(player.get_tree().current_scene, "ENHANCED DASH SLASH! +%d HP" % heal_amount, player.global_position + Vector2(0, -32), FloatingText.TextType.MARK_DASH)
	player.combat.hit_impact_occurred.emit(9.0)

	var bodies = player.basic_attack_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var knock_dir = (body.global_position - player.global_position).normalized()
			body.take_damage(final_dmg, true, knock_dir * 420.0)

	player.basic_attack_area.visible = true
	player.basic_attack_area.modulate = Color(1.0, 0.0, 0.8, 0.95)
	var tween = player.create_tween()
	tween.tween_property(player.basic_attack_area, "modulate:a", 0.0, 0.15)
	tween.tween_callback(func():
		if is_instance_valid(player.basic_attack_area):
			player.basic_attack_area.visible = false
	)

func perform_ultimate() -> void:
	if ultimate_cooldown_timer > 0.0:
		return

	player.movement.stop_movement_on_cast()
	ultimate_cooldown_timer = ultimate_cooldown
	overclock_active_timer = overclock_duration
	is_overclock_active = true
	player.invincibility_timer = 0.5

	dagger_marks = max_dagger_marks

	player.combat.hit_impact_occurred.emit(10.0)
	player.apply_hitstop(0.08)

	FloatingText.spawn(player.get_tree().current_scene, "CYBER OVERCLOCK ACTIVATED!", player.global_position + Vector2(0, -38), FloatingText.TextType.CRIT)

	var tween = player.create_tween()
	tween.tween_property(player, "modulate", Color(0.2, 1.5, 2.0, 1.0), 0.15)
	tween.tween_property(player, "modulate", Color(0.8, 1.2, 1.5, 1.0), 0.35)

func fire_cyber_wave(dir: Vector2) -> void:
	if player.CYBER_WAVE_SCENE:
		var wave_inst = player.CYBER_WAVE_SCENE.instantiate() as Node2D
		if is_instance_valid(wave_inst):
			wave_inst.global_position = player.global_position + dir * cyber_wave_spawn_offset
			if wave_inst.has_method("setup"):
				wave_inst.setup(dir, player.scaled_player_damage(45), player)
			player.get_tree().current_scene.add_child(wave_inst)

func add_energy_orb(ratio: float = 0.20) -> void:
	if ultimate_cooldown_timer > 0.0:
		var cd_reduction = ultimate_cooldown * ratio
		ultimate_cooldown_timer = maxf(0.0, ultimate_cooldown_timer - cd_reduction)
		FloatingText.spawn(player.get_tree().current_scene, "+OVERCLOCK CD", player.global_position + Vector2(0, -28), FloatingText.TextType.MARK_DASH)
	else:
		FloatingText.spawn(player.get_tree().current_scene, "OVERCLOCK READY!", player.global_position + Vector2(0, -28), FloatingText.TextType.MARK_DASH)
