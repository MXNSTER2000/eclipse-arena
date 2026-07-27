class_name SkillDebugGizmo
extends Node2D

@export var show_debug_gizmos: bool = true
@export var default_font: Font = null

@onready var player: Player = owner as Player

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		show_debug_gizmos = not show_debug_gizmos
		queue_redraw()
		var state_str = "ENABLED" if show_debug_gizmos else "DISABLED"
		if is_instance_valid(player):
			FloatingText.spawn(player.get_tree().current_scene, "DEBUG GIZMOS (ISO 2:1) %s (F3)" % state_str, player.global_position + Vector2(0, -45), FloatingText.TextType.MARK_DASH)

func _process(_delta: float) -> void:
	if show_debug_gizmos:
		queue_redraw()

func _draw() -> void:
	if not show_debug_gizmos or not is_instance_valid(player):
		return

	var facing_dir = Vector2.RIGHT
	if is_instance_valid(player.combat) and player.combat.attack_facing_direction != Vector2.ZERO:
		facing_dir = player.combat.attack_facing_direction.normalized()

	# 0. Player FSM State Machine Display
	var state_name = "UNKNOWN"
	var state_color = Color(0.9, 0.9, 0.95, 1.0)
	if "current_state" in player:
		match player.current_state:
			Player.State.IDLE:
				state_name = "IDLE"
				state_color = Color(0.7, 0.9, 1.0, 0.95)
			Player.State.MOVING:
				state_name = "MOVING"
				state_color = Color(0.2, 1.0, 0.5, 0.95)
			Player.State.ATTACKING:
				state_name = "ATTACKING"
				state_color = Color(1.0, 0.3, 0.3, 0.95)
			Player.State.DASHING:
				state_name = "DASHING"
				state_color = Color(0.0, 0.95, 1.0, 0.95)
			Player.State.PARRYING:
				state_name = "PARRYING"
				state_color = Color(1.0, 0.85, 0.1, 0.95)
			Player.State.EXECUTING:
				state_name = "EXECUTING"
				state_color = Color(1.0, 0.2, 0.85, 0.95)
			Player.State.STUNNED:
				state_name = "STUNNED"
				state_color = Color(0.6, 0.6, 0.6, 0.95)

	_draw_debug_label("FSM STATE: %s" % state_name, Vector2(-45, -55), state_color)

	# 1. Blade Spin Radius (Cyan Isometric Ellipse)
	if is_instance_valid(player.skills):
		var spin_r = player.skills.blade_spin_radius
		_draw_iso_circle(Vector2.ZERO, spin_r, Color(0.0, 0.95, 1.0, 0.75), 2.0)
		_draw_debug_label("Blade Spin [%dpx]" % int(spin_r), _iso_pos(Vector2(0, -spin_r - 12)), Color(0.0, 0.95, 1.0, 0.95))

	# 2. Enhanced Dash Search Range & Travel Vector (Purple Isometric Ellipse & Line)
	if is_instance_valid(player.skills):
		var search_r = player.skills.enhanced_dash_target_range
		var dash_dist = player.skills.enhanced_dash_distance
		_draw_iso_circle(Vector2.ZERO, search_r, Color(0.65, 0.2, 1.0, 0.45), 1.5, 48)
		_draw_debug_label("Enhanced Dash Target [%dpx]" % int(search_r), _iso_pos(Vector2(0, search_r + 20)), Color(0.75, 0.3, 1.0, 0.85))

		var dash_target_pos = facing_dir * dash_dist
		_draw_iso_line(Vector2.ZERO, dash_target_pos, Color(0.8, 0.2, 1.0, 0.85), 2.5)
		draw_circle(_iso_pos(dash_target_pos), 4.0, Color(0.9, 0.4, 1.0, 0.9))

	# 3. Basic Attack Finisher AoE Radius & Directional Arc (Magenta Isometric)
	if is_instance_valid(player.combat):
		var finisher_r = player.combat.basic_finisher_aoe_radius
		_draw_iso_circle(Vector2.ZERO, finisher_r, Color(1.0, 0.0, 0.8, 0.55), 1.5)
		_draw_debug_label("Finisher AoE [%dpx]" % int(finisher_r), _iso_pos(Vector2(finisher_r + 12, 0)), Color(1.0, 0.2, 0.85, 0.85))

		# Directional Attack Wedge (Arc 90 deg)
		var angle = facing_dir.angle()
		_draw_iso_arc(Vector2.ZERO, 95.0, angle - PI/4, angle + PI/4, Color(1.0, 0.3, 0.5, 0.75), 2.0)
		_draw_iso_line(Vector2.ZERO, facing_dir * 95.0, Color(1.0, 0.3, 0.5, 0.85), 2.0)

	# 4. Parry Stun Radius & Execution Range (Gold & Red Isometric Ellipses)
	if is_instance_valid(player.combat):
		var parry_r: float = 180.0
		var exec_r = player.combat.execution_range
		_draw_iso_circle(Vector2.ZERO, parry_r, Color(1.0, 0.85, 0.1, 0.6), 1.5)
		_draw_debug_label("Parry Stun [%dpx]" % int(parry_r), _iso_pos(Vector2(-parry_r - 90, 0)), Color(1.0, 0.85, 0.1, 0.9))

		_draw_iso_circle(Vector2.ZERO, exec_r, Color(1.0, 0.25, 0.25, 0.75), 2.0)
		_draw_debug_label("Execution [%dpx]" % int(exec_r), _iso_pos(Vector2(0, -exec_r - 12)), Color(1.0, 0.3, 0.3, 0.9))

	# 5. Utility Dash Distance & Momentum Slash Step (Lime Green Isometric Arrow)
	if is_instance_valid(player.skills):
		var dash_len = player.skills.dash_speed * player.skills.dash_duration
		var _momentum_len = player.skills.momentum_slash_step_distance
		var dash_end = facing_dir * dash_len
		_draw_iso_arrow(Vector2.ZERO, dash_end, facing_dir, Color(0.0, 1.0, 0.4, 0.85), 2.0)
		_draw_debug_label("Dash [%dpx]" % int(dash_len), _iso_pos(dash_end) + Vector2(6, -4), Color(0.2, 1.0, 0.5, 0.9))

	# 6. Cyber Wave Projectile Trajectory (Electric Cyan Isometric Line)
	if is_instance_valid(player.skills) and player.skills.is_overclock_active:
		var wave_end = facing_dir * 400.0
		_draw_iso_arrow(Vector2.ZERO, wave_end, facing_dir, Color(0.3, 1.5, 2.0, 0.85), 2.5)
		_draw_debug_label("Cyber Wave [400px]", _iso_pos(wave_end) + Vector2(8, -8), Color(0.4, 1.5, 2.0, 0.95))

func _iso_pos(pos: Vector2) -> Vector2:
	return Vector2(pos.x, pos.y * 0.5)

func _draw_iso_circle(center: Vector2, radius: float, color: Color, width: float = 1.5, segments: int = 32) -> void:
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var angle = (i % segments) * (TAU / segments)
		var pt_2d = center + Vector2(cos(angle) * radius, sin(angle) * radius)
		pts.append(_iso_pos(pt_2d))
	draw_polyline(pts, color, width)

func _draw_iso_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, color: Color, width: float = 1.5, segments: int = 16) -> void:
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var t = float(i) / segments
		var angle = lerpf(start_angle, end_angle, t)
		var pt_2d = center + Vector2(cos(angle) * radius, sin(angle) * radius)
		pts.append(_iso_pos(pt_2d))
	draw_polyline(pts, color, width)

func _draw_iso_line(from_pos: Vector2, to_pos: Vector2, color: Color, width: float = 2.0) -> void:
	draw_line(_iso_pos(from_pos), _iso_pos(to_pos), color, width)

func _draw_iso_arrow(from_pos: Vector2, to_pos: Vector2, dir: Vector2, color: Color, width: float = 2.0) -> void:
	var iso_start = _iso_pos(from_pos)
	var iso_end = _iso_pos(to_pos)
	draw_line(iso_start, iso_end, color, width)

	var iso_dir = _iso_pos(dir).normalized()
	var iso_right = Vector2(-iso_dir.y, iso_dir.x)
	var left = iso_end - iso_dir * 10.0 + iso_right * 5.0
	var right = iso_end - iso_dir * 10.0 - iso_right * 5.0
	draw_line(iso_end, left, color, width)
	draw_line(iso_end, right, color, width)

func _draw_debug_label(text_str: String, pos: Vector2, color: Color) -> void:
	var font = default_font if default_font else ThemeDB.fallback_font
	var font_size = 11
	draw_string(font, pos, text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
