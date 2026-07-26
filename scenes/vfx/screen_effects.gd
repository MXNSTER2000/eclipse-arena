class_name ScreenEffectsNode
extends CanvasLayer

signal shake_started(intensity: float)
signal shake_ended

@export var shake_decay: float = 5.0
@export var low_hp_vignette_threshold: float = 0.3
@export var max_vignette_intensity: float = 0.7

var _shake_intensity: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _speed_lines: Array[Line2D] = []
var _speed_line_timer: float = 0.0
var _chromatic_aberration: float = 0.0
var _vignette_intensity: float = 0.0

@onready var camera: Camera2D = _find_camera()
@onready var vignette_rect: ColorRect = _make_vignette()
@onready var ca_overlay: ColorRect = _make_ca_overlay()

func _find_camera() -> Camera2D:
	var p = get_tree().get_first_node_in_group("player") as Node2D
	if p and p.has_node("PlayerCamera"):
		return p.get_node("PlayerCamera") as Camera2D
	return get_viewport().get_camera_2d()

func _make_vignette() -> ColorRect:
	var vr = ColorRect.new()
	vr.name = "VignetteOverlay"
	vr.color = Color(0.0, 0.0, 0.0, 0.0)
	vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vr)

	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/vfx_vignette.gdshader")
	vr.material = mat
	return vr

func _make_ca_overlay() -> ColorRect:
	var cr = ColorRect.new()
	cr.name = "CAOverlay"
	cr.color = Color(0.0, 0.0, 0.0, 0.0)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cr)

	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/vfx_chromatic_aberration.gdshader")
	cr.material = mat
	return cr

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 128

func _process(delta: float) -> void:
	_process_shake(delta)
	_process_speed_lines(delta)
	_process_ca(delta)
	_process_vignette(delta)

func shake(intensity: float = 5.0) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	shake_started.emit(_shake_intensity)

func _process_shake(delta: float) -> void:
	if _shake_intensity <= 0.0:
		return
	_shake_offset = Vector2(
		randf_range(-_shake_intensity, _shake_intensity),
		randf_range(-_shake_intensity, _shake_intensity)
	)
	if camera:
		camera.position = _shake_offset
	_shake_intensity = move_toward(_shake_intensity, 0.0, shake_decay * delta)
	if _shake_intensity <= 0.0 and camera:
		camera.position = Vector2.ZERO
		shake_ended.emit()

func show_speed_lines(count: int = 6) -> void:
	for i in range(count):
		var line = Line2D.new()
		var x = randf_range(-200, 200)
		line.points = PackedVector2Array([
			Vector2(x, -200),
			Vector2(x + randf_range(-10, 10), 200)
		])
		line.width = randf_range(1.0, 2.5)
		line.default_color = Color(1.0, 1.0, 1.0, randf_range(0.05, 0.15))
		line.top_level = true
		add_child(line)
		_speed_lines.append(line)

func _process_speed_lines(delta: float) -> void:
	_speed_line_timer -= delta
	if _speed_line_timer <= 0.0 and not _speed_lines.is_empty():
		_clear_speed_lines()

func _clear_speed_lines() -> void:
	for line in _speed_lines:
		if is_instance_valid(line):
			line.queue_free()
	_speed_lines.clear()

func set_chromatic_aberration(intensity: float) -> void:
	_chromatic_aberration = clampf(intensity, 0.0, 1.0)

func trigger_ca_flash(intensity: float = 0.4, duration: float = 0.3) -> void:
	_chromatic_aberration = intensity
	var tween = create_tween()
	tween.tween_method(func(v): _chromatic_aberration = v, intensity, 0.0, duration)

func _process_ca(_delta: float) -> void:
	if ca_overlay and ca_overlay.material is ShaderMaterial:
		ca_overlay.material.set_shader_parameter("intensity", _chromatic_aberration)

func _process_vignette(_delta: float) -> void:
	var p = get_tree().get_first_node_in_group("player") as Node
	if not p or not p.has_method("current_health"):
		_vignette_intensity = move_toward(_vignette_intensity, 0.0, 0.5)
		_update_vignette_shader()
		return
	var ratio = float(p.current_health) / float(p.max_health)
	if ratio <= low_hp_vignette_threshold:
		_vignette_intensity = lerpf(0.0, max_vignette_intensity, 1.0 - (ratio / low_hp_vignette_threshold))
	else:
		_vignette_intensity = move_toward(_vignette_intensity, 0.0, 0.5)
	_update_vignette_shader()

func _update_vignette_shader() -> void:
	if vignette_rect and vignette_rect.material is ShaderMaterial:
		vignette_rect.material.set_shader_parameter("intensity", _vignette_intensity)
