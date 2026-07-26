extends Node

signal vfx_spawned(effect_name: String, position: Vector2)

const CYAN = Color(0.0, 0.95, 1.0)
const MAGENTA = Color(1.0, 0.0, 0.8)
const GOLD = Color(1.0, 0.85, 0.1)
const WHITE = Color.WHITE
const RED = Color(1.0, 0.25, 0.15)
const GREEN = Color(0.2, 1.0, 0.8)
const CYAN_ALPHA = Color(0.0, 0.95, 1.0, 0.6)

var Config = {
	dash_trail = {
		color = CYAN,
		alpha = 0.6,
		fade_duration = 0.15,
		end_scale = 1.0,
	},
	breach_ghost = {
		color = CYAN,
		alpha = 0.6,
		fade_duration = 0.15,
		end_scale = 1.1,
	},
	breach_beam = {
		outer_color = CYAN,
		outer_width = 6.0,
		outer_alpha = 0.85,
		inner_color = WHITE,
		inner_width = 2.0,
		inner_alpha = 0.95,
		outer_fade = 0.14,
		inner_fade = 0.10,
	},
	breach_impact = {
		color = CYAN,
		width = 2.0,
		alpha = 0.85,
		start_scale = Vector2(6.0, 3.0),
		end_scale = Vector2(16.0, 8.0),
		duration = 0.12,
		segments = 16,
	},
	blade_spin = {
		outer_color = CYAN,
		inner_color = MAGENTA,
		start_scale = 0.4,
		end_scale = 1.1,
		fade_duration = 0.22,
		scale_tween_duration = 0.15,
	},
	parry_stance = {
		color = Color(0.2, 1.0, 0.8),
		alpha = 0.5,
		end_scale = 1.4,
		duration = 0.2,
		radius = 24.0,
		segments = 8,
	},
	perfect_parry = {
		color = Color(0.0, 1.0, 0.9),
		width = 4.0,
		alpha = 0.95,
		end_scale = Vector2(3.0, 1.5),
		duration = 0.2,
		radius = 12.0,
		segments = 12,
	},
	death_burst = {
		color = RED,
		width = 3.0,
		start_radius = 8.0,
		end_scale = Vector2(3.5, 1.75),
		alpha = 0.95,
		duration = 0.25,
		segments = 12,
	},
	overclock_activation = {
		flash_color = Color(0.2, 1.5, 2.0),
		settle_color = Color(0.8, 1.2, 1.5),
		flash_duration = 0.15,
		settle_duration = 0.35,
	},
	hit_flash = {
		color = Color(3.0, 0.2, 0.2),
		duration = 0.06,
	},
	cyber_wave_impact = {
		color = GOLD,
		width = 3.0,
		start_scale = Vector2(1.0, 0.5),
		end_scale = Vector2(2.5, 1.25),
		duration = 0.18,
		segments = 8,
	},
}

func _make_circle_points(radius: float, segments: int) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var a = i * (TAU / segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts

func _ghost(world: Node, position: Vector2, polygon: PackedVector2Array, rotation: float, scale: Vector2, config: Dictionary) -> Polygon2D:
	var node = Polygon2D.new()
	node.polygon = polygon
	node.color = Color(config.color, config.alpha)
	node.global_position = position
	node.rotation = rotation
	node.scale = scale
	node.top_level = true
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "modulate:a", 0.0, config.fade_duration)
	if config.end_scale != 1.0:
		tween.tween_property(node, "scale", node.scale * config.end_scale, config.fade_duration)
	tween.chain().tween_callback(node.queue_free)
	return node

func _beam(world: Node, from: Vector2, to: Vector2, config: Dictionary) -> void:
	var outer = Line2D.new()
	outer.points = PackedVector2Array([from, to])
	outer.width = config.outer_width
	outer.default_color = Color(config.outer_color, config.outer_alpha)
	outer.top_level = true
	world.add_child(outer)

	var inner = Line2D.new()
	inner.points = PackedVector2Array([from, to])
	inner.width = config.inner_width
	inner.default_color = Color(config.inner_color, config.inner_alpha)
	inner.top_level = true
	world.add_child(inner)

	var tween = (world as Node).create_tween()
	tween.set_parallel(true)
	tween.tween_property(outer, "width", 0.0, config.outer_fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(outer, "modulate:a", 0.0, config.outer_fade)
	tween.tween_property(inner, "width", 0.0, config.inner_fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(inner, "modulate:a", 0.0, config.inner_fade)
	tween.chain().tween_callback(func():
		if is_instance_valid(outer): outer.queue_free()
		if is_instance_valid(inner): inner.queue_free()
	)

func _ring(world: Node, position: Vector2, config: Dictionary) -> Line2D:
	var segments = config.get("segments", 12)
	var radius = config.get("radius", 12.0)
	var pts = _make_circle_points(radius, segments)
	var node = Line2D.new()
	node.points = pts
	node.width = config.width
	node.default_color = Color(config.color, config.alpha)
	node.global_position = position
	if config.has("start_scale"):
		node.scale = config.start_scale
	else:
		node.scale = Vector2.ONE
	node.top_level = true
	world.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", config.get("end_scale", Vector2.ONE * 2.0), config.duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 0.0, config.duration)
	tween.chain().tween_callback(node.queue_free)
	return node

func _aura(parent: Node, polygon: PackedVector2Array, config: Dictionary, local_pos: Vector2 = Vector2.ZERO) -> Polygon2D:
	var node = Polygon2D.new()
	node.polygon = polygon
	node.color = Color(config.color, config.alpha)
	node.position = local_pos
	parent.add_child(node)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector2(config.end_scale, config.end_scale), config.duration)
	tween.tween_property(node, "modulate:a", 0.0, config.duration)
	tween.chain().tween_callback(node.queue_free)
	return node

func _flash(target: CanvasItem, config: Dictionary) -> void:
	var tween = target.create_tween()
	tween.tween_property(target, "modulate", config.flash_color if config.has("flash_color") else config.color, config.flash_duration if config.has("flash_duration") else config.duration * 0.5)
	if config.has("settle_color"):
		tween.tween_property(target, "modulate", config.settle_color, config.settle_duration)
	elif config.has("restore_color"):
		tween.tween_property(target, "modulate", config.restore_color, config.duration * 0.5)
	else:
		tween.tween_property(target, "modulate", WHITE, config.duration * 0.5)

# == CONVENIENCE METHODS =============================================

func dash_trail(world: Node, position: Vector2, polygon: PackedVector2Array, rotation: float, scale: Vector2) -> void:
	_ghost(world, position, polygon, rotation, scale, Config.dash_trail)
	vfx_spawned.emit("dash_trail", position)

func breach_ghost(world: Node, position: Vector2, polygon: PackedVector2Array, rotation: float, scale: Vector2) -> void:
	_ghost(world, position, polygon, rotation, scale, Config.breach_ghost)
	vfx_spawned.emit("breach_ghost", position)

func breach_beam(world: Node, from: Vector2, to: Vector2) -> void:
	_beam(world, from, to, Config.breach_beam)
	vfx_spawned.emit("breach_beam", from)

func breach_impact(world: Node, position: Vector2) -> void:
	_ring(world, position, Config.breach_impact)
	vfx_spawned.emit("breach_impact", position)

func blade_spin_aoe(area: Area2D, config_override: Dictionary = {}) -> void:
	var cfg = Config.blade_spin.duplicate()
	for key in config_override:
		cfg[key] = config_override[key]
	area.visible = true
	area.scale = Vector2(cfg.start_scale, cfg.start_scale)
	area.modulate = Color(cfg.outer_color, cfg.outer_color.a if cfg.outer_color is Color else 1.0)
	if area.has_method("get_node"):
		var inner = area.get_node_or_null("InnerSpin") as CanvasItem
		if inner:
			inner.modulate = cfg.inner_color
	var tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "scale", Vector2(cfg.end_scale, cfg.end_scale), cfg.scale_tween_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(area, "modulate:a", 0.0, cfg.fade_duration)
	tween.chain().tween_callback(func():
		if is_instance_valid(area):
			area.visible = false
	)
	vfx_spawned.emit("blade_spin", area.global_position)

func parry_stance_aura(player: Node) -> void:
	var cfg = Config.parry_stance
	var pts = _make_circle_points(cfg.radius, cfg.segments)
	_aura(player, pts, cfg)
	vfx_spawned.emit("parry_stance", player.global_position)

func perfect_parry_ring(world: Node, position: Vector2) -> void:
	_ring(world, position, Config.perfect_parry)
	vfx_spawned.emit("perfect_parry", position)

func death_burst(world: Node, position: Vector2) -> void:
	_ring(world, position, Config.death_burst)
	vfx_spawned.emit("death_burst", position)

func overclock_activation(player: Node) -> void:
	_flash(player, Config.overclock_activation)
	vfx_spawned.emit("overclock_activation", player.global_position)

func overclock_deactivate(player: Node) -> void:
	var tween = player.create_tween()
	tween.tween_property(player, "modulate", WHITE, 0.15)

func hit_flash(target: CanvasItem) -> void:
	var cfg = Config.hit_flash.duplicate()
	cfg.restore_color = WHITE
	_flash(target, cfg)

func cyber_wave_impact(world: Node, position: Vector2) -> void:
	_ring(world, position, Config.cyber_wave_impact)
	vfx_spawned.emit("cyber_wave_impact", position)
