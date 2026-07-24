class_name ProceduralGenerator
extends Node

const ELEVATOR_SCENE = preload("res://scenes/level/elevator_exit.tscn")
const SWARM_SCENE = preload("res://scenes/enemy/swarm_enemy.tscn")
const ENEMY_SCENE = preload("res://scenes/enemy/enemy.tscn")
const RANGED_SCENE = preload("res://scenes/enemy/ranged_enemy.tscn")
const CHARGER_SCENE = preload("res://scenes/enemy/charger_enemy.tscn")
const BOSS_SCENE = preload("res://scenes/enemy/mini_boss.tscn")

## Generates an Arasaka-Style Grand Corporate Floor Level for [param floor_num].
static func generate_level(parent: Node2D, floor_num: int) -> Dictionary:
	var result = {
		"player_start": Vector2.ZERO,
		"elevator_exit": null,
		"total_enemies": 0
	}
	
	# Determine room count based on floor escalation
	var num_rooms = 3
	if floor_num >= 4 and floor_num <= 6:
		num_rooms = 4
	elif floor_num >= 7 and floor_num <= 9:
		num_rooms = 5
	elif floor_num == 10:
		num_rooms = 1 # Penthouse Boss Arena
		
	var rooms: Array[Rect2] = []
	var room_centers: Array[Vector2] = []
	
	# Room 1 Center (Arrival Lobby / Grand Hall): 1200x800 px
	var r1_size = Vector2(1200, 800)
	rooms.append(Rect2(-r1_size / 2.0, r1_size))
	room_centers.append(Vector2.ZERO)
	result["player_start"] = Vector2.ZERO

	# Generate subsequent connected Grand Executive Halls
	var current_pos = Vector2.ZERO
	for i in range(1, num_rooms):
		var dir_angle = randf_range(-0.4, 0.4) + (i * PI * 0.4)
		var distance = randf_range(1300.0, 1700.0)
		var offset = Vector2(cos(dir_angle), sin(dir_angle) * 0.5) * distance
		current_pos += offset
		
		var room_w = randf_range(1100.0, 1400.0)
		var room_h = randf_range(750.0, 950.0)
		rooms.append(Rect2(current_pos - Vector2(room_w, room_h) / 2.0, Vector2(room_w, room_h)))
		room_centers.append(current_pos)

	# Container Nodes setup with strict Y-Sorting & NavRegion
	var level_root = Node2D.new()
	level_root.name = "ProceduralLevelRoot"
	level_root.y_sort_enabled = true
	
	var floor_layer = Node2D.new()
	floor_layer.name = "FloorLayer"
	floor_layer.z_index = -5
	level_root.add_child(floor_layer)

	var nav_region = NavigationRegion2D.new()
	nav_region.name = "NavRegion"
	level_root.add_child(nav_region)

	var entities_container = Node2D.new()
	entities_container.name = "Entities"
	entities_container.y_sort_enabled = true
	level_root.add_child(entities_container)
	
	parent.add_child(level_root)

	# Create Floor Polygons & Cyber Trims for Rooms
	var nav_poly = NavigationPolygon.new()
	var combined_polygons: Array[PackedVector2Array] = []

	for r in rooms:
		var poly = Polygon2D.new()
		poly.color = Color(0.11, 0.09, 0.14, 0.98)
		
		# 2.5D Isometric Diamond Floor Geometry
		var pts = PackedVector2Array([
			r.position + Vector2(r.size.x / 2.0, 0),
			r.position + Vector2(r.size.x, r.size.y / 2.0),
			r.position + Vector2(r.size.x / 2.0, r.size.y),
			r.position + Vector2(0, r.size.y / 2.0)
		])
		poly.polygon = pts
		floor_layer.add_child(poly)
		combined_polygons.append(pts)
		
		# Add Neon Border Trims
		var trim = Line2D.new()
		trim.points = PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		trim.width = 3.0
		trim.default_color = Color(0.0, 0.95, 1.0, 0.45)
		trim.z_index = -5
		floor_layer.add_child(trim)

		# Add 4 Corner Cyber Security Pillars (Y-Sorted)
		for p_idx in range(4):
			var pillar_pos = pts[p_idx]
			_spawn_corner_pillar(entities_container, pillar_pos)

	# Connect Rooms with Grand 220px Corridors
	for i in range(room_centers.size() - 1):
		var p1 = room_centers[i]
		var p2 = room_centers[i + 1]
		var line = Line2D.new()
		line.points = PackedVector2Array([p1, p2])
		line.width = 220.0
		line.default_color = Color(0.11, 0.09, 0.14, 0.98)
		line.z_index = -5
		floor_layer.add_child(line)

	# Add Navigation Polygons
	for pts in combined_polygons:
		nav_poly.add_outline(pts)
	nav_poly.make_polygons_from_outlines()
	nav_region.navigation_polygon = nav_poly

	# Spawn Elevator Exit on the Back Wall of the Final Room
	var final_room = rooms[-1]
	var elevator_pos = final_room.position + Vector2(final_room.size.x / 2.0, final_room.size.y * 0.12)
	var elevator_inst = ELEVATOR_SCENE.instantiate() as Area2D
	elevator_inst.global_position = elevator_pos
	entities_container.add_child(elevator_inst)
	result["elevator_exit"] = elevator_inst

	# Spawn Enemies across Rooms (excluding Start Room)
	var spawned_enemies_count = 0
	for i in range(1, room_centers.size()):
		var center = room_centers[i]
		var spawn_count = 5 + floor_num * 2
		if floor_num == 10:
			spawn_count = 1 # Penthouse Boss
			
		for s in range(spawn_count):
			var spawn_pos = center + Vector2(randf_range(-280.0, 280.0), randf_range(-180.0, 180.0))
			var enemy_node = _select_enemy_for_floor(floor_num)
			if is_instance_valid(enemy_node):
				enemy_node.global_position = spawn_pos
				entities_container.add_child(enemy_node)
				spawned_enemies_count += 1
				
				# Connect enemy death to elevator unlock check
				if enemy_node.has_signal("died"):
					enemy_node.died.connect(func(_inst):
						result["total_enemies"] -= 1
						if result["total_enemies"] <= 0 and is_instance_valid(elevator_inst):
							elevator_inst.unlock()
					)

	result["total_enemies"] = spawned_enemies_count
	
	# If floor has no enemies, unlock elevator immediately
	if spawned_enemies_count == 0 and is_instance_valid(elevator_inst):
		elevator_inst.unlock()

	return result

static func _spawn_corner_pillar(container: Node2D, pos: Vector2) -> void:
	var pillar = Node2D.new()
	pillar.global_position = pos
	pillar.y_sort_enabled = true
	
	var visual = Polygon2D.new()
	visual.color = Color(0.18, 0.22, 0.32, 1)
	visual.polygon = PackedVector2Array([-14, -60, 14, -60, 14, 0, -14, 0])
	pillar.add_child(visual)
	
	var neon = Line2D.new()
	neon.points = PackedVector2Array([-14, -60, 14, -60, 14, 0, -14, 0, -14, -60])
	neon.width = 2.0
	neon.default_color = Color(0, 0.95, 1, 0.9)
	pillar.add_child(neon)

	container.add_child(pillar)

static func _select_enemy_for_floor(floor_num: int) -> Node2D:
	if floor_num == 10:
		return BOSS_SCENE.instantiate()
		
	var roll = randf()
	if floor_num <= 3:
		return SWARM_SCENE.instantiate() if roll < 0.6 else ENEMY_SCENE.instantiate()
	elif floor_num <= 6:
		if roll < 0.4: return SWARM_SCENE.instantiate()
		elif roll < 0.7: return RANGED_SCENE.instantiate()
		else: return CHARGER_SCENE.instantiate()
	else:
		if roll < 0.3: return CHARGER_SCENE.instantiate()
		elif roll < 0.7: return RANGED_SCENE.instantiate()
		else: return BOSS_SCENE.instantiate()
