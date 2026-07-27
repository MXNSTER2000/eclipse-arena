class_name ChargerEnemy
extends Enemy

@export var charge_damage: int = 14
@export var charge_speed: float = 400.0
@export var charge_distance: float = 300.0
@export var charge_telegraph_time: float = 0.6
@export var charge_cooldown: float = 3.0
@export var stun_duration: float = 1.2
@export var charge_trigger_range: float = 250.0

enum ChargerState { WALKING, TELEGRAPHING, CHARGING, STUNNED }
var current_charger_state: ChargerState = ChargerState.WALKING

var telegraph_timer: float = 0.0
var charge_cooldown_timer: float = 0.0
var stun_timer: float = 0.0
var charge_direction: Vector2 = Vector2.ZERO
var distance_charged: float = 0.0

var base_modulate: Color = Color.WHITE

func _ready() -> void:
	super()
	_sfx_generators["telegraph"] = func(): return ToneGen.sine_wave(0.6, 150.0)
	_sfx_generators["charge"] = func(): return ToneGen.sweep(0.3, 200.0, 600.0)
	_sfx_generators["stun"] = func(): return ToneGen.sine_wave(0.25, 100.0)
	health = 65
	speed = 90
	attack_damage = 8
	base_modulate = modulate

func _physics_process(delta: float) -> void:
	if attack_timer > 0.0:
		attack_timer -= delta
		
	if charge_cooldown_timer > 0.0:
		charge_cooldown_timer -= delta
		
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]
			
	if not is_instance_valid(target_player):
		return

	match current_charger_state:
		ChargerState.WALKING:
			modulate = base_modulate
			var dist_to_player = global_position.distance_to(target_player.global_position)
			
			# Transition to charge telegraph when in range and cooldown is ready
			if dist_to_player < charge_trigger_range and charge_cooldown_timer <= 0.0:
				current_charger_state = ChargerState.TELEGRAPHING
				_play_sfx("telegraph")
				telegraph_timer = charge_telegraph_time
				charge_direction = global_position.direction_to(target_player.global_position)
				velocity = Vector2.ZERO
			else:
				velocity = global_position.direction_to(target_player.global_position) * speed
				move_and_slide()
				_check_contact_damage()
				
		ChargerState.TELEGRAPHING:
			telegraph_timer -= delta
			# Rapid purple/white flash during wind-up
			var flash = (sin(telegraph_timer * 30.0) + 1.0) / 2.0
			modulate = base_modulate.lerp(Color(2.0, 0.5, 2.0, 1.0), flash)
			
			if telegraph_timer <= 0.0:
				current_charger_state = ChargerState.CHARGING
				_play_sfx("charge")
				distance_charged = 0.0
				modulate = base_modulate
				
		ChargerState.CHARGING:
			velocity = charge_direction * charge_speed
			var frame_distance = charge_speed * delta
			distance_charged += frame_distance
			
			move_and_slide()
			_check_charge_damage()
			
			if distance_charged >= charge_distance:
				current_charger_state = ChargerState.STUNNED
				_play_sfx("stun")
				stun_timer = stun_duration
				velocity = Vector2.ZERO
				
		ChargerState.STUNNED:
			# Gray dazed visual during stun — punish window for the player
			modulate = Color(0.5, 0.5, 0.5, 1.0)
			stun_timer -= delta
			if stun_timer <= 0.0:
				modulate = base_modulate
				charge_cooldown_timer = charge_cooldown
				current_charger_state = ChargerState.WALKING

## Contact damage during walking state only.
func _check_contact_damage() -> void:
	if attack_timer <= 0.0 and is_instance_valid(target_player):
		if global_position.distance_to(target_player.global_position) < 38.0:
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage)
			attack_timer = attack_cooldown

## Charge hit deals charge_damage instead of normal contact damage.
func _check_charge_damage() -> void:
	if is_instance_valid(target_player):
		if global_position.distance_to(target_player.global_position) < 38.0:
			if attack_timer <= 0.0:
				if target_player.has_method("take_damage"):
					target_player.take_damage(charge_damage)
				attack_timer = attack_cooldown
