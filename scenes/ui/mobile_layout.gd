class_name MobileLayout
extends Control

## Emitted when the mobile virtual joystick vector changes.
signal analog_vector_changed(vector: Vector2)

@onready var virtual_joystick: Control = $VirtualJoystick

func _ready() -> void:
	# Only display Mobile Controls on mobile platforms or touchscreen devices
	var is_mobile: bool = DisplayServer.has_feature(DisplayServer.FEATURE_TOUCHSCREEN) or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	visible = is_mobile

	if is_instance_valid(virtual_joystick) and virtual_joystick.has_signal("analog_vector_changed"):
		virtual_joystick.connect("analog_vector_changed", func(vec: Vector2):
			analog_vector_changed.emit(vec)
		)
