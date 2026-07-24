class_name CyberWave
extends Area2D

@export var speed: float = 750.0
@export var damage: int = 40
@export var max_range: float = 400.0

var direction: Vector2 = Vector2.RIGHT
var traveled_distance: float = 0.0
var hit_enemies: Array[Node] = []
var player_ref: Node2D = null

func setup(dir: Vector2, p_damage: int, p_player: Node2D = null) -> void:
	direction = dir.normalized()
	rotation = direction.angle()
	damage = p_damage
	player_ref = p_player

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	var move_offset = direction * speed * delta
	global_position += move_offset
	traveled_distance += move_offset.length()
	
	if traveled_distance >= max_range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body in hit_enemies:
		return
		
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		hit_enemies.append(body)
		body.take_damage(damage)
		
		# Lifesteal for player if Overclock active
		if is_instance_valid(player_ref) and "current_health" in player_ref and "max_health" in player_ref:
			var heal_amount = int(round(damage * 0.15))
			if heal_amount > 0 and player_ref.current_health < player_ref.max_health:
				player_ref.current_health += heal_amount
				FloatingText.spawn(get_parent(), "+%d" % heal_amount, player_ref.global_position, FloatingText.TextType.HEAL)

		FloatingText.spawn(get_parent(), str(damage), body.global_position, FloatingText.TextType.CRIT)
		
		# Impact visual particle ring
		_spawn_impact_visual(body.global_position)

func _spawn_impact_visual(pos: Vector2) -> void:
	var ring = Line2D.new()
	var points = PackedVector2Array()
	for i in range(9):
		var a = i * (TAU / 8.0)
		points.append(Vector2(cos(a), sin(a)) * 6.0)
	ring.points = points
	ring.width = 2.5
	ring.default_color = Color(1.0, 0.85, 0.1, 0.9)
	ring.global_position = pos
	ring.scale = Vector2(1.0, 0.5)
	
	var parent_node = get_parent()
	if is_instance_valid(parent_node):
		parent_node.add_child(ring)
		var tween = ring.create_tween()
		tween.set_parallel(true)
		tween.tween_property(ring, "scale", Vector2(2.5, 1.25), 0.18)
		tween.tween_property(ring, "modulate:a", 0.0, 0.18)
		tween.chain().tween_callback(ring.queue_free)
