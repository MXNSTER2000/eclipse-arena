extends Node

signal floor_changed(floor_num: int)
signal campaign_completed

const SAVE_PATH := "user://campaign_save.cfg"

@export var available_rooms: Array[PackedScene] = []

var is_campaign_mode: bool = false
var current_floor: int = 1
var max_floors: int = 10
var total_enemies_killed_campaign: int = 0

# Player Upgrade Multipliers & Buffs (Persist across floors)
var bonus_damage_multiplier: float = 1.0
var bonus_speed_multiplier: float = 1.0
var bonus_max_hp: int = 0
var bonus_crit_chance: float = 0.0

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_campaign() -> void:
	var config := ConfigFile.new()
	config.set_value("campaign", "current_floor", current_floor)
	config.set_value("campaign", "total_enemies_killed_campaign", total_enemies_killed_campaign)
	config.set_value("upgrades", "bonus_damage_multiplier", bonus_damage_multiplier)
	config.set_value("upgrades", "bonus_speed_multiplier", bonus_speed_multiplier)
	config.set_value("upgrades", "bonus_max_hp", bonus_max_hp)
	config.set_value("upgrades", "bonus_crit_chance", bonus_crit_chance)
	config.save(SAVE_PATH)

func load_save() -> void:
	var config := ConfigFile.new()
	var err := config.load(SAVE_PATH)
	if err != OK:
		return
	current_floor = config.get_value("campaign", "current_floor", 1)
	total_enemies_killed_campaign = config.get_value("campaign", "total_enemies_killed_campaign", 0)
	bonus_damage_multiplier = config.get_value("upgrades", "bonus_damage_multiplier", 1.0)
	bonus_speed_multiplier = config.get_value("upgrades", "bonus_speed_multiplier", 1.0)
	bonus_max_hp = config.get_value("upgrades", "bonus_max_hp", 0)
	bonus_crit_chance = config.get_value("upgrades", "bonus_crit_chance", 0.0)

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)

func start_campaign() -> void:
	is_campaign_mode = true
	reset_campaign()
	_load_current_floor_room()

func continue_campaign() -> void:
	is_campaign_mode = true
	load_save()
	floor_changed.emit(current_floor)
	_load_current_floor_room()

func go_to_elevator_hub() -> void:
	get_tree().change_scene_to_file("res://scenes/level/elevator_hub.tscn")

func load_next_floor() -> void:
	advance_floor()

func advance_floor() -> void:
	if current_floor < max_floors:
		current_floor += 1
		save_campaign()
		floor_changed.emit(current_floor)
		_load_current_floor_room()
	else:
		delete_save()
		campaign_completed.emit()
		is_campaign_mode = false
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _load_current_floor_room() -> void:
	if available_rooms.size() > 0:
		var room_idx = randi() % available_rooms.size()
		var chosen_room = available_rooms[room_idx]
		if chosen_room:
			get_tree().change_scene_to_packed(chosen_room)
			return
			
	# Fallback if available_rooms is empty
	get_tree().change_scene_to_file("res://scenes/level/room_template_a.tscn")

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
		
	if "attack_damage_multiplier" in player:
		player.attack_damage_multiplier = bonus_damage_multiplier
	elif "base_attack_damage" in player:
		player.base_attack_damage = int(round(player.base_attack_damage * bonus_damage_multiplier))

	if "movement" in player and is_instance_valid(player.movement):
		player.movement.max_speed *= bonus_speed_multiplier
	elif "max_speed" in player:
		player.max_speed *= bonus_speed_multiplier
	elif "speed" in player:
		player.speed *= bonus_speed_multiplier

	if "max_health" in player and bonus_max_hp > 0:
		player.max_health += bonus_max_hp
		player.current_health = player.max_health

	if "crit_chance" in player:
		player.crit_chance = clampf(player.crit_chance + bonus_crit_chance, 0.0, 1.0)
