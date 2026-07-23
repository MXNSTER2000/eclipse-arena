class_name Enemy
extends CharacterBody2D

## Emitted when the enemy health reaches zero and dies.
signal died(enemy_instance: Enemy)

@export var health: int = 2
@export var speed: float = 120.0
@export var attack_damage: int = 10
@export var attack_cooldown: float = 0.8

var target_player: Node2D = null
var attack_timer: float = 0.0

func _ready() -> void:
	add_to_group("enemies")

func _physics_process(delta: float) -> void:
	if attack_timer > 0.0:
		attack_timer -= delta

	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]
	
	if is_instance_valid(target_player):
		var direction: Vector2 = (target_player.global_position - global_position).normalized()
		velocity = direction * speed
		move_and_slide()
		
		# Contact attack logic against Player
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= 38.0 and attack_timer <= 0.0:
			attack_timer = attack_cooldown
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage)

## Applies damage to the enemy. Returns true if this damage killed the enemy.
func take_damage(amount: int, is_crit: bool = false) -> bool:
	health -= amount
	
	# Spawn Floating Combat Text at enemy location
	var text_color = Color(1.0, 0.3, 0.15) if is_crit else Color(1.0, 0.85, 0.25)
	var text_str = "CRIT %d!" % amount if is_crit else "%d" % amount
	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -18), text_str, text_color, is_crit)
	
	# Visual hit flash (brief modulation)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(2.5, 0.3, 0.3, 1.0), 0.05)
	tween.tween_property(self, "modulate", Color.WHITE, 0.05)
	
	if health <= 0:
		died.emit(self)
		queue_free()
		return true
	return false

