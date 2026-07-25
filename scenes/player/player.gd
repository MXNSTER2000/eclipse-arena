class_name Player
extends CharacterBody2D

## Emitted whenever health updates.
signal health_changed(current_health: int, max_health: int)
## Emitted when player health reaches zero.
signal player_died
## Emitted whenever dash charges update.
signal dash_charges_updated(current_charges: int, max_charges: int, recharge_progress: float)
## Emitted whenever Lam's dagger marks update.
signal dagger_marks_changed(current_marks: int, max_marks: int)
## Emitted every frame while Blade Spin (Skill 2) is on cooldown.
signal blade_spin_cooldown_updated(current_cooldown: float, max_cooldown: float)
## Emitted every frame for Skill 3 / Ultimate cooldown and active duration.
signal ultimate_cooldown_updated(current_cooldown: float, max_cooldown: float, active_time_left: float)
## Emitted when player right-clicks to move (target position).
signal right_click_moved(target_position: Vector2)
## Emitted on hit impact for screen shake camera juice.
signal hit_impact_occurred(intensity: float)

const CYBER_WAVE_SCENE = preload("res://scenes/items/cyber_wave.tscn")
const CYBER_ORB_SCENE = preload("res://scenes/items/cyber_orb.tscn")

@export var max_health: int = 100
@export var current_health: int = 100:
	set(val):
		current_health = clampi(val, 0, max_health)
		health_changed.emit(current_health, max_health)

@export var max_speed: float = 250.0
@export var base_attack_damage: int = 35
@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.25

var attack_damage_multiplier: float = 1.0

# Skill 1: Utility Dash (3 Charges, 0 Damage)
@export var max_dash_charges: int = 3
@export var dash_recharge_time: float = 2.0
@export var dash_speed: float = 500.0
@export var dash_duration: float = 0.12

var current_dash_charges: int = 3:
	set(val):
		current_dash_charges = clampi(val, 0, max_dash_charges)
		dash_charges_updated.emit(current_dash_charges, max_dash_charges, dash_recharge_timer / dash_recharge_time)

var dash_recharge_timer: float = 0.0

# Skill 2: Lam Blade Spin & Dagger Marks Reset Loop
@export var max_dagger_marks: int = 3
@export var blade_spin_cooldown: float = 5.0

var dagger_marks: int = 0:
	set(val):
		dagger_marks = clampi(val, 0, max_dagger_marks)
		dagger_marks_changed.emit(dagger_marks, max_dagger_marks)
		_update_charge_visuals()

var blade_spin_cooldown_timer: float = 0.0

# Skill 3 / Ultimate: Cyber Overclock Mode (Hyper Awakening)
@export var ultimate_cooldown: float = 15.0
var ultimate_cooldown_timer: float = 0.0
var overclock_duration: float = 6.0
var overclock_active_timer: float = 0.0
var is_overclock_active: bool = false

@onready var basic_attack_area: Area2D = $IsoGroundContainer/BasicAttackArea
@onready var blade_spin_area: Area2D = $IsoGroundContainer/BladeSpinArea
@onready var dash_hitbox_area: Area2D = $DashHitboxArea
@onready var charge_container: Node2D = $ChargeVisuals
@onready var facing_indicator: Node2D = $FacingIndicator

var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var attack_tween: Tween = null
var spin_tween: Tween = null
var invincibility_timer: float = 0.0
var trail_spawn_timer: float = 0.0

# Parry Stance & Perfect Guard State
var is_parrying: bool = false
var is_parrying_successful: bool = false
var parry_window_timer: float = 0.0
var parry_cooldown_timer: float = 0.0
var parry_punish_timer: float = 0.0

# Basic Attack 3-Hit Combo State
var is_attacking: bool = false
var attack_timer: float = 0.0
var attack_duration: float = 0.14
var attack_cooldown_timer: float = 0.0
var attack_cooldown: float = 0.22
var combo_step: int = 0 # 0: Quick Slash, 1: Reverse Cleave, 2: Heavy Spin Finisher
var combo_reset_timer: float = 0.0
var attack_facing_direction: Vector2 = Vector2.RIGHT
var basic_finisher_aoe_radius: float = 115.0

# Click to Move & Mobile Analog variables
var target_move_position: Vector2 = Vector2.ZERO
var is_moving_to_target: bool = false
var move_arrival_threshold: float = 8.0
var analog_input_vector: Vector2 = Vector2.ZERO

func _ready() -> void:
	add_to_group("player")
	basic_attack_area.monitoring = true
	blade_spin_area.monitoring = true
	dash_hitbox_area.monitoring = true
	basic_attack_area.visible = false
	blade_spin_area.visible = false
	dash_hitbox_area.visible = false
	current_dash_charges = max_dash_charges
	dagger_marks = 0
	_update_charge_visuals()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("basic_attack"):
		if is_dashing:
			_try_momentum_slash()
		elif attack_cooldown_timer <= 0.0:
			_perform_basic_attack()
	elif event.is_action_pressed("dash"):
		if not is_dashing and current_dash_charges > 0:
			_start_dash()
	elif event.is_action_pressed("skill_blade_spin"):
		if not is_dashing and blade_spin_cooldown_timer <= 0.0:
			_perform_blade_spin()
	elif event.is_action_pressed("skill_nova") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_E or event.keycode == KEY_3)):
		if not is_dashing and ultimate_cooldown_timer <= 0.0:
			_perform_ultimate()
	elif (InputMap.has_action("parry") and event.is_action_pressed("parry")) or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F):
		_perform_parry()
	elif event.is_action_pressed("move_click"):
		_set_move_target(get_global_mouse_position())

func _process(_delta: float) -> void:
	# Continuous Right-Click Hold to Move
	if Input.is_action_pressed("move_click") and not is_dashing and not is_attacking:
		_set_move_target(get_global_mouse_position())

	# Continuous Left-Click Hold to Attack
	if Input.is_action_pressed("basic_attack"):
		if is_dashing:
			_try_momentum_slash()
		elif attack_cooldown_timer <= 0.0:
			_perform_basic_attack()

	if is_attacking:
		_apply_facing_direction(attack_facing_direction)
		return

	# Aim attack arc and facing indicator toward mouse position when not attacking
	var mouse_pos = get_global_mouse_position()
	var facing_dir = (mouse_pos - global_position).normalized()
	_apply_facing_direction(facing_dir)

func _physics_process(delta: float) -> void:
	if invincibility_timer > 0.0:
		invincibility_timer -= delta

	# Combo reset window handling
	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_step = 0

	# Cyber Overclock Mode handling
	if overclock_active_timer > 0.0:
		overclock_active_timer -= delta
		is_overclock_active = true
		if overclock_active_timer <= 0.0:
			is_overclock_active = false
			modulate = Color.WHITE
			FloatingText.spawn(get_tree().current_scene, "OVERCLOCK ENDED", global_position + Vector2(0, -32), FloatingText.TextType.NORMAL)
	else:
		is_overclock_active = false

	# Ultimate Cooldown System
	if ultimate_cooldown_timer > 0.0:
		ultimate_cooldown_timer -= delta
		ultimate_cooldown_updated.emit(ultimate_cooldown_timer, ultimate_cooldown, overclock_active_timer)
	else:
		ultimate_cooldown_updated.emit(0.0, ultimate_cooldown, overclock_active_timer)

	# Utility Dash Charge Recharge System
	if current_dash_charges < max_dash_charges:
		dash_recharge_timer += delta
		if dash_recharge_timer >= dash_recharge_time:
			dash_recharge_timer = 0.0
			current_dash_charges += 1
		else:
			dash_charges_updated.emit(current_dash_charges, max_dash_charges, dash_recharge_timer / dash_recharge_time)
	else:
		dash_charges_updated.emit(current_dash_charges, max_dash_charges, 1.0)

	# Blade Spin Cooldown System
	if blade_spin_cooldown_timer > 0.0:
		var cd_mult: float = 1.30 if combo_tier >= 4 else 1.0
		blade_spin_cooldown_timer = maxf(0.0, blade_spin_cooldown_timer - delta * cd_mult)
		blade_spin_cooldown_updated.emit(blade_spin_cooldown_timer, blade_spin_cooldown)
	else:
		blade_spin_cooldown_updated.emit(0.0, blade_spin_cooldown)

	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta

	# Parry Stance Timers
	if parry_window_timer > 0.0:
		parry_window_timer -= delta
		if parry_window_timer <= 0.0:
			is_parrying = false
			parry_punish_timer = 0.3

	if parry_punish_timer > 0.0:
		parry_punish_timer -= delta

	if parry_cooldown_timer > 0.0:
		parry_cooldown_timer -= delta

	if is_dashing:
		_process_dash(delta)
		return

	if is_attacking:
		_process_attack_pause(delta)
		return

	_handle_movement()

func _process_attack_pause(delta: float) -> void:
	attack_timer -= delta
	velocity = velocity.move_toward(Vector2.ZERO, max_speed * 15.0 * delta)
	move_and_slide()
	if attack_timer <= 0.0:
		is_attacking = false

func take_damage(amount: int, knockback_vector: Vector2 = Vector2.ZERO, attacker_source = null) -> bool:
	if is_dashing or invincibility_timer > 0.0:
		return false

	if is_parrying and parry_window_timer > 0.0:
		_execute_perfect_parry(attacker_source)
		return false

	invincibility_timer = 0.4
	current_health -= amount
	
	if knockback_vector != Vector2.ZERO:
		velocity = knockback_vector
		move_and_slide()

	hit_impact_occurred.emit(8.0)
	_apply_hitstop(0.04)
	
	FloatingText.spawn(get_tree().current_scene, "-%d" % amount, global_position + Vector2(0, -22), FloatingText.TextType.CRIT)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(3.0, 0.2, 0.2, 1.0), 0.06)
	tween.tween_property(self, "modulate", Color.WHITE, 0.06)
	
	if current_health <= 0:
		player_died.emit()

	return true

func _set_move_target(target_pos: Vector2) -> void:
	target_move_position = target_pos
	is_moving_to_target = true
	right_click_moved.emit(target_pos)

func _handle_movement() -> void:
	if parry_punish_timer > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var move_spd = max_speed * (1.30 if is_overclock_active else (1.15 if is_flow_active else 1.0))
	if analog_input_vector != Vector2.ZERO:
		is_moving_to_target = false
		velocity = analog_input_vector.normalized() * move_spd
	elif is_moving_to_target:
		var to_target = target_move_position - global_position
		if to_target.length() <= move_arrival_threshold:
			is_moving_to_target = false
			velocity = Vector2.ZERO
		else:
			velocity = to_target.normalized() * move_spd
	else:
		velocity = velocity.move_toward(Vector2.ZERO, move_spd * 10.0 * get_physics_process_delta_time())

	move_and_slide()

func _scaled_player_damage(base_damage: int) -> int:
	return maxi(1, int(round(float(base_damage) * attack_damage_multiplier)))

func _stop_movement_on_cast() -> void:
	is_moving_to_target = false
	target_move_position = global_position
	velocity = Vector2.ZERO

func _find_nearest_target_in_range(range_px: float = 280.0) -> Node2D:
	var nearest: Node2D = null
	var min_dist: float = range_px
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.visible:
			var dist = global_position.distance_to(enemy.global_position)
			if dist < min_dist:
				min_dist = dist
				nearest = enemy
	return nearest

func _is_basic_attack_auto_lock_enabled() -> bool:
	var sm = get_node_or_null("/root/SettingsManager")
	if sm and "basic_attack_auto_lock" in sm:
		return sm.basic_attack_auto_lock

	return true

func _apply_facing_direction(facing_dir: Vector2) -> void:
	if facing_dir.length_squared() <= 0.01:
		return

	attack_facing_direction = facing_dir.normalized()
	var angle = attack_facing_direction.angle()
	basic_attack_area.rotation = angle
	if facing_indicator:
		facing_indicator.rotation = angle

func _perform_basic_attack() -> void:
	if is_attacking or attack_cooldown_timer > 0.0:
		return

	_stop_movement_on_cast()
	is_attacking = true

	# Overclock Mode grants +40% faster attack speed, Frenzy (Combo Tier >= 2) grants +20% faster
	var atk_speed_mult: float = 1.0
	if is_overclock_active:
		atk_speed_mult *= 0.60
	if combo_tier >= 2:
		atk_speed_mult *= 0.80

	var cur_cooldown = attack_cooldown * atk_speed_mult
	var cur_duration = attack_duration * atk_speed_mult
	attack_timer = cur_duration
	attack_cooldown_timer = cur_cooldown

	# TARGET-LOCK MAGNET: Auto-aim & Magnet step toward nearest enemy when enabled.
	var nearest_enemy = _find_nearest_target_in_range(300.0) if _is_basic_attack_auto_lock_enabled() else null
	var facing_dir: Vector2
	if is_instance_valid(nearest_enemy):
		facing_dir = (nearest_enemy.global_position - global_position).normalized()
		# Magnet step 24px towards nearest target
		global_position += facing_dir * 24.0
	else:
		var mouse_pos = get_global_mouse_position()
		facing_dir = (mouse_pos - global_position).normalized()

	_apply_facing_direction(facing_dir)

	# LAM CORE LOOP: If player has Dagger Marks, execute Enhanced Dash-Slash!
	if dagger_marks > 0:
		_execute_lam_enhanced_dash_slash(facing_dir)
		return

	# Fire Cyber Shockwave Wave during Cyber Overclock Mode
	if is_overclock_active:
		_fire_cyber_wave(facing_dir)

	# 3-HIT COMBO BASIC ATTACK LOGIC
	var damage_multiplier: float = 1.0
	var is_finisher: bool = false

	match combo_step:
		0:
			damage_multiplier = 1.0
			attack_duration = 0.12
		1:
			damage_multiplier = 1.25
			attack_duration = 0.14
		2:
			damage_multiplier = 1.85
			is_finisher = true
			attack_duration = 0.18

	combo_step = (combo_step + 1) % 3
	combo_reset_timer = 1.0

	# Area damage detection. Hits 1-2 use the directional cleave, hit 3 uses a radial AoE.
	var bodies: Array = []
	if is_finisher:
		var aoe_query = PhysicsShapeQueryParameters2D.new()
		var circle_shape = CircleShape2D.new()
		circle_shape.radius = basic_finisher_aoe_radius
		aoe_query.shape = circle_shape
		aoe_query.transform = Transform2D(0.0, global_position)
		aoe_query.collision_mask = basic_attack_area.collision_mask
		aoe_query.collide_with_bodies = true
		aoe_query.collide_with_areas = false

		var aoe_results = get_world_2d().direct_space_state.intersect_shape(aoe_query)
		for res in aoe_results:
			var collider = res.get("collider")
			if collider and not bodies.has(collider):
				bodies.append(collider)
	else:
		bodies = basic_attack_area.get_overlapping_bodies()

	var col_poly = basic_attack_area.get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
	if not is_finisher and col_poly and col_poly.polygon.size() > 0:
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
			var knock_dir = (body.global_position - global_position).normalized()
			var base_dmg = _scaled_player_damage(int(round(base_attack_damage * damage_multiplier)))
			var is_crit = is_finisher or (randf() < crit_chance)
			var final_dmg = base_dmg * (2 if is_crit else 1)

			body.take_damage(final_dmg, is_crit, knock_dir * (380.0 if is_finisher else 240.0))
			hit_impact_occurred.emit(7.0 if is_finisher else 4.0)

			# Bloodlust (Combo Tier >= 3) Heal 1 HP per hit
			if combo_tier >= 3 and current_health < max_health:
				current_health = min(max_health, current_health + 1)
				FloatingText.spawn(get_tree().current_scene, "+1 HP", global_position + Vector2(0, -18), FloatingText.TextType.HEAL)

			# Lifesteal during Overclock Mode
			if is_overclock_active and current_health < max_health:
				var heal = int(round(final_dmg * 0.15))
				if heal > 0:
					current_health += heal
					FloatingText.spawn(get_tree().current_scene, "+%d" % heal, global_position + Vector2(0, -18), FloatingText.TextType.HEAL)

	# 3rd Hit Finisher is a radial AoE burst.
	if is_finisher:
		_apply_hitstop(0.04)

	if attack_tween and attack_tween.is_running():
		attack_tween.kill()

	basic_attack_area.visible = false
	blade_spin_area.visible = false

	attack_tween = create_tween()
	if is_finisher:
		# Visual flash for the 3rd-hit AoE finisher.
		var finisher_visual_scale = basic_finisher_aoe_radius / 190.0
		blade_spin_area.visible = true
		blade_spin_area.scale = Vector2(finisher_visual_scale * 0.45, finisher_visual_scale * 0.45)
		blade_spin_area.modulate = Color(1.0, 0.0, 0.8, 0.95)

		if spin_tween and spin_tween.is_running():
			spin_tween.kill()

		attack_tween.set_parallel(true)
		attack_tween.tween_property(blade_spin_area, "scale", Vector2(finisher_visual_scale, finisher_visual_scale), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		attack_tween.tween_property(blade_spin_area, "modulate:a", 0.0, 0.16)
		attack_tween.chain().tween_callback(func():
			blade_spin_area.visible = false
			blade_spin_area.scale = Vector2.ONE
		)
	else:
		# Visual flash for normal directional cleaves.
		basic_attack_area.visible = true
		if is_overclock_active:
			basic_attack_area.modulate = Color(1.0, 0.85, 0.1, 0.95)
		else:
			basic_attack_area.modulate = Color(0.0, 0.95, 1.0, 0.90)

		attack_tween.tween_property(basic_attack_area, "modulate:a", 0.0, 0.14)
		attack_tween.tween_callback(func():
			basic_attack_area.visible = false
		)

func _fire_cyber_wave(dir: Vector2) -> void:
	if CYBER_WAVE_SCENE:
		var wave_inst = CYBER_WAVE_SCENE.instantiate() as Node2D
		if is_instance_valid(wave_inst):
			wave_inst.global_position = global_position + dir * 20.0
			if wave_inst.has_method("setup"):
				wave_inst.setup(dir, _scaled_player_damage(45), self)
			get_tree().current_scene.add_child(wave_inst)

func _execute_lam_enhanced_dash_slash(facing_dir: Vector2) -> void:
	dagger_marks -= 1
	
	# Find target enemy to dash behind
	var target_enemy: Enemy = null
	var min_dist: float = 99999.0
	var bodies = blade_spin_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy:
			var dist = global_position.distance_to(body.global_position)
			if dist < min_dist:
				min_dist = dist
				target_enemy = body
				
	if target_enemy == null:
		var enemies = get_tree().get_nodes_in_group("enemies")
		for e in enemies:
			if e is Enemy:
				var dist = global_position.distance_to(e.global_position)
				if dist < 360.0 and dist < min_dist:
					min_dist = dist
					target_enemy = e

	# Teleport/Dash behind target enemy or forward
	var dash_dmg = _scaled_player_damage(60)
	if target_enemy:
		var dash_behind_pos = target_enemy.global_position + (target_enemy.global_position - global_position).normalized() * 32.0
		var slash_dir = (target_enemy.global_position - global_position).normalized()
		global_position = dash_behind_pos
		target_enemy.take_damage(dash_dmg, true, slash_dir * 400.0)
		hit_impact_occurred.emit(8.0)
	else:
		global_position += facing_dir * 130.0

	# Lam HP Heal & Cooldown Reset Loop
	var heal_val = 5 if is_overclock_active else 3
	if current_health < max_health:
		current_health += heal_val
		FloatingText.spawn(get_tree().current_scene, "+%d HP" % heal_val, global_position + Vector2(0, -26), FloatingText.TextType.HEAL)

	blade_spin_cooldown_timer = maxf(0.0, blade_spin_cooldown_timer - 1.0)
	_spawn_dash_trail_ghost()
	_apply_hitstop(0.04)

	# Visual flash for Enhanced Dash Slash
	basic_attack_area.visible = true
	basic_attack_area.modulate = Color(0.0, 0.95, 1.0, 1.0)
	
	if attack_tween and attack_tween.is_running():
		attack_tween.kill()
		
	attack_tween = create_tween()
	attack_tween.tween_property(basic_attack_area, "modulate:a", 0.0, 0.12)
	attack_tween.tween_callback(func():
		basic_attack_area.visible = false
	)

func _perform_blade_spin() -> void:
	if blade_spin_cooldown_timer > 0.0:
		return
		
	_stop_movement_on_cast()
	is_attacking = true
	attack_timer = 0.15
	blade_spin_cooldown_timer = blade_spin_cooldown
	_apply_hitstop(0.05)
	
	var enemies_hit_count: int = 0
	var bodies = blade_spin_area.get_overlapping_bodies()
	
	var query = PhysicsShapeQueryParameters2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 190.0
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 2
	
	var results = get_world_2d().direct_space_state.intersect_shape(query)
	for res in results:
		var collider = res.get("collider")
		if collider and not bodies.has(collider):
			bodies.append(collider)

	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var spin_dmg = _scaled_player_damage(45)
			body.take_damage(spin_dmg, false)
			enemies_hit_count += 1

	# Grant Dagger Marks based on enemies hit (1 to 3 marks)
	if enemies_hit_count > 0:
		dagger_marks = min(max_dagger_marks, dagger_marks + min(3, enemies_hit_count))
		FloatingText.spawn(get_tree().current_scene, "%d MARKS READY!" % dagger_marks, global_position + Vector2(0, -24), FloatingText.TextType.MARK_DASH)
	else:
		dagger_marks = min(max_dagger_marks, dagger_marks + 1)

	blade_spin_area.visible = true
	blade_spin_area.modulate = Color(0.0, 0.95, 1.0, 0.95)
	blade_spin_area.scale = Vector2(0.3, 0.3)
	
	if spin_tween and spin_tween.is_running():
		spin_tween.kill()
		
	spin_tween = create_tween()
	spin_tween.set_parallel(true)
	spin_tween.tween_property(blade_spin_area, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spin_tween.tween_property(blade_spin_area, "modulate:a", 0.0, 0.22)
	spin_tween.chain().tween_callback(func():
		blade_spin_area.visible = false
	)

func _perform_ultimate() -> void:
	if ultimate_cooldown_timer > 0.0:
		return
		
	_stop_movement_on_cast()
	ultimate_cooldown_timer = ultimate_cooldown
	overclock_active_timer = overclock_duration
	is_overclock_active = true
	invincibility_timer = 0.5
	
	# Instantly fill Dagger Marks to 3 on Ultimate cast!
	dagger_marks = max_dagger_marks
	
	hit_impact_occurred.emit(10.0)
	_apply_hitstop(0.08)
	
	FloatingText.spawn(get_tree().current_scene, "CYBER OVERCLOCK ACTIVATED!", global_position + Vector2(0, -38), FloatingText.TextType.CRIT)
	
	# Electric Cyan Aura animation
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(0.2, 1.5, 2.0, 1.0), 0.15)
	tween.tween_property(self, "modulate", Color(0.8, 1.2, 1.5, 1.0), 0.35)

func _start_dash() -> void:
	if current_dash_charges <= 0:
		return
		
	_stop_movement_on_cast()
	current_dash_charges -= 1
	var mouse_pos = get_global_mouse_position()
	var move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if move_input != Vector2.ZERO:
		dash_direction = move_input.normalized()
	else:
		dash_direction = (mouse_pos - global_position).normalized()
		if dash_direction == Vector2.RIGHT or dash_direction == Vector2.ZERO:
			dash_direction = (mouse_pos - global_position).normalized()

	is_dashing = true
	is_attacking = false
	invincibility_timer = 0.15
	dash_timer = dash_duration
	trail_spawn_timer = 0.0
	_spawn_dash_trail_ghost()

func _process_dash(delta: float) -> void:
	dash_timer -= delta
	velocity = dash_direction * dash_speed
	move_and_slide()

	if dash_hitbox_area:
		dash_hitbox_area.rotation = dash_direction.angle()
		var right_vec = Vector2(-dash_direction.y, dash_direction.x)
		var bodies = dash_hitbox_area.get_overlapping_bodies()
		for body in bodies:
			if body != self and (body.is_in_group("enemies") or body is Enemy):
				var to_enemy = body.global_position - global_position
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
		_end_dash()

func _spawn_dash_trail_ghost() -> void:
	var scene = get_tree().current_scene
	if not is_instance_valid(scene):
		return
		
	var ghost = Node2D.new()
	ghost.global_position = global_position
	ghost.z_index = z_index - 1
	
	var cape = get_node_or_null("Cape") as Polygon2D
	var capsule = get_node_or_null("VisualCapsule") as Polygon2D
	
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

func _end_dash() -> void:
	is_dashing = false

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
			pip.visible = (i < dagger_marks)
			pip.modulate = Color(0.0, 0.95, 1.0, 1.0)

var is_flow_active: bool = false
var combo_tier: int = 0 # 0: None, 1: Flow (5), 2: Frenzy (10), 3: Bloodlust (15), 4: Overdrive (25), 5: Untouchable (50)

func set_flow_buff(active: bool) -> void:
	if active:
		update_combo_tier(5)
	else:
		update_combo_tier(0)

func update_combo_tier(count: int) -> void:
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

	is_flow_active = (combo_tier >= 1)

	if old_tier != combo_tier and combo_tier > 0:
		var banner = ""
		match combo_tier:
			1: banner = "FLOW STATE ACTIVE! (+15% SPEED)"
			2: banner = "FRENZY! (+20% ATK SPEED)"
			3: banner = "BLOODLUST! (LIFESTEAL PER HIT)"
			4: banner = "OVERDRIVE! (-30% SKILL CD)"
			5: banner = "UNTOUCHABLE! (INVINCIBILITY ON KILL)"
		FloatingText.spawn(get_tree().current_scene, banner, global_position + Vector2(0, -36), FloatingText.TextType.MARK_DASH)
	
	if combo_tier == 5:
		invincibility_timer = maxf(invincibility_timer, 0.1)

func add_energy_orb(ratio: float = 0.20) -> void:
	if ultimate_cooldown_timer > 0.0:
		var cd_reduction = ultimate_cooldown * ratio
		ultimate_cooldown_timer = maxf(0.0, ultimate_cooldown_timer - cd_reduction)
		FloatingText.spawn(get_tree().current_scene, "+OVERCLOCK CD", global_position + Vector2(0, -28), FloatingText.TextType.MARK_DASH)
	else:
		FloatingText.spawn(get_tree().current_scene, "OVERCLOCK READY!", global_position + Vector2(0, -28), FloatingText.TextType.MARK_DASH)

func _try_momentum_slash() -> void:
	if not is_dashing or current_dash_charges <= 0:
		return

	current_dash_charges -= 1
	is_dashing = false
	invincibility_timer = 0.0
	
	var attack_dir = dash_direction
	if analog_input_vector != Vector2.ZERO:
		attack_dir = analog_input_vector.normalized()
	else:
		var mouse_pos = get_global_mouse_position()
		if mouse_pos.distance_to(global_position) > 10.0:
			attack_dir = (mouse_pos - global_position).normalized()

	_apply_facing_direction(attack_dir)
	global_position += attack_dir * 36.0
	
	var base_dmg = _scaled_player_damage(int(round(base_attack_damage * 1.5)))
	var is_crit = (randf() < crit_chance * 1.5)
	var final_dmg = base_dmg * (2 if is_crit else 1)

	FloatingText.spawn(get_tree().current_scene, "MOMENTUM SLASH!", global_position + Vector2(0, -32), FloatingText.TextType.CRIT)
	hit_impact_occurred.emit(8.0)

	var bodies = basic_attack_area.get_overlapping_bodies()
	for body in bodies:
		if body is Enemy or (body.is_in_group("enemies") and body.has_method("take_damage")):
			var knock_dir = (body.global_position - global_position).normalized()
			body.take_damage(final_dmg, is_crit, knock_dir * 450.0)
			if combo_tier >= 3 and current_health < max_health:
				current_health = min(max_health, current_health + 1)

	basic_attack_area.visible = true
	basic_attack_area.modulate = Color(1.0, 0.4, 0.0, 0.95)
	var tween = create_tween()
	tween.tween_property(basic_attack_area, "modulate:a", 0.0, 0.16)
	tween.tween_callback(func(): basic_attack_area.visible = false)

	attack_cooldown_timer = 0.15

func _perform_parry() -> void:
	if is_dashing or is_parrying or parry_cooldown_timer > 0.0 or parry_punish_timer > 0.0:
		return
		
	# Check if an executable low-HP enemy is nearby first!
	var exec_target = _find_executable_enemy_in_range(120.0)
	if is_instance_valid(exec_target):
		_perform_execution(exec_target)
		return

	_stop_movement_on_cast()
	is_parrying = true
	parry_window_timer = 0.20
	parry_cooldown_timer = 0.60
	
	FloatingText.spawn(get_tree().current_scene, "PARRY STANCE", global_position + Vector2(0, -28), FloatingText.TextType.NORMAL)
	
	var aura = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in range(8):
		var a = i * (TAU / 8)
		pts.append(Vector2(cos(a), sin(a)) * 24.0)
	aura.polygon = pts
	aura.color = Color(0.2, 1.0, 0.8, 0.5)
	aura.position = Vector2.ZERO
	add_child(aura)
	
	var tween = aura.create_tween()
	tween.tween_property(aura, "scale", Vector2(1.4, 1.4), 0.2)
	tween.parallel().tween_property(aura, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(aura.queue_free)

func _execute_perfect_parry(_attacker_source = null) -> void:
	is_parrying = false
	is_parrying_successful = true
	parry_window_timer = 0.0
	invincibility_timer = 0.4
	
	# Grant +1 Dagger Mark
	dagger_marks = min(max_dagger_marks, dagger_marks + 1)
	
	hit_impact_occurred.emit(10.0)
	_apply_hitstop(0.08)
	
	FloatingText.spawn(get_tree().current_scene, "PERFECT PARRY! +1 MARK", global_position + Vector2(0, -36), FloatingText.TextType.MARK_DASH)
	
	var ring = Line2D.new()
	var points = PackedVector2Array()
	for i in range(13):
		var angle = i * (TAU / 12)
		points.append(Vector2(cos(angle), sin(angle)) * 12.0)
	ring.points = points
	ring.width = 4.0
	ring.default_color = Color(0.0, 1.0, 0.9, 0.95)
	ring.global_position = global_position
	get_tree().current_scene.add_child(ring)
	
	var tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(3.0, 1.5), 0.20)
	tween.tween_property(ring, "modulate:a", 0.0, 0.20)
	tween.chain().tween_callback(ring.queue_free)
	
	# Stun nearby enemies in 180px radius
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.visible:
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= 180.0:
				var push_dir = (enemy.global_position - global_position).normalized()
				if enemy.has_method("apply_stun"):
					enemy.apply_stun(1.0, push_dir * 350.0)

	var timer = get_tree().create_timer(0.3)
	timer.timeout.connect(func(): is_parrying_successful = false)

func _find_executable_enemy_in_range(range_px: float = 120.0) -> Node2D:
	var nearest: Node2D = null
	var min_dist: float = range_px
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.visible:
			var max_hp = enemy.get("max_health") if "max_health" in enemy else (enemy.get("health") if "health" in enemy else 2)
			var cur_hp = enemy.get("health") if "health" in enemy else (enemy.get("current_health") if "current_health" in enemy else 0)
			if cur_hp > 0 and (cur_hp <= maxi(1, int(round(float(max_hp) * 0.25))) or cur_hp <= 5) and max_hp > 5:
				var dist = global_position.distance_to(enemy.global_position)
				if dist < min_dist:
					min_dist = dist
					nearest = enemy
	return nearest

func _perform_execution(target: Node2D) -> void:
	if not is_instance_valid(target):
		return

	_stop_movement_on_cast()
	invincibility_timer = 0.6
	
	global_position = target.global_position - (target.global_position - global_position).normalized() * 16.0
	
	hit_impact_occurred.emit(12.0)
	_apply_hitstop(0.12)
	
	FloatingText.spawn(get_tree().current_scene, "EXECUTION FINISHER!", global_position + Vector2(0, -40), FloatingText.TextType.CRIT)

	if target.has_method("take_damage"):
		target.take_damage(999, true)

	var orb = CYBER_ORB_SCENE.instantiate()
	orb.global_position = target.global_position
	orb.type = CyberOrb.OrbType.HEALTH if randf() < 0.5 else CyberOrb.OrbType.ENERGY
	get_tree().current_scene.call_deferred("add_child", orb)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy != target and enemy.visible:
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= 220.0:
				var fear_dir = (enemy.global_position - global_position).normalized()
				if enemy.has_method("apply_stun"):
					enemy.apply_stun(1.0, fear_dir * 400.0)
