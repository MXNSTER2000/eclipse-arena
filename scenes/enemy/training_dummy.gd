class_name TrainingDummy
extends CharacterBody2D

signal damage_received(amount: int, is_crit: bool)
signal died(dummy_inst: TrainingDummy)

enum DummyType { STATIC, ATTACKING, LOW_HP }
@export var dummy_type: DummyType = DummyType.STATIC

@export var max_health: int = 1000
@export var health: int = 1000
@export var attack_cooldown: float = 2.0

var target_player: Node2D = null
var attack_timer: float = 0.0

@onready var visual_capsule: Polygon2D = get_node_or_null("VisualCapsule")
@onready var visual_swipe: Polygon2D = get_node_or_null("IsoGroundContainer/VisualSwipe")
@onready var type_label: Label = get_node_or_null("TypeLabel")

const ENEMY_PROJECTILE_SCENE = preload("res://scenes/enemy/projectile/enemy_projectile.tscn")
const BUTTON_PROMPT_SCENE = preload("res://scenes/ui/button_prompt.tscn")
var prompt_inst: Node2D = null

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("training_dummies")
	
	if BUTTON_PROMPT_SCENE:
		prompt_inst = BUTTON_PROMPT_SCENE.instantiate() as Node2D
		if prompt_inst:
			prompt_inst.position = Vector2(0, -68)
			prompt_inst.visible = false
			add_child(prompt_inst)
	
	match dummy_type:
		DummyType.STATIC:
			max_health = 999999
			health = 999999
			if type_label:
				type_label.text = "STATIC DUMMY"
			if visual_capsule:
				visual_capsule.color = Color(0.2, 0.8, 1.0, 1.0)
		DummyType.ATTACKING:
			max_health = 999999
			health = 999999
			if type_label:
				type_label.text = "ATTACKING DUMMY"
			if visual_capsule:
				visual_capsule.color = Color(1.0, 0.85, 0.1, 1.0)
		DummyType.LOW_HP:
			max_health = 20
			health = 4
			if type_label:
				type_label.text = "EXECUTION DUMMY (LOW HP)"
			if visual_capsule:
				visual_capsule.color = Color(1.0, 0.25, 0.25, 1.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]

	if dummy_type == DummyType.ATTACKING and is_instance_valid(target_player):
		attack_timer += delta
		if attack_timer >= attack_cooldown:
			attack_timer = 0.0
			_perform_dummy_attack()

	if is_instance_valid(prompt_inst):
		if dummy_type == DummyType.LOW_HP or (health <= float(max_health) * 0.25 and dummy_type != DummyType.STATIC):
			if prompt_inst.has_method("show_prompt"):
				prompt_inst.show_prompt("[F]", "EXECUTE", Color(1.0, 0.2, 0.3, 1.0))
		elif dummy_type == DummyType.ATTACKING and attack_timer >= attack_cooldown - 0.6:
			if prompt_inst.has_method("show_prompt"):
				prompt_inst.show_prompt("[F]", "PARRY!", Color(1.0, 0.85, 0.1, 1.0))
		else:
			if prompt_inst.has_method("hide_prompt"):
				prompt_inst.hide_prompt()

func _perform_dummy_attack() -> void:
	if not is_instance_valid(target_player):
		return

	var facing_dir = (target_player.global_position - global_position).normalized()
	
	if randf() < 0.5:
		# Ranged projectile attack for Parry reflection practice
		if ENEMY_PROJECTILE_SCENE:
			var proj = ENEMY_PROJECTILE_SCENE.instantiate() as Node2D
			if proj:
				proj.global_position = global_position + facing_dir * 16.0
				proj.set("direction", facing_dir)
				proj.set("speed", 320.0)
				proj.set("damage", 5)
				get_tree().current_scene.add_child(proj)
				FloatingText.spawn(get_tree().current_scene, "FIRE PROJECTILE!", global_position + Vector2(0, -20), FloatingText.TextType.NORMAL)
	else:
		# Close range swipe attack
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= 80.0:
			if target_player.has_method("take_damage"):
				target_player.take_damage(5, facing_dir * 200.0)
				FloatingText.spawn(get_tree().current_scene, "SWIPE ATTACK!", global_position + Vector2(0, -20), FloatingText.TextType.NORMAL)

func take_damage(amount: int, is_crit: bool = false, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	if knockback_dir.length_squared() > 0.01 and dummy_type != DummyType.STATIC:
		velocity = knockback_dir.normalized() * 150.0
		move_and_slide()

	if dummy_type != DummyType.STATIC and dummy_type != DummyType.ATTACKING:
		health -= amount

	damage_received.emit(amount, is_crit)

	var text_str = "CRIT %d!" % amount if is_crit else "%d" % amount
	var text_type = FloatingText.TextType.CRIT if is_crit else FloatingText.TextType.NORMAL
	FloatingText.spawn(get_tree().current_scene, text_str, global_position + Vector2(0, -24), text_type)

	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(2.5, 0.4, 0.4, 1.0), 0.05)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.05)

	if health <= 0:
		died.emit(self)
		queue_free()
		return true

	return false

var _last_stun_text_time: float = 0.0

func apply_stun(_duration: float = 0.5, scatter_impulse: Vector2 = Vector2.ZERO) -> void:
	if scatter_impulse.length_squared() > 0.01 and dummy_type != DummyType.STATIC:
		velocity = scatter_impulse
		move_and_slide()

	var now = Time.get_ticks_msec() / 1000.0
	if now - _last_stun_text_time > 0.4:
		_last_stun_text_time = now
		FloatingText.spawn(get_tree().current_scene, "DUMMY STUNNED!", global_position + Vector2(0, -20), FloatingText.TextType.NORMAL)
