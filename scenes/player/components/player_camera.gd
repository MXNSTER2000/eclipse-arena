class_name PlayerCamera
extends Camera2D

@export var zoom_level: Vector2 = Vector2(1.7, 1.7)
@export var look_ahead_max: float = 100.0
@export var look_ahead_factor: float = 0.15

var camera_shake_intensity: float = 0.0
@onready var player: Player = owner as Player

func _ready() -> void:
	if player == null and get_parent() is Player:
		player = get_parent() as Player
	zoom = zoom_level
	make_current()

func trigger_shake(intensity: float = 6.0) -> void:
	var sm = get_node_or_null("/root/SettingsManager")
	var scale_factor = sm.screen_shake_scale if is_instance_valid(sm) and "screen_shake_scale" in sm else 1.0
	camera_shake_intensity = maxf(camera_shake_intensity, intensity * scale_factor)

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	var mouse_pos = get_global_mouse_position()
	var look_ahead = (mouse_pos - player.global_position) * look_ahead_factor
	look_ahead = look_ahead.limit_length(look_ahead_max)
	var target_pos = player.global_position + look_ahead
	
	global_position = global_position.lerp(target_pos, 10.0 * delta)

	if camera_shake_intensity > 0.0:
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * camera_shake_intensity
		camera_shake_intensity = move_toward(camera_shake_intensity, 0.0, 30.0 * delta)
	else:
		offset = Vector2.ZERO
