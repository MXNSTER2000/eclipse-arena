extends Area2D

@export var speed: float = 350.0
@export var damage: int = 4
@export var lifetime: float = 4.0

var direction: Vector2 = Vector2.RIGHT
var _lifetime_timer: float = 0.0

func _process(delta: float) -> void:
	position += direction * speed * delta
	
	_lifetime_timer += delta
	if _lifetime_timer >= lifetime:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		var took_dmg = body.take_damage(damage, Vector2.ZERO, self)
		if not took_dmg and "is_parrying_successful" in body and body.is_parrying_successful:
			direction = -direction
			speed *= 1.6
			collision_mask = 2 # Hit enemies layer
			return
		queue_free()
