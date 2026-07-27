extends RefCounted
class_name VFXLib

const R = Color(1.0, 1.0, 1.0)
const S = Color(0.85, 0.85, 0.9)
const G = Color(1.0, 0.85, 0.1)
const A = Color(1.0, 0.7, 0.2)
const ER = Color(1.0, 0.15, 0.08)
const HC = Color(0.2, 1.0, 0.8)
const T = Color(1.0, 1.0, 1.0)
const TR = Color(1.0, 0.9, 0.3)

static func _sys() -> VFXSystemNode:
	var s = Engine.get_main_loop()
	if not s: return null
	return s.root.get_node_or_null("/root/VFXSystem") as VFXSystemNode

static func get_state() -> int:
	var s = _sys()
	return s.current_state if s else VFXSystemNode.State.NORMAL

static func resolve(c: Color) -> Color:
	var s = _sys()
	return s.resolve_color(c) if s else c

# ── DASH TRAIL ──────────────────────────────────────────────────────

static func dash_trail(world: Node, position: Vector2, polygon: PackedVector2Array, rotation: float, scale: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_trail(world, polygon, position, rotation, scale, R, 0.5, 0.15)
	else:
		_fallback_ghost(world, position, polygon, rotation, scale, Color(R, 0.5), 0.15, 1.0)

# ── BREACH ──────────────────────────────────────────────────────────

static func breach_ghost(world: Node, position: Vector2, polygon: PackedVector2Array, rotation: float, scale: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_trail(world, polygon, position, rotation, scale, R, 0.5, 0.18)
	else:
		_fallback_ghost(world, position, polygon, rotation, scale, Color(R, 0.5), 0.18, 1.1)

static func breach_beam(world: Node, from: Vector2, to: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_beam(world, from, to, R, 4.0, 0.85, 0.14)
	else:
		_fallback_beam(world, from, to, R, 4.0, 0.85, 0.14)

static func breach_impact(world: Node, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_ring(world, position, 8.0, 2.0, R, 0.85, 0.12, 16)
		s.create_spark_burst(world, position, R, 6)
	else:
		_fallback_ring(world, position, R, 2.0, 0.85, 0.12, 16)

static func breach_overclock(world: Node, from: Vector2, to: Vector2, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_beam(world, from, to, G, 6.0, 0.95, 0.18)
		s.create_ring(world, position, 12.0, 3.0, G, 0.95, 0.16, 20)
		s.create_spark_burst(world, position, G, 10)
	else:
		_fallback_beam(world, from, to, G, 6.0, 0.95, 0.18)
		_fallback_ring(world, position, G, 3.0, 0.95, 0.16, 20)

# ── RIPPER SPIN ─────────────────────────────────────────────────────

static func blade_spin_aoe(area: Area2D, _config_override: Dictionary = {}) -> void:
	area.visible = true
	area.scale = Vector2(0.4, 0.4)
	area.modulate = Color(R, 0.75)
	if area.has_node("VisualSpin"):
		var vs = area.get_node("VisualSpin") as Polygon2D
		if vs:
			vs.modulate = Color(R, 0.65)
		if vs and vs.has_node("InnerSpin"):
			var inner = vs.get_node("InnerSpin") as Polygon2D
			if inner:
				inner.modulate = Color(S, 0.8)
	var tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(area, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(func():
		if is_instance_valid(area):
			area.visible = false
	)

static func blade_spin_overclock(area: Area2D) -> void:
	area.visible = true
	area.scale = Vector2(0.45, 0.45)
	area.modulate = Color(G, 0.85)
	if area.has_node("VisualSpin"):
		var vs = area.get_node("VisualSpin") as Polygon2D
		if vs:
			vs.modulate = Color(G, 0.75)
		if vs and vs.has_node("InnerSpin"):
			var inner = vs.get_node("InnerSpin") as Polygon2D
			if inner:
				inner.modulate = Color(A, 0.9)
	var tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "scale", Vector2(1.3, 1.3), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(area, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(func():
		if is_instance_valid(area):
			area.visible = false
	)

# ── RIPPER CLEAVE ────────────────────────────────────────────────────

static func cleave_hit(area: Area2D, step: int, is_overclock: bool) -> void:
	area.visible = true
	var color = G if is_overclock else R
	var inner_color = A if is_overclock else S
	area.modulate = Color(color, 0.85)
	if area.has_node("VisualSweep"):
		var vs = area.get_node("VisualSweep") as Polygon2D
		if vs:
			vs.modulate = Color(color, 0.75)
		if vs and vs.has_node("InnerSweep"):
			var inner = vs.get_node("InnerSweep") as Polygon2D
			if inner:
				inner.modulate = Color(inner_color, 0.9)
	var scale = 0.6 + step * 0.2
	area.scale = Vector2(scale, scale)
	var duration = 0.12 + step * 0.02
	var tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(func():
		if is_instance_valid(area):
			area.visible = false
	)

static func cleave_finisher(area: Area2D, spin_area: Area2D, is_overclock: bool) -> void:
	var color = G if is_overclock else R
	spin_area.visible = true
	spin_area.scale = Vector2(0.45, 0.45)
	spin_area.modulate = Color(color, 0.9)
	if spin_area.has_node("VisualSpin"):
		var vs = spin_area.get_node("VisualSpin") as Polygon2D
		if vs:
			vs.modulate = Color(color, 0.8)
		if vs and vs.has_node("InnerSpin"):
			var inner = vs.get_node("InnerSpin") as Polygon2D
			if inner:
				inner.modulate = Color(A if is_overclock else S, 0.95)
	var tween = spin_area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(spin_area, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(spin_area, "modulate:a", 0.0, 0.16)
	tween.chain().tween_callback(func():
		if is_instance_valid(spin_area):
			spin_area.visible = false
			spin_area.scale = Vector2.ONE
	)
	if is_instance_valid(area):
		area.visible = false

# ── PARRY ────────────────────────────────────────────────────────────

static func parry_stance_aura(player: Node) -> void:
	var s = _sys()
	if s:
		s.create_ring(player.get_tree().current_scene, player.global_position, 24.0, 3.0, HC, 0.5, 0.2, 8)
	else:
		_fallback_parry_aura(player, HC, 24.0, 0.5, 0.2, 8)

static func perfect_parry_ring(world: Node, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_ring(world, position, 12.0, 4.0, HC, 0.95, 0.2, 12)
		s.create_spark_burst(world, position, HC, 8)
	else:
		_fallback_ring(world, position, HC, 4.0, 0.95, 0.2, 12)

# ── DAMAGE ───────────────────────────────────────────────────────────

static func death_burst(world: Node, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_ring(world, position, 8.0, 3.0, ER, 0.95, 0.25, 12)
		s.create_spark_burst(world, position, ER, 10)
	else:
		_fallback_ring(world, position, ER, 3.0, 0.95, 0.25, 12)

static func crit_impact(world: Node, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_ring(world, position, 6.0, 3.0, G, 1.0, 0.18, 12)
		s.create_spark_burst(world, position, G, 10)

static func normal_impact(world: Node, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_ring(world, position, 4.0, 1.5, R, 0.7, 0.1, 8)
		s.create_spark_burst(world, position, R, 4)

static func hit_flash(target: CanvasItem) -> void:
	var tween = target.create_tween()
	tween.tween_property(target, "modulate", Color(3.0, 0.15, 0.08), 0.06)
	tween.tween_property(target, "modulate", R, 0.06)

# ── OVERCLOCK ────────────────────────────────────────────────────────

static func overclock_activation(player: Node) -> void:
	var world = player.get_tree().current_scene
	var pos = player.global_position

	var s = _sys()
	if s:
		s.create_activation_burst(world, pos, G, 1.5)
		s.create_shockwave(world, pos, G, 0.9, 0.6)

	var tween = player.create_tween()
	tween.tween_property(player, "modulate", Color(G, 1.0), 0.1)
	tween.tween_property(player, "modulate", Color(A, 1.0), 0.35)

	if player.has_node("VisualCapsule"):
		var capsule = player.get_node("VisualCapsule") as Polygon2D
		if capsule and capsule.has_node("GoldTrim"):
			var trim = capsule.get_node("GoldTrim") as Polygon2D
			if trim:
				trim.visible = true
				trim.modulate = G

static func overclock_deactivate(player: Node) -> void:
	var world = player.get_tree().current_scene
	var pos = player.global_position

	var s = _sys()
	if s:
		s.create_ring(world, pos, 10.0, 3.0, Color(S, 0.5), 0.5, 0.3, 16)

	var tween = player.create_tween()
	tween.tween_property(player, "modulate", Color(S, 1.0), 0.15)

	if player.has_node("VisualCapsule"):
		var capsule = player.get_node("VisualCapsule") as Polygon2D
		if capsule and capsule.has_node("GoldTrim"):
			var trim = capsule.get_node("GoldTrim") as Polygon2D
			if trim:
				tween.parallel().tween_property(trim, "modulate:a", 0.0, 0.2)
				tween.tween_callback(func(): trim.visible = false)

# ── RUNNER WAVE IMPACT ───────────────────────────────────────────────

static func cyber_wave_impact(world: Node, position: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_ring(world, position, 6.0, 3.0, G, 0.9, 0.18, 8)
		s.create_spark_burst(world, position, G, 6)
	else:
		_fallback_ring(world, position, G, 3.0, 0.9, 0.18, 8)

# ── LIFESTEAL ────────────────────────────────────────────────────────

static func lifesteal_flow(world: Node, from: Vector2, to: Vector2) -> void:
	var s = _sys()
	if s:
		s.create_energy_flow(world, from, to, R, 5)

# ── FALLBACKS (no VFXSystem autoload) ───────────────────────────────

static func _fallback_ghost(world: Node, position: Vector2, polygon: PackedVector2Array, rotation: float, scale: Vector2, color: Color, fade_duration: float, end_scale: float) -> void:
	var node = Polygon2D.new()
	node.polygon = polygon
	node.color = color
	node.global_position = position
	node.rotation = rotation
	node.scale = scale
	node.top_level = true
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "modulate:a", 0.0, fade_duration)
	if end_scale != 1.0:
		tween.tween_property(node, "scale", node.scale * end_scale, fade_duration)
	tween.chain().tween_callback(node.queue_free)

static func _fallback_beam(world: Node, from: Vector2, to: Vector2, color: Color, width: float, alpha: float, fade: float) -> void:
	var outer = Line2D.new()
	outer.points = PackedVector2Array([from, to])
	outer.width = width * 1.5
	outer.default_color = Color(color, alpha * 0.6)
	outer.top_level = true
	world.add_child(outer)
	var inner = Line2D.new()
	inner.points = PackedVector2Array([from, to])
	inner.width = width * 0.5
	inner.default_color = Color(color, alpha)
	inner.top_level = true
	world.add_child(inner)
	var tween = world.create_tween()
	tween.set_parallel(true)
	tween.tween_property(outer, "width", 0.0, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(outer, "modulate:a", 0.0, fade)
	tween.tween_property(inner, "width", 0.0, fade * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(inner, "modulate:a", 0.0, fade * 0.7)
	tween.chain().tween_callback(func():
		if is_instance_valid(outer): outer.queue_free()
		if is_instance_valid(inner): inner.queue_free()
	)

static func _fallback_ring(world: Node, position: Vector2, color: Color, width: float, alpha: float, duration: float, segments: int) -> void:
	var node = Line2D.new()
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var a = i * (TAU / segments)
		pts.append(Vector2(cos(a), sin(a)))
	node.points = pts
	node.width = width
	node.default_color = Color(color, alpha)
	node.global_position = position
	node.scale = Vector2.ONE * 0.5
	node.top_level = true
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector2.ONE * 2.5, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(node.queue_free)

# ── OVERCLOCK SHOCKWAVE PULSE ───────────────────────────────────────

static func overclock_shockwave_pulse(world: Node, position: Vector2, radius: float = 200.0) -> void:
	if not is_instance_valid(world):
		return

	var viewport = world.get_viewport()
	var cam = viewport.get_camera_2d() if is_instance_valid(viewport) else null
	if not is_instance_valid(cam) or not is_instance_valid(viewport):
		_make_world_rings(world, position, radius)
		return

	var screen_center = cam.get_screen_center_position()
	var offset_world = position - screen_center
	var offset_screen = offset_world * cam.zoom
	var screen_pos = viewport.size * 0.5 + offset_screen

	var layer = CanvasLayer.new()
	layer.layer = 128
	world.add_child(layer)

	_make_screen_ring(layer, screen_pos, radius * 0.3, 4.0, G, 0.9, 0.28, 28)
	_make_screen_ring(layer, screen_pos, radius * 0.5, 3.0, A, 0.7, 0.33, 24)
	_make_screen_ring(layer, screen_pos, radius * 0.7, 2.0, G, 0.5, 0.38, 32)
	_make_spark_burst(layer, screen_pos, screen_pos, 12)

	var clear_tween = layer.create_tween()
	clear_tween.tween_interval(0.5)
	clear_tween.tween_callback(layer.queue_free)

static func _make_world_rings(world: Node, position: Vector2, radius: float) -> void:
	for j in 3:
		var ring_radius = radius * (0.3 + j * 0.2)
		var segments = 24 + j * 4
		var pts = PackedVector2Array()
		for i in range(segments + 1):
			var a = i * (TAU / segments)
			pts.append(Vector2(cos(a), sin(a)) * ring_radius)
		var ring = Line2D.new()
		ring.points = pts
		ring.width = 4.0 - float(j)
		ring.default_color = Color(G if j % 2 == 0 else A, 0.8 - j * 0.15)
		ring.global_position = position
		ring.top_level = true
		world.add_child(ring)
		var t = ring.create_tween()
		t.set_parallel(true)
		t.tween_property(ring, "scale", Vector2(1.6, 1.6), 0.35 + j * 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(ring, "modulate:a", 0.0, 0.35 + j * 0.05)
		t.chain().tween_callback(ring.queue_free)

static func _make_screen_ring(layer: CanvasLayer, screen_pos: Vector2, radius: float, width: float, color: Color, alpha: float, duration: float, segments: int) -> void:
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var a = i * (TAU / segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	var ring = Line2D.new()
	ring.points = pts
	ring.width = width
	ring.default_color = Color(color, alpha)
	ring.position = screen_pos
	layer.add_child(ring)
	var t = ring.create_tween()
	t.set_parallel(true)
	t.tween_property(ring, "scale", Vector2(1.6, 1.6), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "modulate:a", 0.0, duration)
	t.chain().tween_callback(ring.queue_free)

static func _make_spark_burst(layer: CanvasLayer, origin: Vector2, _screen_pos: Vector2, count: int) -> void:
	var spread = 60.0
	for i in range(count):
		var angle = i * (TAU / count) + randf_range(-0.15, 0.15)
		var spark = Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(0, -5)])
		spark.color = Color(G, 0.9)
		spark.position = origin
		spark.rotation = angle
		layer.add_child(spark)
		var dist = randf_range(spread * 0.5, spread)
		var target_pos = origin + Vector2(cos(angle), sin(angle)) * dist
		var t = spark.create_tween()
		t.set_parallel(true)
		t.tween_property(spark, "position", target_pos, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(spark, "modulate:a", 0.0, 0.3)
		t.chain().tween_callback(spark.queue_free)

static func _fallback_parry_aura(player: Node, color: Color, radius: float, alpha: float, duration: float, segments: int) -> void:
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var a = i * (TAU / segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	var node = Polygon2D.new()
	node.polygon = pts
	node.color = Color(color, alpha)
	node.position = Vector2.ZERO
	player.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector2(1.4, 1.4), duration)
	tween.tween_property(node, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(node.queue_free)
