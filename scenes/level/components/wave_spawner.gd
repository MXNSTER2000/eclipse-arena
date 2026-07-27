class_name WaveSpawner
extends Node2D

signal enemy_spawned(enemy_inst: Node2D)
signal boss_spawned(boss_inst: Node2D)

@export var enemy_scene: PackedScene = preload("res://scenes/enemy/enemy.tscn")
@export var ranged_enemy_scene: PackedScene = preload("res://scenes/enemy/ranged_enemy.tscn")
@export var charger_enemy_scene: PackedScene = preload("res://scenes/enemy/charger_enemy.tscn")
@export var swarm_enemy_scene: PackedScene = preload("res://scenes/enemy/swarm_enemy.tscn")
@export var mini_boss_scene: PackedScene = preload("res://scenes/enemy/mini_boss.tscn")

@export var spawn_radius: float = 750.0

@onready var timer: Timer = get_node_or_null("Timer") as Timer
var target_player: Node2D = null
var enemies_defeated: int = 0
var next_boss_kill_milestone: int = 50
var active_boss: Node = null

func _ready() -> void:
	if not is_instance_valid(timer):
		timer = Timer.new()
		timer.name = "Timer"
		add_child(timer)

	timer.timeout.connect(_on_timer_timeout)
	timer.start(1.8)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]

func _on_timer_timeout() -> void:
	if not is_instance_valid(target_player):
		return

	if enemies_defeated >= next_boss_kill_milestone and not is_instance_valid(active_boss):
		_spawn_mini_boss()
		next_boss_kill_milestone += 50
	else:
		_spawn_regular_enemy()

func record_enemy_killed() -> void:
	enemies_defeated += 1
	_update_wave_spawn_rate()

func _update_wave_spawn_rate() -> void:
	if not is_instance_valid(timer):
		return
	if enemies_defeated >= 45:
		timer.wait_time = 0.8
	elif enemies_defeated >= 25:
		timer.wait_time = 1.0
	elif enemies_defeated >= 10:
		timer.wait_time = 1.4
	else:
		timer.wait_time = 1.8

## Returns the HP scaling multiplier based on current kill count.
## +7% per 10 kills, compounding.
func _get_hp_scale() -> float:
	var milestone = floori(float(enemies_defeated) / 10.0)
	return pow(1.07, float(milestone))

## Applies wave-based HP scaling to a freshly spawned enemy.
func _apply_hp_scaling(enemy_inst: Node2D) -> void:
	var scale_mult = _get_hp_scale()
	if scale_mult <= 1.0:
		return
	if "health" in enemy_inst:
		var base_hp = int(enemy_inst.health)
		var scaled_hp = maxi(base_hp, int(round(float(base_hp) * scale_mult)))
		enemy_inst.health = scaled_hp
		if "max_health" in enemy_inst:
			enemy_inst.max_health = scaled_hp

func _get_random_spawn_pos() -> Vector2:
	var max_x = 750.0
	var max_y = 350.0
	var min_dist_from_player = 220.0
	var best_pos = global_position
	var max_found_dist = -1.0

	var player_pos = target_player.global_position if is_instance_valid(target_player) else Vector2.ZERO

	for i in range(30):
		var rx = randf_range(-max_x, max_x)
		var limit_y = max_y * (1.0 - abs(rx) / max_x)
		var ry = randf_range(-limit_y, limit_y)
		var candidate = Vector2(rx, ry)

		var dist = candidate.distance_to(player_pos)
		if dist >= min_dist_from_player:
			return candidate

		if dist > max_found_dist:
			max_found_dist = dist
			best_pos = candidate

	return best_pos

func _spawn_regular_enemy() -> void:
	var pool = [enemy_scene, enemy_scene, enemy_scene]
	if enemies_defeated >= 5 and ranged_enemy_scene:
		pool.append(ranged_enemy_scene)
		pool.append(ranged_enemy_scene)
	if enemies_defeated >= 12 and charger_enemy_scene:
		pool.append(charger_enemy_scene)
	if enemies_defeated >= 20 and swarm_enemy_scene:
		pool.append(swarm_enemy_scene)

	var chosen_scene = pool[randi() % pool.size()]
	if chosen_scene == null:
		chosen_scene = enemy_scene

	# Swarm enemies spawn in batches in late game
	var spawn_count = 1
	if chosen_scene == swarm_enemy_scene:
		if enemies_defeated >= 40:
			spawn_count = 3
		elif enemies_defeated >= 25:
			spawn_count = 2

	for _i in range(spawn_count):
		var enemy_inst = chosen_scene.instantiate() as Node2D
		if is_instance_valid(enemy_inst):
			enemy_inst.global_position = _get_random_spawn_pos()
			if "target_player" in enemy_inst:
				enemy_inst.target_player = target_player

			if enemies_defeated >= 40 and randf() < 0.15 and enemy_inst.has_method("make_elite"):
				enemy_inst.make_elite()

			get_tree().current_scene.add_child(enemy_inst)
			_apply_hp_scaling(enemy_inst)
			enemy_spawned.emit(enemy_inst)

func _spawn_mini_boss() -> void:
	if mini_boss_scene == null or not is_instance_valid(target_player):
		return

	var boss_inst = mini_boss_scene.instantiate() as Node2D
	if is_instance_valid(boss_inst):
		boss_inst.global_position = _get_random_spawn_pos()
		if "target_player" in boss_inst:
			boss_inst.target_player = target_player
		active_boss = boss_inst
		get_tree().current_scene.add_child(boss_inst)
		_apply_hp_scaling(boss_inst)
		boss_spawned.emit(boss_inst)
