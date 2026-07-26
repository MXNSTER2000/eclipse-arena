class_name Enemy
extends CharacterBody2D

## Emitted when the enemy health reaches zero and dies.
signal died(enemy_instance: Enemy)

@export var health: int = 2
@export var speed: float = 130.0
@export var attack_damage: int = 5
@export var attack_cooldown: float = 0.8
@export var attack_range: float = 48.0
@export var knockback_force: float = 380.0

enum State {CHASING, TELEGRAPHING, ATTACKING, RECOVERING, KNOCKBACK}
enum EliteModifier { NONE, SHIELDED, BERSERKER, REFLECTIVE, SUMMONER, VAMPIRIC }

var current_state: State = State.CHASING
var elite_modifier: EliteModifier = EliteModifier.NONE
var shield_hits_left: int = 0
var has_reflected_damage: bool = false
var is_elite: bool = false

var target_player: Node2D = null
var state_timer: float = 0.0
var attack_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO

@onready var telegraph_indicator: Polygon2D = get_node_or_null("IsoGroundContainer/TelegraphIndicator")
@onready var visual_swipe: Polygon2D = get_node_or_null("IsoGroundContainer/VisualSwipe")
@onready var visual_capsule: Polygon2D = get_node_or_null("VisualCapsule")
@onready var sfx_player: AudioStreamPlayer = _ensure_sfx_player()
const ToneGen = preload("res://scenes/audio/tone_generator.gd")
const BUTTON_PROMPT_SCENE = preload("res://scenes/ui/button_prompt.tscn")
var prompt_inst: Node2D = null

static var _sfx_cache: Dictionary = {}
static var _sfx_generators: Dictionary = {}

func _ensure_sfx_player() -> AudioStreamPlayer:
	var existing = find_child("EnemySFX", false, false)
	if is_instance_valid(existing):
		return existing
	var player := AudioStreamPlayer.new()
	player.name = "EnemySFX"
	player.bus = "SFX"
	add_child(player)
	return player

static func _get_sfx(key: String, generator: Callable) -> AudioStream:
	if not _sfx_cache.has(key):
		_sfx_cache[key] = generator.call()
	return _sfx_cache[key]

func _play_sfx(sfx_name: String) -> void:
	if is_instance_valid(sfx_player):
		sfx_player.stream = _get_sfx(sfx_name, _sfx_generators[sfx_name])
		sfx_player.play()

func _initialize_sfx_generators() -> void:
	if _sfx_generators.is_empty():
		_sfx_generators = {
			"hit": func(): return ToneGen.sine_wave(0.06, 300.0),
			"death": func(): return ToneGen.sweep(0.25, 400.0, 100.0),
			"attack": func(): return ToneGen.saw_wave(0.10, 200.0),
		}

func _ready() -> void:
	add_to_group("enemies")
	_initialize_sfx_generators()
	if telegraph_indicator:
		telegraph_indicator.visible = false
	if visual_swipe:
		visual_swipe.visible = false

	if BUTTON_PROMPT_SCENE:
		prompt_inst = BUTTON_PROMPT_SCENE.instantiate() as Node2D
		if prompt_inst:
			prompt_inst.position = Vector2(0, -42)
			prompt_inst.visible = false
			add_child(prompt_inst)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]

	if is_instance_valid(prompt_inst):
		var max_hp = health
		var _max_health_check = get("max_health")
		if _max_health_check != null:
			max_hp = int(_max_health_check)
		var exec_threshold = maxi(1, int(round(float(max_hp) * 0.25)))
		if health > 0 and max_hp > 5 and health <= exec_threshold:
			if prompt_inst.has_method("show_prompt"):
				prompt_inst.show_prompt("[F]", "EXECUTE", Color(1.0, 0.2, 0.3, 1.0))
		elif current_state == State.TELEGRAPHING:
			if prompt_inst.has_method("show_prompt"):
				prompt_inst.show_prompt("[F]", "PARRY!", Color(1.0, 0.85, 0.1, 1.0))
		else:
			if prompt_inst.has_method("hide_prompt"):
				prompt_inst.hide_prompt()
	match current_state:
		State.CHASING:
			_process_chasing(delta)
		State.TELEGRAPHING:
			_process_telegraphing(delta)
		State.ATTACKING:
			_process_attacking(delta)
		State.RECOVERING:
			_process_recovering(delta)
		State.KNOCKBACK:
			_process_knockback(delta)

func _process_chasing(_delta: float) -> void:
	if not is_instance_valid(target_player):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var dist = global_position.distance_to(target_player.global_position)
	if dist <= attack_range:
		_start_telegraph()
		return

	var direction: Vector2 = (target_player.global_position - global_position).normalized()
	velocity = direction * speed
	move_and_slide()

func _start_telegraph() -> void:
	current_state = State.TELEGRAPHING
	state_timer = 0.2 # 0.2s wind-up telegraph
	velocity = Vector2.ZERO

	if is_instance_valid(target_player):
		var facing_angle = (target_player.global_position - global_position).angle()
		if telegraph_indicator:
			telegraph_indicator.rotation = facing_angle
			telegraph_indicator.visible = true
			telegraph_indicator.modulate = Color(1.0, 1.0, 1.0, 0.4)

	# Telegraph visual flash
	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(2.5, 0.4, 0.4, 1.0), 0.1)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.1)

func _process_telegraphing(delta: float) -> void:
	state_timer -= delta
	if telegraph_indicator and is_instance_valid(target_player):
		var facing_angle = (target_player.global_position - global_position).angle()
		telegraph_indicator.rotation = facing_angle
		telegraph_indicator.modulate.a = 0.4 + (1.0 - (state_timer / 0.2)) * 0.5

	if state_timer <= 0.0:
		_execute_attack_swipe()

func _execute_attack_swipe() -> void:
	current_state = State.ATTACKING
	state_timer = 0.12
	_play_sfx("attack")

	if telegraph_indicator:
		telegraph_indicator.visible = false

	var attack_dir = Vector2.RIGHT
	if is_instance_valid(target_player):
		attack_dir = (target_player.global_position - global_position).normalized()
		if visual_swipe:
			visual_swipe.rotation = attack_dir.angle()
			visual_swipe.visible = true
			visual_swipe.modulate = Color(1.0, 0.25, 0.1, 0.95)

	# Deal impact damage + knockback to Player
	if is_instance_valid(target_player):
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= attack_range + 18.0:
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage, attack_dir * knockback_force)
				if is_elite and elite_modifier == EliteModifier.VAMPIRIC:
					health += 1
					FloatingText.spawn(get_tree().current_scene, "+1 HP VAMP", global_position + Vector2(0, -18), FloatingText.TextType.HEAL)

func _process_attacking(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		if visual_swipe:
			visual_swipe.visible = false
		current_state = State.RECOVERING
		state_timer = attack_cooldown

func _process_recovering(delta: float) -> void:
	state_timer -= delta
	velocity = velocity.move_toward(Vector2.ZERO, speed * 5.0 * delta)
	move_and_slide()

	if state_timer <= 0.0:
		current_state = State.CHASING

func _process_knockback(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, speed * 12.0 * delta)
	move_and_slide()

	if knockback_velocity.length_squared() < 100.0:
		current_state = State.CHASING

## Applies damage and optional knockback impulse to the enemy.
func take_damage(amount: int, is_crit: bool = false, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	if is_elite:
		if elite_modifier == EliteModifier.SHIELDED and shield_hits_left > 0:
			shield_hits_left -= 1
			FloatingText.spawn(get_tree().current_scene, "SHIELDED (%d)" % shield_hits_left, global_position + Vector2(0, -18), FloatingText.TextType.NORMAL)
			return false

		if elite_modifier == EliteModifier.REFLECTIVE and not has_reflected_damage:
			has_reflected_damage = true
			if is_instance_valid(target_player) and target_player.has_method("take_damage"):
				target_player.take_damage(int(round(float(amount) * 0.5)), Vector2.ZERO)
				FloatingText.spawn(get_tree().current_scene, "REFLECT!", global_position + Vector2(0, -18), FloatingText.TextType.CRIT)

	health -= amount
	_play_sfx("hit")

	if knockback_dir.length_squared() > 0.01:
		current_state = State.KNOCKBACK
		knockback_velocity = knockback_dir.normalized() * 320.0

	# Spawn Floating Combat Text
	var text_str = "CRIT %d!" % amount if is_crit else "%d" % amount
	var text_type = FloatingText.TextType.CRIT if is_crit else FloatingText.TextType.NORMAL
	FloatingText.spawn(get_tree().current_scene, text_str, global_position + Vector2(0, -18), text_type)

	# Visual hit flash
	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(2.5, 0.3, 0.3, 1.0), 0.05)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.05)

	if health <= 0:
		if is_elite and elite_modifier == EliteModifier.SUMMONER:
			var swarm_scene = load("res://scenes/enemy/swarm_enemy.tscn") as PackedScene
			if swarm_scene:
				for i in range(2):
					var sw = swarm_scene.instantiate()
					sw.global_position = global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
					get_tree().current_scene.call_deferred("add_child", sw)

		_play_sfx("death")
		died.emit(self)
		queue_free()
		return true

	return false

## Applies stun and optional scatter impulse to the enemy.
func apply_stun(duration: float = 0.5, scatter_impulse: Vector2 = Vector2.ZERO) -> void:
	var was_already_stunned = (current_state == State.KNOCKBACK)
	current_state = State.KNOCKBACK
	if scatter_impulse.length_squared() > 0.01:
		knockback_velocity = scatter_impulse
	state_timer = maxf(state_timer, duration)

	if not was_already_stunned:
		FloatingText.spawn(get_tree().current_scene, "STUNNED!", global_position + Vector2(0, -18), FloatingText.TextType.NORMAL)

	if visual_capsule:
		var tween = create_tween()
		tween.tween_property(visual_capsule, "modulate", Color(0.6, 0.6, 0.6, 1.0), 0.08)
		tween.tween_property(visual_capsule, "modulate", Color.WHITE, 0.08)

func make_elite(mod_type: EliteModifier = EliteModifier.NONE) -> void:
	is_elite = true
	scale = Vector2(1.25, 1.25)
	
	if mod_type == EliteModifier.NONE:
		var choices = [EliteModifier.SHIELDED, EliteModifier.BERSERKER, EliteModifier.REFLECTIVE, EliteModifier.SUMMONER, EliteModifier.VAMPIRIC]
		elite_modifier = choices[randi() % choices.size()]
	else:
		elite_modifier = mod_type

	match elite_modifier:
		EliteModifier.SHIELDED:
			shield_hits_left = 3
			modulate = Color(0.7, 0.3, 1.0, 1.0)
		EliteModifier.BERSERKER:
			speed *= 1.8
			health = maxi(1, int(round(float(health) * 0.6)))
			modulate = Color(1.0, 0.2, 0.2, 1.0)
		EliteModifier.REFLECTIVE:
			modulate = Color(0.2, 0.8, 1.0, 1.0)
		EliteModifier.SUMMONER:
			modulate = Color(1.0, 0.9, 0.2, 1.0)
		EliteModifier.VAMPIRIC:
			modulate = Color(0.3, 1.0, 0.3, 1.0)
