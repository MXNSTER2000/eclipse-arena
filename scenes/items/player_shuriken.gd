class_name PlayerShuriken
extends Area2D

@export var speed: float = 650.0
@export var damage: int = 14
@export var max_range: float = 450.0

var direction: Vector2 = Vector2.RIGHT
var traveled_distance: float = 0.0
var player_ref: Node2D = null
var is_overclocked: bool = false
var spin_angle: float = 0.0

var iso_container: Node2D = null
var shadow_polygon: Polygon2D = null
var visual_polygon: Polygon2D = null
var inner_core: Polygon2D = null

func setup(dir: Vector2, p_damage: int, p_player: Node2D = null, p_is_overclock: bool = false) -> void:
	direction = dir.normalized()
	damage = p_damage
	player_ref = p_player
	is_overclocked = p_is_overclock

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	_setup_visuals()
	_setup_collision_shape()

func _setup_collision_shape() -> void:
	var existing = find_child("CollisionShape2D", false, false)
	if not is_instance_valid(existing):
		var col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var circle = CircleShape2D.new()
		circle.radius = 12.0
		col.shape = circle
		add_child(col)

func _setup_visuals() -> void:
	# Isometric Ground Container (2:1 ratio for isometric perspective)
	iso_container = Node2D.new()
	iso_container.name = "IsoGroundContainer"
	iso_container.scale = Vector2(1.0, 0.5)
	add_child(iso_container)

	# Ground Drop Shadow
	shadow_polygon = Polygon2D.new()
	shadow_polygon.name = "Shadow"
	shadow_polygon.polygon = PackedVector2Array([
		Vector2(-14, 0), Vector2(-9, -9), Vector2(0, -12), Vector2(9, -9),
		Vector2(14, 0), Vector2(9, 9), Vector2(0, 12), Vector2(-9, 9)
	])
	shadow_polygon.color = Color(0.0, 0.0, 0.0, 0.35)
	iso_container.add_child(shadow_polygon)

	# Main Isometric Shuriken Blade
	visual_polygon = Polygon2D.new()
	visual_polygon.name = "VisualPolygon"
	visual_polygon.polygon = PackedVector2Array([
		Vector2(0, -22), Vector2(4, -5), Vector2(22, 0), Vector2(4, 5),
		Vector2(0, 22), Vector2(-4, 5), Vector2(-22, 0), Vector2(-4, -5)
	])
	visual_polygon.color = Color(0.85, 0.25, 1.0, 0.95) if not is_overclocked else Color(1.0, 0.35, 0.9, 1.0)
	iso_container.add_child(visual_polygon)

	# Inner Glowing Core
	inner_core = Polygon2D.new()
	inner_core.name = "InnerCore"
	inner_core.polygon = PackedVector2Array([
		Vector2(0, -10), Vector2(2, -2), Vector2(10, 0), Vector2(2, 2),
		Vector2(0, 10), Vector2(-2, 2), Vector2(-10, 0), Vector2(-2, -2)
	])
	inner_core.color = Color(1.0, 0.95, 0.4, 0.95) if not is_overclocked else Color(0.3, 1.0, 0.9, 0.95)
	iso_container.add_child(inner_core)

func _process(delta: float) -> void:
	var move_offset = direction * speed * delta
	global_position += move_offset
	traveled_distance += move_offset.length()
	
	# Fast shuriken rotation in isometric plane
	spin_angle += delta * 30.0
	if is_instance_valid(visual_polygon):
		visual_polygon.rotation = spin_angle
	if is_instance_valid(inner_core):
		inner_core.rotation = -spin_angle * 1.5

	# Spawn subtle isometric trail
	if randf() < 0.35 and is_instance_valid(get_tree()):
		VFXLib.dash_trail(get_tree().current_scene, global_position, visual_polygon.polygon, spin_angle, Vector2(1.0, 0.5))

	if traveled_distance >= max_range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body == player_ref:
		return

	if body.is_in_group("enemies") and body.has_method("take_damage"):
		var knock_dir = direction
		var is_crit = (randf() < 0.25 if is_overclocked else randf() < 0.15)
		var final_dmg = damage * (2 if is_crit else 1)

		body.take_damage(final_dmg, is_crit, knock_dir * 180.0)

		# Overclock lifesteal
		if is_instance_valid(player_ref) and "current_health" in player_ref and "max_health" in player_ref:
			if is_overclocked:
				var heal_amount = int(round(final_dmg * 0.0001))
				if heal_amount > 0 and player_ref.current_health < player_ref.max_health:
					player_ref.current_health += heal_amount
					FloatingText.spawn(get_tree().current_scene, "+%d" % heal_amount, player_ref.global_position, FloatingText.TextType.HEAL)

		VFXLib.crit_impact(get_tree().current_scene, global_position)
		queue_free()
