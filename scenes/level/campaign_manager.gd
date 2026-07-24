extends Node

signal floor_changed(floor_num: int)
signal campaign_completed

var is_campaign_mode: bool = false
var current_floor: int = 1
var max_floors: int = 10
var total_enemies_killed_campaign: int = 0

# Player Upgrade Multipliers & Buffs (Persist across floors)
var bonus_damage_multiplier: float = 1.0
var bonus_speed_multiplier: float = 1.0
var bonus_max_hp: int = 0
var bonus_crit_chance: float = 0.0

func start_campaign() -> void:
	is_campaign_mode = true
	current_floor = 1
	total_enemies_killed_campaign = 0
	
	# Reset Stat Multipliers
	bonus_damage_multiplier = 1.0
	bonus_speed_multiplier = 1.0
	bonus_max_hp = 0
	bonus_crit_chance = 0.0
	
	get_tree().change_scene_to_file("res://scenes/level/campaign_level.tscn")

func go_to_elevator_hub() -> void:
	get_tree().change_scene_to_file("res://scenes/level/elevator_hub.tscn")

func advance_floor() -> void:
	if current_floor < max_floors:
		current_floor += 1
		floor_changed.emit(current_floor)
		get_tree().change_scene_to_file("res://scenes/level/campaign_level.tscn")
	else:
		campaign_completed.emit()
		is_campaign_mode = false
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func reset_campaign() -> void:
	is_campaign_mode = false
	current_floor = 1
	total_enemies_killed_campaign = 0
	bonus_damage_multiplier = 1.0
	bonus_speed_multiplier = 1.0
	bonus_max_hp = 0
	bonus_crit_chance = 0.0

func apply_buffs_to_player(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
		
	if "attack_damage" in player:
		player.attack_damage = int(round(player.attack_damage * bonus_damage_multiplier))
	if "speed" in player:
		player.speed *= bonus_speed_multiplier
	if "max_health" in player and bonus_max_hp > 0:
		player.max_health += bonus_max_hp
		player.current_health = player.max_health
	if "crit_chance" in player:
		player.crit_chance = clampf(player.crit_chance + bonus_crit_chance, 0.0, 1.0)
