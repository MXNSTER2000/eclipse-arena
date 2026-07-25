class_name CyberOrb
extends Area2D

enum OrbType { HEALTH, OVERCLOCK }
@export var type: OrbType = OrbType.HEALTH
@export var magnet_radius: float = 160.0
@export var move_speed: float = 420.0

var target_player: Node2D = null
var is_being_collected: bool = false
var _float_offset: float = 0.0

@onready var visual_polygon: Polygon2D = get_node_or_null("IsoContainer/OrbVisual")

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 # Player layer is 1
	body_entered.connect(_on_body_entered)
	_float_offset = randf() * TAU
	_update_visuals()

func _update_visuals() -> void:
	if visual_polygon:
		if type == OrbType.HEALTH:
			visual_polygon.color = Color(0.0, 0.95, 1.0, 0.9)
		else:
			visual_polygon.color = Color(1.0, 0.85, 0.1, 0.9)

func _process(delta: float) -> void:
	if is_being_collected:
		return

	# Float sine-wave animation
	position.y += sin((Time.get_ticks_msec() / 1000.0) * 4.0 + _float_offset) * 0.3

	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]

	if is_instance_valid(target_player):
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= magnet_radius:
			var dir = (target_player.global_position - global_position).normalized()
			global_position += dir * move_speed * delta

func _on_body_entered(body: Node2D) -> void:
	if is_being_collected:
		return

	if body.is_in_group("player"):
		is_being_collected = true
		if type == OrbType.HEALTH:
			if "current_health" in body and "max_health" in body:
				body.current_health = min(body.max_health, body.current_health + 5)
				FloatingText.spawn(get_tree().current_scene, "+5 INTEGRITY", global_position, FloatingText.TextType.HEAL)
		else:
			if body.has_method("add_overclock_cell"):
				body.add_overclock_cell(0.15)
			else:
				FloatingText.spawn(get_tree().current_scene, "+15% OVERCLOCK", global_position, FloatingText.TextType.MARK_DASH)

		# Shrink pickup animation
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2(0.0, 0.0), 0.12)
		tween.chain().tween_callback(queue_free)
