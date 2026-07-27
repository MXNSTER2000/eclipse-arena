class_name PlayerSkills
extends Node

signal dash_charges_updated(current_charges: int, max_charges: int, recharge_progress: float)
signal dagger_marks_changed(current_marks: int, max_marks: int)
signal blade_spin_cooldown_updated(current_cooldown: float, max_cooldown: float)
signal shuriken_cooldown_updated(current_cooldown: float, max_cooldown: float)
signal overclock_gauge_changed(gauge: float)
signal overclock_active_updated(active_time_left: float, duration: float)

@export var max_dash_charges: int = 3
@export var dash_recharge_time: float = 2.0
@export var dash_duration: float = 0.18
@export var dash_distance: float = 60.0:
	set(val):
		dash_distance = val
		if dash_duration > 0:
			dash_speed = val / dash_duration
@export var dash_initial_burst: float = 1.8
@export var dash_decel_power: float = 1.5

var dash_speed: float = 333.33

@export var max_dagger_marks: int = 3
@export var blade_spin_cooldown: float = 5.0
@export var shuriken_cooldown: float = 10.0

@export var overclock_duration: float = 6.0
@export var overclock_shockwave_radius: float = 200.0
@export var overclock_shockwave_interval: float = 1.0
@export var overclock_shockwave_damage: int = 15
@export var overclock_shockwave_knockback: float = 320.0

# Skill Ranges & AoE Radii
@export var blade_spin_radius: float = 120.0
@export var enhanced_dash_target_range: float = 120.0
@export var enhanced_dash_distance: float = 80.0
@export var momentum_slash_step_distance: float = 36.0
@export var momentum_slash_knockback: float = 360.0
@export var cyber_wave_spawn_offset: float = 20.0

# Overclock Cell fill (15% per pickup)
@export var overclock_cell_fill: float = 0.25
# Combo threshold burst amounts per tier
@export var combo_gauge_burst: Array[float] = [0.0, 0.10, 0.10, 0.16, 0.16, 0.20]

@onready var player: Player = owner as Player

# Dash State
var current_dash_charges: int = 3:
	set(val):
		current_dash_charges = clampi(val, 0, max_dash_charges)
		dash_charges_updated.emit(current_dash_charges, max_dash_charges, dash_recharge_timer / dash_recharge_time)

var dash_recharge_timer: float = 0.0
var is_dashing: bool:
	get:
		return is_instance_valid(player) and player.current_state == Player.State.DASHING
	set(val):
		if not is_instance_valid(player): return
		if val:
			player.change_state(Player.State.DASHING)
		elif player.current_state == Player.State.DASHING:
			player.change_state(Player.State.IDLE)
var dash_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var trail_spawn_timer: float = 0.0
var dash_hit_bodies: Array[Node2D] = []

# Tag (formerly Dagger Marks) & Ripper Spin State
var dagger_marks: int = 0:
	set(val):
		dagger_marks = clampi(val, 0, max_dagger_marks)
		dagger_marks_changed.emit(dagger_marks, max_dagger_marks)
		if is_instance_valid(player):
			player.update_charge_visuals()

var blade_spin_cooldown_timer: float = 0.0
var shuriken_cooldown_timer: float = 0.0

# Overclock Gauge & State
var overclock_gauge: float = 0.0:
	set(val):
		overclock_gauge = clampf(val, 0.0, 1.0)
		overclock_gauge_changed.emit(overclock_gauge)

var overclock_active_timer: float = 0.0
var overclock_shockwave_timer: float = 0.0
var is_overclock_active: bool = false

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player

func handle_unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_1):
		if not is_dashing and current_dash_charges > 0:
			start_dash()
	elif event.is_action_pressed("skill_blade_spin") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_2):
		if not is_dashing and blade_spin_cooldown_timer <= 0.0:
			perform_blade_spin()
	elif event.is_action_pressed("skill_shuriken") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_3):
		if not is_dashing and shuriken_cooldown_timer <= 0.0:
			perform_eclipse_shuriken()
	elif event.is_action_pressed("skill_nova") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_4):
		if not is_dashing and overclock_gauge >= 1.0 and not is_overclock_active:
			perform_ultimate()

func physics_process_skills(delta: float) -> void:
	if not is_instance_valid(player):
		return

	if overclock_active_timer > 0.0:
		overclock_active_timer -= delta
		is_overclock_active = true
		overclock_active_updated.emit(overclock_active_timer, overclock_duration)

		overclock_shockwave_timer -= delta
		if overclock_shockwave_timer <= 0.0:
			overclock_shockwave_timer = overclock_shockwave_interval
			_pulse_overclock_shockwave()

		if overclock_active_timer <= 0.0:
			is_overclock_active = false
			VFXLib.overclock_deactivate(player)
			overclock_active_updated.emit(0.0, overclock_duration)
			overclock_gauge_changed.emit(overclock_gauge)
			var ae = Engine.get_main_loop().root.get_node_or_null("/root/ArenaEnvironment") as ArenaEnvironmentNode
			if ae: ae.set_overclock_active(false)
			FloatingText.spawn(player.get_tree().current_scene, "OVERCLOCK ENDED", player.global_position + Vector2(0, -32), FloatingText.TextType.NORMAL)
	else:
		if is_overclock_active:
			is_overclock_active = false
			overclock_active_updated.emit(0.0, overclock_duration)
		else:
			overclock_active_updated.emit(0.0, overclock_duration)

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

	# Blade Spin Cooldown (accelerated by Overdrive - Combo Tier >= 4: 50% CD)
	if blade_spin_cooldown_timer > 0.0:
		var cd_mult: float = 2.0 if (is_instance_valid(player.combat) and player.combat.combo_tier >= 4) else 1.0
		blade_spin_cooldown_timer = maxf(0.0, blade_spin_cooldown_timer - delta * cd_mult)
		blade_spin_cooldown_updated.emit(blade_spin_cooldown_timer, blade_spin_cooldown)
	else:
		blade_spin_cooldown_updated.emit(0.0, blade_spin_cooldown)

	# Eclipse Shuriken Cooldown (accelerated by Overdrive)
	if shuriken_cooldown_timer > 0.0:
		var cd_mult: float = 2.0 if (is_instance_valid(player.combat) and player.combat.combo_tier >= 4) else 1.0
		shuriken_cooldown_timer = maxf(0.0, shuriken_cooldown_timer - delta * cd_mult)
		shuriken_cooldown_updated.emit(shuriken_cooldown_timer, shuriken_cooldown)
	else:
		shuriken_cooldown_updated.emit(0.0, shuriken_cooldown)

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
		var dir_to_mouse = (mouse_pos - player.global_position).normalized()
		if dir_to_mouse != Vector2.ZERO:
			dash_direction = dir_to_mouse
		elif is_instance_valid(player.combat) and player.combat.facing_direction != Vector2.ZERO:
			dash_direction = player.combat.facing_direction
		else:
			dash_direction = Vector2.RIGHT

	is_dashing = true
	dash_hit_bodies.clear()
	if is_instance_valid(player.combat):
		player.combat.is_attacking = false
	player.invincibility_timer = 0.15
	dash_timer = dash_duration

	player.velocity = dash_direction * dash_speed * dash_initial_burst

	if is_instance_valid(player.dash_hitbox_area):
		player.dash_hitbox_area.visible = true
		player.dash_hitbox_area.rotation = dash_direction.angle()

	_spawn_dash_trail()
	trail_spawn_timer = 0.0

	if is_instance_valid(player.combat):
		player.combat.hit_impact_occurred.emit(5.0)

func _process_dash(delta: float) -> void:
	dash_timer -= delta
	trail_spawn_timer += delta
	if trail_spawn_timer >= 0.035:
		trail_spawn_timer = 0.0
		_spawn_dash_trail()

	# Apply deceleration curve — burst at start, slow down toward end
	var progress = clampf(1.0 - (dash_timer / dash_duration), 0.0, 1.0)
	var speed_scale = 1.0 - pow(progress, dash_decel_power)
	player.velocity = dash_direction * dash_speed * dash_initial_burst * speed_scale

	# Hit enemies during dash (scatter/stun) — max 1 hit per enemy per dash
	if is_instance_valid(player.dash_hitbox_area):
		var bodies = player.dash_hitbox_area.get_overlapping_bodies()
		for body in bodies:
			if not dash_hit_bodies.has(body):
				dash_hit_bodies.append(body)
				if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
					var push_dir = (body.global_position - player.global_position).normalized()
					if body.has_method("apply_stun"):
						body.apply_stun(0.15, push_dir * 280.0)

	if dash_timer <= 0.0:
		is_dashing = false
		player.velocity = Vector2.ZERO
		if is_instance_valid(player.dash_hitbox_area):
			player.dash_hitbox_area.visible = false

func _spawn_dash_trail() -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.get_tree()):
		return

	var capsule = player.get_node_or_null("VisualCapsule") as Polygon2D
	var polygon = capsule.polygon if is_instance_valid(capsule) else PackedVector2Array([-10, -10, -10, -26, 0, -37, 10, -26, 10, -10, 0, 0])
	var pos = capsule.global_position if is_instance_valid(capsule) else player.global_position
	var rot = capsule.global_rotation if is_instance_valid(capsule) else 0.0
	var sc = capsule.global_scale if is_instance_valid(capsule) else Vector2.ONE

	VFXLib.dash_trail(player.get_tree().current_scene, pos, polygon, rot, sc)

	if is_overclock_active:
		var se = player.get_node_or_null("/root/ScreenEffects") as ScreenEffectsNode
		if se:
			se.show_speed_lines(2)

func try_momentum_slash() -> void:
	if not is_dashing:
		return

	is_dashing = false
	if is_instance_valid(player.dash_hitbox_area):
		player.dash_hitbox_area.visible = false

	player.movement.stop_movement_on_cast()
	player.invincibility_timer = 0.15

	var move_dir = dash_direction
	var attack_pos = player.global_position + move_dir * momentum_slash_step_distance

	player.global_position = attack_pos
	player.combat.apply_facing_direction(move_dir)

	var bodies = player.basic_attack_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var knock_dir = (body.global_position - player.global_position).normalized()
			if body.has_method("apply_stun"):
				body.apply_stun(0.15, knock_dir * momentum_slash_knockback)

	player.basic_attack_area.visible = true
	player.basic_attack_area.modulate = Color(1.0, 1.0, 1.0, 0.95)
	var tween = player.create_tween()
	tween.tween_property(player.basic_attack_area, "modulate:a", 0.0, 0.12)
	tween.tween_callback(func():
		if is_instance_valid(player.basic_attack_area):
			player.basic_attack_area.visible = false
	)

# â”€â”€â”€ RIPPER SPIN (formerly Blade Spin) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func perform_blade_spin() -> void:
	if blade_spin_cooldown_timer > 0.0:
		return

	player.movement.stop_movement_on_cast()
	blade_spin_cooldown_timer = blade_spin_cooldown

	var enemies_hit_count: int = 0
	var bodies = player.blade_spin_area.get_overlapping_bodies()

	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			enemies_hit_count += 1
			var knock_dir = (body.global_position - player.global_position).normalized()
			var base_dmg = player.scaled_player_damage(10)
			var is_crit = (randf() < player.crit_chance)
			var final_dmg = base_dmg * (2 if is_crit else 1)

			body.take_damage(final_dmg, is_crit, knock_dir * 380.0)

	var added_marks = 1 if enemies_hit_count == 0 else min(3, enemies_hit_count)
	dagger_marks = min(max_dagger_marks, dagger_marks + added_marks)

	player.combat.hit_impact_occurred.emit(8.0)
	player.apply_hitstop(0.04)

	FloatingText.spawn(player.get_tree().current_scene, "RIPPER SPIN! +%d TAG" % added_marks, player.global_position + Vector2(0, -32), FloatingText.TextType.MARK_DASH)

	if player.spin_tween and player.spin_tween.is_running():
		player.spin_tween.kill()

	if is_overclock_active:
		VFXLib.blade_spin_overclock(player.blade_spin_area)
	else:
		VFXLib.blade_spin_aoe(player.blade_spin_area)

# ─── ECLIPSE SHURIKEN ───────────────────────────────────────────────────────

func perform_eclipse_shuriken() -> void:
	if shuriken_cooldown_timer > 0.0:
		return

	player.movement.stop_movement_on_cast()
	shuriken_cooldown_timer = shuriken_cooldown

	var mouse_pos = player.get_global_mouse_position()
	var base_dir = (mouse_pos - player.global_position).normalized()
	if base_dir == Vector2.ZERO:
		base_dir = Vector2.RIGHT

	player.combat.apply_facing_direction(base_dir)

	var count = 7 if is_overclock_active else 5
	var total_arc_deg = 50.0 if is_overclock_active else 40.0
	var total_arc_rad = deg_to_rad(total_arc_deg)
	var angle_step = total_arc_rad / float(count - 1) if count > 1 else 0.0
	var start_angle = base_dir.angle() - (total_arc_rad / 2.0)

	var ShurikenScript = preload("res://scenes/items/player_shuriken.gd")

	for i in range(count):
		var angle = start_angle + (i * angle_step)
		var dir = Vector2(cos(angle), sin(angle))
		var shuriken = ShurikenScript.new()
		shuriken.global_position = player.global_position + dir * 18.0
		var base_dmg = player.scaled_player_damage(14)
		shuriken.setup(dir, base_dmg, player, is_overclock_active)
		player.get_tree().current_scene.add_child(shuriken)

	if is_instance_valid(player.combat):
		player.combat.hit_impact_occurred.emit(14.0)
	player.apply_hitstop(0.03)

	FloatingText.spawn(player.get_tree().current_scene, "ECLIPSE SHURIKEN!", player.global_position + Vector2(0, -34), FloatingText.TextType.MARK_DASH)

# â”€â”€â”€ BREACH (formerly Enhanced Dash Slash) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func execute_breach(target_or_dir) -> void:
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

	var start_pos = player.global_position
	var end_pos = start_pos + dash_dir * enhanced_dash_distance

	var world = player.get_tree().current_scene

	if is_overclock_active:
		var capsule = player.get_node_or_null("VisualCapsule") as Polygon2D
		if is_instance_valid(capsule):
			VFXLib.breach_ghost(world, start_pos, capsule.polygon, capsule.global_rotation, capsule.global_scale)
		VFXLib.breach_overclock(world, start_pos, end_pos, end_pos)
	else:
		var capsule = player.get_node_or_null("VisualCapsule") as Polygon2D
		if is_instance_valid(capsule):
			VFXLib.breach_ghost(world, start_pos, capsule.polygon, capsule.global_rotation, capsule.global_scale)
		VFXLib.breach_beam(world, start_pos, end_pos)

	player.global_position = end_pos
	VFXLib.breach_impact(world, end_pos)

	var heal_amount = 3 if is_overclock_active else 2
	if player.current_health < player.max_health:
		player.current_health = min(player.max_health, player.current_health + heal_amount)

	blade_spin_cooldown_timer = maxf(0.0, blade_spin_cooldown_timer - 1.0)

	var base_dmg = player.scaled_player_damage(10)
	var final_dmg = base_dmg * 2

	var heal_label = "%d INTEGRITY" % heal_amount
	FloatingText.spawn(player.get_tree().current_scene, "BREACH! +%s" % heal_label, player.global_position + Vector2(0, -32), FloatingText.TextType.MARK_DASH)

	# Gentle camera shake (3.5) to keep core combat loop comfortable
	if is_instance_valid(player.combat):
		player.combat.hit_impact_occurred.emit(3.5)

	var bodies = player.basic_attack_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var knock_dir = (body.global_position - player.global_position).normalized()
			body.take_damage(final_dmg, true, knock_dir * 420.0)

	if is_instance_valid(player.basic_attack_area):
		player.basic_attack_area.visible = false



# â”€â”€â”€ OVERCLOCK â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func perform_ultimate() -> void:
	if overclock_gauge < 1.0 or is_overclock_active:
		return

	player.movement.stop_movement_on_cast()
	overclock_gauge = 0.0
	overclock_active_timer = overclock_duration
	overclock_shockwave_timer = 0.0
	is_overclock_active = true
	player.invincibility_timer = 0.5

	dagger_marks = max_dagger_marks

	player.combat.hit_impact_occurred.emit(11.0)
	player.apply_hitstop(0.08)

	FloatingText.spawn(player.get_tree().current_scene, "OVERCLOCK ACTIVATED!", player.global_position + Vector2(0, -38), FloatingText.TextType.CRIT)

	VFXLib.overclock_activation(player)

	var ae = Engine.get_main_loop().root.get_node_or_null("/root/ArenaEnvironment") as ArenaEnvironmentNode
	if ae: ae.set_overclock_active(true)

	var se = player.get_node_or_null("/root/ScreenEffects") as ScreenEffectsNode
	if se:
		se.shake(12.0)
		se.trigger_ca_flash(0.5, 0.4)
		se.show_speed_lines(8)

func _pulse_overclock_shockwave() -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.get_tree()):
		return

	var center = player.global_position
	var world = player.get_tree().current_scene
	if not is_instance_valid(world):
		return

	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D and enemy.visible:
			var dist = center.distance_to(enemy.global_position)
			if dist <= overclock_shockwave_radius:
				var knock_dir = (enemy.global_position - center).normalized()
				var base_dmg = player.scaled_player_damage(overclock_shockwave_damage)
				var is_crit = randf() < 0.25
				var final_dmg = base_dmg * (2 if is_crit else 1)
				enemy.take_damage(final_dmg, is_crit, knock_dir * overclock_shockwave_knockback)

				if is_instance_valid(player.bot_controller) and player.bot_controller.has_method("record_damage_dealt"):
					player.bot_controller.record_damage_dealt(final_dmg)

				if player.current_health < player.max_health:
					var heal = int(round(final_dmg * 0.15))
					if heal > 0:
						player.current_health += heal
						FloatingText.spawn(world, "+%d" % heal, player.global_position + Vector2(0, -18), FloatingText.TextType.HEAL)

	VFXLib.overclock_shockwave_pulse(world, center, overclock_shockwave_radius)

	if is_instance_valid(player.combat):
		player.combat.hit_impact_occurred.emit(8.0)

	var se = player.get_node_or_null("/root/ScreenEffects") as ScreenEffectsNode
	if se:
		se.shake(6.0)
		se.trigger_ca_flash(0.15, 0.3)

func fire_cyber_wave(dir: Vector2) -> void:
	if is_instance_valid(player.combat):
		player.combat.hit_impact_occurred.emit(13.0)
	if player.CYBER_WAVE_SCENE:
		var wave_inst = player.CYBER_WAVE_SCENE.instantiate() as Node2D
		if is_instance_valid(wave_inst):
			wave_inst.global_position = player.global_position + dir * cyber_wave_spawn_offset
			var wave_dmg = player.scaled_player_damage(20)
			var is_crit = randf() < 0.25
			if is_crit:
				wave_dmg *= 2
			if wave_inst.has_method("setup"):
				wave_inst.setup(dir, wave_dmg, player)
			player.get_tree().current_scene.add_child(wave_inst)

# â”€â”€â”€ OVERCLOCK CELL (formerly Energy Orb) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func add_overclock_cell(fill_amount: float = 0.15) -> void:
	overclock_gauge += fill_amount
	if overclock_gauge >= 1.0:
		FloatingText.spawn(player.get_tree().current_scene, "OVERCLOCK STANDBY", player.global_position + Vector2(0, -28), FloatingText.TextType.MARK_DASH)

# â”€â”€â”€ COMBO GAUGE BURST â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

func add_combo_gauge_burst(tier: int) -> void:
	if tier < 0 or tier >= combo_gauge_burst.size():
		return
	var burst = combo_gauge_burst[tier]
	if burst > 0.0:
		overclock_gauge += burst
