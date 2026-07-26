class_name VFXSystemNode
extends Node

signal vfx_state_changed(state_key: String, value: Variant)

enum State {
	NORMAL,
	OVERCLOCK,
	REDLINE,
}

var current_state: int = State.NORMAL:
	set(val):
		current_state = val
		vfx_state_changed.emit("state", val)

var overclock_intensity: float = 0.0
var combo_tier: int = 0

var _pool: Dictionary = {}

const PALETTE: Dictionary = {
	runner_white = Color(1.0, 1.0, 1.0),
	runner_silver = Color(0.85, 0.85, 0.9),
	overclock_gold = Color(1.0, 0.85, 0.1),
	overclock_amber = Color(1.0, 0.7, 0.2),
	eclipse_red = Color(1.0, 0.15, 0.08),
	eclipse_dark = Color(0.6, 0.05, 0.02),
	heal_cyan = Color(0.2, 1.0, 0.8),
	repair_white = Color(1.0, 1.0, 1.0),
	crit_gold = Color(1.0, 0.85, 0.1),
	tag_white = Color(1.0, 1.0, 1.0),
	tag_ready_gold = Color(1.0, 0.9, 0.3),
}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func resolve_color(base: Color, _accent: Color = PALETTE.runner_silver) -> Color:
	match current_state:
		State.OVERCLOCK:
			return lerp(base, PALETTE.overclock_gold, overclock_intensity)
		State.REDLINE:
			return base
	return base

func resolve_scale(base: Vector2) -> Vector2:
	match current_state:
		State.OVERCLOCK:
			return base * (1.0 + overclock_intensity * 0.3)
	return base

func prewarm_pool(scene: PackedScene, key: String, count: int, parent: Node) -> void:
	if _pool.has(key):
		return
	_pool[key] = []
	for i in range(count):
		var instance = scene.instantiate()
		instance.visible = false
		parent.add_child(instance)
		_pool[key].append(instance)

func spawn_from_pool(key: String) -> Node:
	if not _pool.has(key) or _pool[key].is_empty():
		return null
	return _pool[key].pop_front() as Node

func return_to_pool(key: String, node: Node) -> void:
	node.visible = false
	if node.has_method("reset"):
		node.reset()
	if _pool.has(key):
		_pool[key].append(node)
	else:
		_pool[key] = [node]

func create_trail(world: Node, polygon: PackedVector2Array, position: Vector2, rotation: float, scale: Vector2, color: Color = PALETTE.runner_white, alpha: float = 0.5, fade_duration: float = 0.15, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	var node = Polygon2D.new()
	node.polygon = polygon
	node.color = Color(resolved_color, alpha)
	node.global_position = position
	node.rotation = rotation
	node.scale = resolve_scale(scale) if overclock_override else scale
	node.top_level = true
	node.material = ShaderMaterial.new()
	node.material.shader = preload("res://shaders/vfx_trail.gdshader")
	node.material.set_shader_parameter("trail_color", resolved_color)
	node.material.set_shader_parameter("glow_color", Color(resolved_color, alpha * 0.5))
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "modulate:a", 0.0, fade_duration)
	tween.tween_property(node, "scale", node.scale * 1.15, fade_duration)
	tween.chain().tween_callback(func():
		if is_instance_valid(node): node.queue_free()
	)

func create_beam(world: Node, from: Vector2, to: Vector2, color: Color = PALETTE.runner_white, width: float = 4.0, alpha: float = 0.85, fade_duration: float = 0.14, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	var outer = Line2D.new()
	outer.points = PackedVector2Array([from, to])
	outer.width = width * 1.8
	outer.default_color = Color(resolved_color, alpha * 0.6)
	outer.top_level = true
	outer.material = ShaderMaterial.new()
	outer.material.shader = preload("res://shaders/vfx_beam.gdshader")
	outer.material.set_shader_parameter("beam_color", Color(resolved_color, 0.6))
	world.add_child(outer)
	var inner = Line2D.new()
	inner.points = PackedVector2Array([from, to])
	inner.width = width * 0.5
	inner.default_color = Color(resolved_color, alpha)
	inner.top_level = true
	world.add_child(inner)
	var tween = world.create_tween()
	tween.set_parallel(true)
	tween.tween_property(outer, "width", 0.0, fade_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(outer, "modulate:a", 0.0, fade_duration)
	tween.tween_property(inner, "width", 0.0, fade_duration * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(inner, "modulate:a", 0.0, fade_duration * 0.7)
	tween.chain().tween_callback(func():
		if is_instance_valid(outer): outer.queue_free()
		if is_instance_valid(inner): inner.queue_free()
	)

func create_ring(world: Node, position: Vector2, radius: float = 12.0, width: float = 2.0, color: Color = PALETTE.runner_white, alpha: float = 0.85, duration: float = 0.15, segments: int = 16, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	var node = Line2D.new()
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var a = i * (TAU / segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	node.points = pts
	node.width = width
	node.default_color = Color(resolved_color, alpha)
	node.global_position = position
	node.scale = Vector2.ONE
	node.top_level = true
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector2(2.5, 2.5), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(node.queue_free)

func create_shockwave(world: Node, position: Vector2, color: Color = PALETTE.runner_white, alpha: float = 0.9, duration: float = 0.6, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	var size = 64.0
	var node = Polygon2D.new()
	node.polygon = PackedVector2Array([
		Vector2(-size, -size), Vector2(size, -size),
		Vector2(size, size), Vector2(-size, size)
	])
	node.color = Color(resolved_color, alpha)
	node.global_position = position
	node.top_level = true
	node.material = ShaderMaterial.new()
	node.material.shader = preload("res://shaders/vfx_shockwave.gdshader")
	node.material.set_shader_parameter("wave_color", resolved_color)
	node.material.set_shader_parameter("expand_speed", 2.0)
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector2(8.0, 8.0), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(node.queue_free)

func create_slash_lines(world: Node, position: Vector2, angle: float, count: int = 3, length: float = 40.0, color: Color = PALETTE.runner_white, alpha: float = 0.8, duration: float = 0.12, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	for i in range(count):
		var offset_angle = angle + (i - (count - 1) * 0.5) * 0.3
		var end_pos = position + Vector2(cos(offset_angle), sin(offset_angle)) * length
		var line = Line2D.new()
		line.points = PackedVector2Array([position, end_pos])
		line.width = 2.0
		line.default_color = Color(resolved_color, alpha)
		line.top_level = true
		world.add_child(line)
		var tween = line.create_tween()
		tween.set_parallel(true)
		tween.tween_property(line, "modulate:a", 0.0, duration)
		tween.tween_property(line, "width", 0.0, duration)
		tween.chain().tween_callback(line.queue_free)

func create_cross_slash(world: Node, position: Vector2, angle: float, length: float = 50.0, color: Color = PALETTE.runner_white, alpha: float = 0.9, duration: float = 0.12, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	for sign_mult in [1.0, -1.0]:
		var slash_angle = angle + sign_mult * 0.4
		var end_pos = position + Vector2(cos(slash_angle), sin(slash_angle)) * length
		var line = Line2D.new()
		line.points = PackedVector2Array([position, end_pos])
		line.width = 3.0
		line.default_color = Color(resolved_color, alpha)
		line.top_level = true
		world.add_child(line)
		var tween = line.create_tween()
		tween.set_parallel(true)
		tween.tween_property(line, "modulate:a", 0.0, duration)
		tween.tween_property(line, "width", 0.0, duration)
		tween.chain().tween_callback(line.queue_free)

func create_spark_burst(world: Node, position: Vector2, color: Color = PALETTE.runner_white, count: int = 6, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	for i in range(count):
		var angle = (i * TAU / count) + randf_range(-0.2, 0.2)
		var spark = Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(0, -6)])
		spark.color = Color(resolved_color, 0.9)
		spark.global_position = position
		spark.rotation = angle
		spark.top_level = true
		world.add_child(spark)
		var dist = randf_range(20.0, 40.0)
		var target_pos = position + Vector2(cos(angle), sin(angle)) * dist
		var tween = spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", target_pos, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, 0.2)
		tween.chain().tween_callback(spark.queue_free)

func create_energy_flow(world: Node, from: Vector2, to: Vector2, color: Color = PALETTE.runner_white, particle_count: int = 5, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	for i in range(particle_count):
		var offset = randf_range(-8.0, 8.0)
		var start = from + Vector2(offset, offset)
		var particle = Polygon2D.new()
		particle.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)])
		particle.color = Color(resolved_color, 0.8)
		particle.global_position = start
		particle.top_level = true
		world.add_child(particle)
		var delay = i * 0.04
		var duration = randf_range(0.2, 0.4)
		var tween = particle.create_tween().set_delay(delay)
		tween.set_parallel(true)
		tween.tween_property(particle, "global_position", to, duration).set_trans(Tween.TRANS_LINEAR)
		tween.tween_property(particle, "modulate:a", 0.0, duration)
		tween.chain().tween_callback(particle.queue_free)

func create_activation_burst(world: Node, position: Vector2, color: Color = PALETTE.runner_white, scale_mult: float = 1.0, overclock_override: bool = true) -> void:
	var resolved_color = resolve_color(color) if overclock_override else color
	var rings = 3
	for i in range(rings):
		var ring = Line2D.new()
		var pts = PackedVector2Array()
		var segs = 24
		var r = 8.0 + i * 6.0
		for j in range(segs + 1):
			var a = j * (TAU / segs)
			pts.append(Vector2(cos(a), sin(a)) * r)
		ring.points = pts
		ring.width = 3.0 - i * 0.8
		ring.default_color = Color(resolved_color, 0.8 - i * 0.2)
		ring.global_position = position
		ring.top_level = true
		world.add_child(ring)
		var delay = i * 0.04
		var tween = ring.create_tween().set_delay(delay)
		tween.set_parallel(true)
		tween.tween_property(ring, "scale", Vector2(8.0, 8.0) * scale_mult, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(ring, "modulate:a", 0.0, 0.5)
		tween.chain().tween_callback(ring.queue_free)

	create_spark_burst(world, position, resolved_color, 12, overclock_override)
