class_name GameHUD
extends CanvasLayer

@onready var dota_console: PanelContainer = get_node_or_null("Control/DotaConsole") as PanelContainer
@onready var player_hp_trail: ProgressBar = get_node_or_null("Control/DotaConsole/Margin/VBox/TopHP/PlayerHPContainer/PlayerHPTrail") as ProgressBar
@onready var player_hp_bar: ProgressBar = get_node_or_null("Control/DotaConsole/Margin/VBox/TopHP/PlayerHPContainer/PlayerHPBar") as ProgressBar
@onready var health_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/TopHP/HealthLabel") as Label

@onready var slot_dash: Control = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash") as Control
@onready var dash_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownOverlay") as ColorRect
@onready var dash_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotDash/CooldownLabel") as Label

@onready var slot_spin: Control = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin") as Control
@onready var spin_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownOverlay") as ColorRect
@onready var spin_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotBladeSpin/SpinCooldownLabel") as Label

@onready var slot_ult: Control = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate") as Control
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
	if is_instance_valid(dota_console):
		var console_bg = StyleBoxFlat.new()
		console_bg.bg_color = Color(0.05, 0.06, 0.09, 0.85)
		console_bg.border_width_left = 2
		console_bg.border_width_top = 2
		console_bg.border_width_right = 2
		console_bg.border_width_bottom = 2
		console_bg.border_color = Color(0.0, 0.8, 1.0, 0.4)
		console_bg.corner_radius_top_left = 6
		console_bg.corner_radius_top_right = 6
		console_bg.corner_radius_bottom_left = 6
		console_bg.corner_radius_bottom_right = 6
		dota_console.add_theme_stylebox_override("panel", console_bg)

	if is_instance_valid(player_hp_bar):
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color(0.0, 0.9, 0.7, 0.9)
		fill.border_width_left = 1
		fill.border_color = Color(1.0, 1.0, 1.0, 0.5)
		fill.corner_radius_top_left = 3
		fill.corner_radius_bottom_left = 3
		player_hp_bar.add_theme_stylebox_override("fill", fill)

		var empty_bg = StyleBoxEmpty.new()
		player_hp_bar.add_theme_stylebox_override("background", empty_bg)
		
	if is_instance_valid(player_hp_trail):
		var trail_fill = StyleBoxFlat.new()
		trail_fill.bg_color = Color(0.95, 0.25, 0.3, 0.95)
		trail_fill.corner_radius_top_left = 3
		trail_fill.corner_radius_bottom_left = 3
		player_hp_trail.add_theme_stylebox_override("fill", trail_fill)

		var bg = StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.08, 0.12, 0.7)
		bg.border_width_left = 1
		bg.border_width_top = 1
		bg.border_width_right = 1
		bg.border_width_bottom = 1
		bg.border_color = Color(0.3, 0.4, 0.5, 0.4)
		bg.corner_radius_top_left = 4
		bg.corner_radius_bottom_left = 4
		player_hp_trail.add_theme_stylebox_override("background", bg)

	_style_skill_slot(slot_dash, Color(0.0, 0.85, 1.0, 0.8))
	_style_skill_slot(slot_spin, Color(1.0, 0.55, 0.1, 0.8))
	_style_skill_slot(slot_ult, Color(1.0, 0.85, 0.0, 0.9))

	_apply_icon_texture(slot_dash, "res://scenes/ui/icons/dash_icon.png")
	_apply_icon_texture(slot_spin, "res://scenes/ui/icons/spin_icon.png")
	_apply_icon_texture(slot_ult, "res://scenes/ui/icons/overclock_icon.png")

func _apply_icon_texture(slot: Control, path: String) -> void:
	if not is_instance_valid(slot): return
	var icon_rect = slot.get_node_or_null("Icon") as TextureRect
	if not is_instance_valid(icon_rect): return
	var tex = _load_icon_texture(path)
	if tex:
		icon_rect.texture = tex

func _load_icon_texture(path: String) -> Texture2D:
	var global_p = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(global_p):
		var img = Image.load_from_file(global_p)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if FileAccess.file_exists(path):
		var img = Image.load_from_file(path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _style_skill_slot(slot: Control, border_color: Color) -> void:
	if not is_instance_valid(slot): return
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.9)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border_color
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	slot.add_theme_stylebox_override("panel", sb)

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
		var old_val = player_hp_bar.value
		player_hp_bar.max_value = max_val
		player_hp_bar.value = current
		
		if is_instance_valid(player_hp_trail):
			player_hp_trail.max_value = max_val
			if current < old_val:
				shake_hud()
				var tw = create_tween()
				tw.tween_property(player_hp_trail, "value", float(current), 0.4).set_delay(0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				player_hp_trail.value = current

	if health_label:
		health_label.text = "INTEGRITY: %d / %d" % [current, max_val]

func shake_hud() -> void:
	if not is_instance_valid(dota_console): return
	var tw = create_tween()
	var original_pos = dota_console.position
	for i in range(4):
		var shake_offset = Vector2(randf_range(-4, 4), randf_range(-4, 4))
		tw.tween_property(dota_console, "position", original_pos + shake_offset, 0.04)
	tw.tween_property(dota_console, "position", original_pos, 0.04)

func update_dash(current: int, max_val: int, progress: float) -> void:
	if dash_cd_label:
		if current < max_val:
			dash_cd_label.text = "%d/%d" % [current, max_val]
		else:
			dash_cd_label.text = ""
	if is_instance_valid(dash_cd_overlay):
		var was_visible = dash_cd_overlay.visible
		dash_cd_overlay.visible = (current < max_val)
		dash_cd_overlay.anchor_top = 1.0 - progress
		if was_visible and not dash_cd_overlay.visible:
			_flash_skill_slot(slot_dash)

func update_spin(current: float, max_val: float) -> void:
	if spin_cd_label:
		if current > 0.0:
			spin_cd_label.text = "%.1fs" % current
		else:
			spin_cd_label.text = ""
	if is_instance_valid(spin_cd_overlay):
		var was_visible = spin_cd_overlay.visible
		spin_cd_overlay.visible = (current > 0.0)
		spin_cd_overlay.anchor_top = (current / max_val) if max_val > 0.0 else 0.0
		if was_visible and not spin_cd_overlay.visible:
			_flash_skill_slot(slot_spin)

func update_overclock_gauge(gauge: float) -> void:
	if ult_cd_label:
		if gauge >= 1.0:
			ult_cd_label.text = ""
		else:
			var pct = ceil(gauge * 100)
			ult_cd_label.text = "%d%%" % pct

	if is_instance_valid(ult_cd_overlay):
		if gauge >= 1.0:
			var was_building = ult_cd_overlay.visible
			ult_cd_overlay.visible = false
			if was_building:
				_flash_skill_slot(slot_ult)
		else:
			ult_cd_overlay.visible = true
			ult_cd_overlay.modulate = Color(0.85, 0.85, 0.9, 0.4)
			ult_cd_overlay.anchor_top = 1.0 - gauge

func update_overclock_active(time_left: float, _duration: float) -> void:
	if ult_cd_label:
		if time_left > 0.0:
			ult_cd_label.text = "%.1fs" % time_left
		else:
			ult_cd_label.text = ""

	if is_instance_valid(ult_cd_overlay):
		if time_left > 0.0:
			ult_cd_overlay.visible = true
			ult_cd_overlay.modulate = Color(1.0, 0.85, 0.1, 0.3)
			ult_cd_overlay.anchor_top = 0.0

func _flash_skill_slot(slot: Control) -> void:
	if not is_instance_valid(slot): return
	var tw = create_tween()
	slot.modulate = Color(2.0, 2.0, 2.0, 1.0)
	tw.tween_property(slot, "modulate", Color.WHITE, 0.3)

func update_dagger_marks(current: int, _max_val: int) -> void:
	if soul_orbs_container:
		for i in range(soul_orbs_container.get_child_count()):
			var orb = soul_orbs_container.get_child(i) as CanvasItem
			if orb:
				orb.modulate = Color(0.0, 0.95, 1.0, 1.0) if i < current else Color(0.15, 0.15, 0.2, 0.3)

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
