class_name TouchAnalogJoystick
extends Control

## Emitted when the analog stick vector changes. Returns normalized Vector2.
signal analog_vector_changed(vector: Vector2)

@export var max_distance: float = 65.0

@onready var base_ring: Polygon2D = $BaseRing
@onready var stick_knob: Polygon2D = $StickKnob

var is_dragging: bool = false
var active_touch_index: int = -1
var output_vector: Vector2 = Vector2.ZERO

func _ready() -> void:
	_reset_joystick()
	# Only display Virtual Analog Joystick on mobile platforms or touchscreen devices
	var is_mobile: bool = DisplayServer.has_feature(DisplayServer.FEATURE_TOUCHSCREEN) or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	visible = is_mobile

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			is_dragging = true
			active_touch_index = event.index
			_update_joystick_pos(event.position)
		elif event.index == active_touch_index:
			is_dragging = false
			active_touch_index = -1
			_reset_joystick()
	elif event is InputEventScreenDrag and event.index == active_touch_index:
		_update_joystick_pos(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			is_dragging = true
			active_touch_index = 0
			_update_joystick_pos(event.position)
		else:
			is_dragging = false
			active_touch_index = -1
			_reset_joystick()
	elif event is InputEventMouseMotion and is_dragging and active_touch_index == 0:
		_update_joystick_pos(event.position)

func _update_joystick_pos(local_pos: Vector2) -> void:
	var center = size * 0.5
	var offset = local_pos - center
	if offset.length() > max_distance:
		offset = offset.normalized() * max_distance

	if stick_knob:
		stick_knob.position = center + offset

	output_vector = offset / max_distance
	analog_vector_changed.emit(output_vector)

func _reset_joystick() -> void:
	var center = size * 0.5
	if stick_knob:
		stick_knob.position = center
	output_vector = Vector2.ZERO
	analog_vector_changed.emit(Vector2.ZERO)
