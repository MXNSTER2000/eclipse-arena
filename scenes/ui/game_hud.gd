class_name GameHUD
extends CanvasLayer

@onready var player_hp_bar: ProgressBar = get_node_or_null("Control/DotaConsole/Margin/VBox/TopHP/PlayerHPBar") as ProgressBar
@onready var health_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/TopHP/HealthLabel") as Label

@onready var dash_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownOverlay") as ColorRect
@onready var dash_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownLabel") as Label

@onready var spin_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownOverlay") as ColorRect
@onready var spin_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownLabel") as Label

# Overclock gauge (reuses the old ultimate slot)
@onready var ult_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownOverlay") as ColorRect
@onready var ult_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownLabel") as Label

@onready var soul_orbs_container: HBoxContainer = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/RightWing/SoulOrbsContainer") as HBoxContainer
@onready var score_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ScoreLabel") as Label
@onready var combo_badge: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ComboBadge") as Label

# Boss Health Bar
@onready var boss_health_bar: Control = get_node_or_null("Control/BossHealthBar") as Control
@onready var boss_hp_bar: ProgressBar = get_node_or_null("Control/BossHealthBar/VBoxContainer/ProgressBar") as ProgressBar
@onready var boss_hp_label: Label = get_node_or_null("Control/BossHealthBar/VBoxContainer/HPTextLabel") as Label

var bound_player: Player = null

func _ready() -> void:
	if is_instance_valid(boss_health_bar):
		boss_health_bar.visible = false
	_setup_hud_style()
	call_deferred("_auto_bind_player")

func _setup_hud_style() -> void:
	if is_instance_valid(player_hp_bar):
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color(0.9, 0.9, 0.95, 0.9)
		fill.border_width_left = 1
		fill.border_color = Color(1.0, 1.0, 1.0, 0.3)
		fill.corner_radius_top_left = 2
		fill.corner_radius_bottom_left = 2
		player_hp_bar.add_theme_stylebox_override("fill", fill)

		var bg = StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.08, 0.12, 0.6)
		bg.border_width_left = 1
		bg.border_width_top = 1
		bg.border_width_right = 1
		bg.border_width_bottom = 1
		bg.border_color = Color(0.5, 0.5, 0.55, 0.3)
		bg.corner_radius_top_left = 3
		bg.corner_radius_bottom_left = 3
		player_hp_bar.add_theme_stylebox_override("background", bg)

func _auto_bind_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		bind_player(players[0] as Player)

func bind_player(player: Player) -> void:
	if not is_instance_valid(player) or bound_player == player:
		return

	bound_player = player
	player.health_changed.connect(update_health)

	if is_instance_valid(player.skills):
		player.skills.dash_charges_updated.connect(update_dash)
		player.skills.dagger_marks_changed.connect(update_dagger_marks)
		player.skills.blade_spin_cooldown_updated.connect(update_spin)
		player.skills.overclock_gauge_changed.connect(update_overclock_gauge)
		player.skills.overclock_active_updated.connect(update_overclock_active)
		update_dagger_marks(player.skills.dagger_marks, player.skills.max_dagger_marks)
		update_dash(player.skills.current_dash_charges, player.skills.max_dash_charges, 1.0)
		update_overclock_gauge(player.skills.overclock_gauge)

	if is_instance_valid(player.combat):
		if player.combat.has_signal("combo_updated"):
			player.combat.combo_updated.connect(update_combo)

	update_health(player.current_health, player.max_health)

func update_health(current: int, max_val: int) -> void:
	if is_instance_valid(player_hp_bar):
		player_hp_bar.max_value = max_val
		player_hp_bar.value = current
	if health_label:
		health_label.text = "INTEGRITY: %d / %d" % [current, max_val]

func update_dash(current: int, max_val: int, progress: float) -> void:
	if dash_cd_label:
		dash_cd_label.text = "%d/%d" % [current, max_val]
	if is_instance_valid(dash_cd_overlay):
		dash_cd_overlay.visible = (current < max_val)
		dash_cd_overlay.anchor_top = 1.0 - progress

func update_spin(current: float, max_val: float) -> void:
	if spin_cd_label:
		spin_cd_label.text = "%.1fs" % current if current > 0.0 else "READY"
	if is_instance_valid(spin_cd_overlay):
		spin_cd_overlay.visible = (current > 0.0)
		spin_cd_overlay.anchor_top = (current / max_val) if max_val > 0.0 else 0.0

# Overclock Gauge display (replaces old cooldown display)
func update_overclock_gauge(gauge: float) -> void:
	if ult_cd_label:
		if gauge >= 1.0:
			ult_cd_label.text = "STANDBY"
		else:
			var pct = ceil(gauge * 100)
			ult_cd_label.text = "%d%%" % pct

	if is_instance_valid(ult_cd_overlay):
		if gauge >= 1.0:
			ult_cd_overlay.visible = true
			ult_cd_overlay.modulate = Color(1.0, 0.85, 0.1, 0.35)
			ult_cd_overlay.anchor_top = 0.0
		else:
			ult_cd_overlay.visible = true
			ult_cd_overlay.modulate = Color(0.85, 0.85, 0.9, 0.25)
			ult_cd_overlay.anchor_top = 1.0 - gauge

func update_overclock_active(time_left: float, _duration: float) -> void:
	if ult_cd_label:
		if time_left > 0.0:
			ult_cd_label.text = "HYPER %.1fs" % time_left
		elif ult_cd_label.text == "HYPER":
			ult_cd_label.text = ""

	if is_instance_valid(ult_cd_overlay):
		if time_left > 0.0:
			ult_cd_overlay.visible = true
			ult_cd_overlay.modulate = Color(1.0, 0.85, 0.1, 0.5)
			ult_cd_overlay.anchor_top = 0.0

func update_dagger_marks(current: int, _max_val: int) -> void:
	if soul_orbs_container:
		for i in range(soul_orbs_container.get_child_count()):
			var orb = soul_orbs_container.get_child(i) as CanvasItem
			if orb:
				orb.modulate = Color(0.9, 0.9, 0.95, 1.0) if i < current else Color(0.15, 0.15, 0.2, 0.3)

func update_combo(count: int, tier: int) -> void:
	if combo_badge:
		if count > 0:
			var tier_names = ["", "REDLINE", "FRENZY", "BLOODLUST", "OVERDRIVE", "UNTOUCHABLE"]
			var tier_str = " (%s)" % tier_names[tier] if tier > 0 else ""
			combo_badge.text = "COMBO x%d%s" % [count, tier_str]
			combo_badge.visible = true
		else:
			combo_badge.visible = false

func update_score(score: int) -> void:
	if score_label:
		score_label.text = "THREATS: %d" % score

func update_boss_hp(current: int, max_val: int, visible_state: bool = true) -> void:
	if is_instance_valid(boss_health_bar):
		boss_health_bar.visible = visible_state
	if is_instance_valid(boss_hp_bar):
		boss_hp_bar.max_value = max_val
		boss_hp_bar.value = current
	if is_instance_valid(boss_hp_label):
		boss_hp_label.text = "HP: %d / %d" % [current, max_val]
