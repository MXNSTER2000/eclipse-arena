class_name ArenaEnvironmentNode
extends Node

var _floor_nodes: Array[Polygon2D] = []
var _border_nodes: Array[Line2D] = []
var _ring_nodes: Array[Line2D] = []

var _base_border_color: Color = Color(1.0, 1.0, 1.0, 0.9)
var _base_ring_color: Color = Color(1.0, 1.0, 1.0, 0.4)

var _reaction_intensity: float = 0.0
var _reaction_target: float = 0.0
var _last_scene: Node = null

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().tree_changed.connect(_on_tree_changed)
	_find_floor_nodes()
	_apply_shader()

func _on_tree_changed() -> void:
	var current = get_tree().current_scene
	if current != _last_scene:
		_last_scene = current
		scene_loaded()

func _find_floor_nodes() -> void:
	var root = get_tree().current_scene
	if not root:
		return

	var platforms = root.find_children("*", "Polygon2D", true, false)
	for p in platforms:
		if p.name == "PlatformVisual":
			_floor_nodes.append(p)
		if p.name.begins_with("InnerStone") or p.name.begins_with("Platform"):
			continue

	var borders = root.find_children("*", "Line2D", true, false)
	for b in borders:
		if b.name == "PlatformBorder":
			_border_nodes.append(b)
		elif b.name == "InnerBorder":
			_border_nodes.append(b)
		elif b.name == "RingOuter" or b.name == "RingInner" or b.name.begins_with("HexGrid"):
			_ring_nodes.append(b)
		elif b.name.begins_with("CrossLine"):
			_ring_nodes.append(b)

func _apply_shader() -> void:
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/arena_grid.gdshader")
	for f in _floor_nodes:
		if is_instance_valid(f):
			f.material = mat
			f.color = Color(0.04, 0.04, 0.08, 1.0)

func _process(_delta: float) -> void:
	_reaction_intensity = move_toward(_reaction_intensity, _reaction_target, 0.05)
	if _reaction_intensity <= 0.001 and _reaction_target <= 0.001:
		_reaction_intensity = 0.0

	_update_shader()
	_update_borders_and_rings()

func _update_shader() -> void:
	var state = 1.0 if _reaction_intensity > 0.5 else 0.0
	for f in _floor_nodes:
		if not is_instance_valid(f) or not f.material is ShaderMaterial:
			continue
		var mat = f.material as ShaderMaterial
		mat.set_shader_parameter("reaction_state", state)
		mat.set_shader_parameter("reaction_intensity", _reaction_intensity)
		mat.set_shader_parameter("accent_color", Color(1.0, 0.85, 0.1, _reaction_intensity * 0.8))
		mat.set_shader_parameter("pulse_speed", 1.5 + _reaction_intensity * 4.0)
		mat.set_shader_parameter("glow_intensity", _reaction_intensity)

func _update_borders_and_rings() -> void:
	if _border_nodes.is_empty() and _ring_nodes.is_empty():
		return
	var c = Color(
		lerpf(_base_border_color.r, 1.0, _reaction_intensity),
		lerpf(_base_border_color.g, 0.85, _reaction_intensity),
		lerpf(_base_border_color.b, 0.1, _reaction_intensity),
		lerpf(_base_border_color.a, 0.95, _reaction_intensity)
	)
	var r = Color(
		lerpf(_base_ring_color.r, 1.0, _reaction_intensity),
		lerpf(_base_ring_color.g, 0.85, _reaction_intensity),
		lerpf(_base_ring_color.b, 0.1, _reaction_intensity),
		lerpf(_base_ring_color.a, 0.7, _reaction_intensity)
	)
	for border in _border_nodes:
		if is_instance_valid(border):
			border.default_color = c
	for ring in _ring_nodes:
		if is_instance_valid(ring):
			ring.default_color = r

func set_overclock_active(active: bool) -> void:
	_reaction_target = 1.0 if active else 0.0

func scene_loaded() -> void:
	_floor_nodes.clear()
	_border_nodes.clear()
	_ring_nodes.clear()
	_find_floor_nodes()
	_apply_shader()
