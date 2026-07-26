class_name MiniBoss
extends Enemy

signal boss_health_changed(current: int, max_val: int)
signal boss_defeated

enum BossState { WALKING, SLAM_WINDUP, SLAMMING, SUMMONING, BARRAGE, COOLDOWN }
var current_boss_state: BossState = BossState.WALKING

var slam_damage: int = 12
var slam_radius: float = 120.0
var slam_range: float = 100.0

var barrage_damage: int = 4
var barrage_count: int = 8

var summon_count: int = 3
var max_health: int = 25
var is_berserk: bool = false

var ability_cooldown: float = 3.0
var summon_cooldown: float = 8.0
var slam_cooldown: float = 4.0
var barrage_cooldown: float = 5.0

var summon_timer: float = 0.0
var slam_timer: float = 0.0
var barrage_timer: float = 0.0
var ability_timer: float = 0.0
var boss_state_timer: float = 0.0 # Used for SLAM_WINDUP

const PROJECTILE_SCENE = preload("res://scenes/enemy/projectile/enemy_projectile.tscn")
const ENEMY_SCENE = preload("res://scenes/enemy/enemy.tscn")

func _ready() -> void:
	super._ready() # adds to enemies group
	add_to_group("boss")
	_sfx_generators["slam"] = func(): return ToneGen.noise_burst(0.15, 22050)
	_sfx_generators["summon"] = func(): return ToneGen.sweep(0.3, 400.0, 800.0)
	_sfx_generators["barrage"] = func(): return ToneGen.saw_wave(0.3, 300.0)
	health = max_health
	speed = 60.0
	attack_damage = 10
	
func _physics_process(delta: float) -> void:
	if not is_instance_valid(target_player):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			target_player = players[0]
			
	if attack_timer > 0.0:
		attack_timer -= delta
		
	summon_timer -= delta
	slam_timer -= delta
	barrage_timer -= delta
	ability_timer -= delta
	
	match current_boss_state:
		BossState.WALKING:
			_handle_walking(delta)
		BossState.SLAM_WINDUP:
			_handle_slam_windup(delta)
		BossState.SLAMMING:
			_execute_slam()
		BossState.SUMMONING:
			_execute_summon()
		BossState.BARRAGE:
			_execute_barrage()
		BossState.COOLDOWN:
			_handle_cooldown(delta)

func _handle_walking(_delta: float) -> void:
	if is_instance_valid(target_player):
		var dist = global_position.distance_to(target_player.global_position)
		
		# Check abilities if ready
		if ability_timer <= 0.0:
			if summon_timer <= 0.0:
				current_boss_state = BossState.SUMMONING
				return
			elif slam_timer <= 0.0 and dist < slam_range:
				current_boss_state = BossState.SLAM_WINDUP
				boss_state_timer = 0.5
				return
			elif barrage_timer <= 0.0 and dist < 350.0:
				current_boss_state = BossState.BARRAGE
				return
		
		# Move
		var direction: Vector2 = (target_player.global_position - global_position).normalized()
		velocity = direction * speed
		move_and_slide()
		
		# Contact damage
		if dist <= 45.0 and attack_timer <= 0.0:
			attack_timer = attack_cooldown
			if target_player.has_method("take_damage"):
				target_player.take_damage(attack_damage)

func _handle_slam_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	boss_state_timer -= delta
	
	# Visual telegraph (shake + glow red)
	var visual = get_node_or_null("Visuals")
	if visual:
		var shake = Vector2(randf_range(-2, 2), randf_range(-2, 2))
		visual.position = shake
	modulate = Color(1.5, 0.5, 0.5)
	
	if boss_state_timer <= 0.0:
		if visual:
			visual.position = Vector2.ZERO
		modulate = Color.WHITE
		current_boss_state = BossState.SLAMMING

func _execute_slam() -> void:
	_play_sfx("slam")
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var circle = CircleShape2D.new()
	circle.radius = slam_radius
	query.shape = circle
	query.transform = Transform2D(0, global_position)
	query.collision_mask = 1 # Player layer is 1
	
	var results = space_state.intersect_shape(query)
	for res in results:
		if res.collider and res.collider.is_in_group("player") and res.collider.has_method("take_damage"):
			res.collider.take_damage(slam_damage)
			
	# Apply hitstop feel
	Engine.time_scale = 0.1
	await get_tree().create_timer(0.05, true, false, true).timeout
	Engine.time_scale = 1.0
			
	slam_timer = slam_cooldown
	current_boss_state = BossState.COOLDOWN
	ability_timer = ability_cooldown

func _execute_summon() -> void:
	_play_sfx("summon")
	for i in range(summon_count):
		var enemy = ENEMY_SCENE.instantiate()
		var angle = randf() * TAU
		var dir = Vector2(cos(angle), sin(angle))
		enemy.global_position = global_position + dir * 80.0
		enemy.target_player = target_player
		
		get_tree().current_scene.add_child(enemy)
		
		var main_node = get_tree().current_scene
		if main_node.has_method("_on_enemy_died"):
			enemy.died.connect(main_node._on_enemy_died)
			
	summon_timer = summon_cooldown
	current_boss_state = BossState.COOLDOWN
	ability_timer = ability_cooldown

func _execute_barrage() -> void:
	_play_sfx("barrage")
	var angle_step = TAU / barrage_count
	for i in range(barrage_count):
		var proj = PROJECTILE_SCENE.instantiate()
		proj.global_position = global_position
		var angle = i * angle_step
		var dir = Vector2(cos(angle), sin(angle))
		
		if "direction" in proj:
			proj.direction = dir
		if "damage" in proj:
			proj.damage = barrage_damage
		proj.rotation = dir.angle()
			
		get_tree().current_scene.add_child(proj)
		
	barrage_timer = barrage_cooldown
	current_boss_state = BossState.COOLDOWN
	ability_timer = ability_cooldown

func _handle_cooldown(_delta: float) -> void:
	if ability_timer <= 0.0:
		current_boss_state = BossState.WALKING

func take_damage(amount: int, is_crit: bool = false, knockback_dir: Vector2 = Vector2.ZERO) -> bool:
	var died_from_hit = super.take_damage(amount, is_crit, knockback_dir)
	boss_health_changed.emit(health, max_health)
	
	# Phase 2 Berserk Trigger (<40% HP)
	if not is_berserk and health > 0 and health <= float(max_health) * 0.4:
		is_berserk = true
		speed = 85.0
		ability_cooldown = 2.0
		modulate = Color(1.8, 0.4, 0.4)
		FloatingText.spawn(get_tree().current_scene, "MINI-BOSS BERSERK!", global_position + Vector2(0, -32), FloatingText.TextType.CRIT)
		
	if died_from_hit:
		boss_defeated.emit()
	return died_from_hit
