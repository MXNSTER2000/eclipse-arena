class_name GameHUD
extends CanvasLayer

# ─── NODE REFERENCES ──────────────────────────────────────────────────────────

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

@onready var slot_shuriken: Control = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotShuriken") as Control
@onready var shuriken_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotShuriken/ShurikenCooldownOverlay") as ColorRect
@onready var shuriken_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotShuriken/ShurikenCooldownLabel") as Label

@onready var slot_ult: Control = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate") as Control
@onready var ult_cd_overlay: ColorRect = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownOverlay") as ColorRect
@onready var ult_cd_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/CenterSkills/SlotUltimate/UltCooldownLabel") as Label

@onready var soul_orbs_container: HBoxContainer = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/RightWing/SoulOrbsContainer") as HBoxContainer
@onready var score_label: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ScoreLabel") as Label
@onready var combo_badge: Label = get_node_or_null("Control/DotaConsole/Margin/VBox/BottomRow/LeftWing/ComboBadge") as Label

# Boss Health Bar
@onready var boss_health_bar: Control = get_node_or_null("Control/BossHealthBar") as Control
@onready var boss_hp_bar: ProgressBar = get_node_or_null("Control/BossHealthBar/VBoxContainer/ProgressBar") as ProgressBar
@onready var boss_hp_trail: ProgressBar = null  # Created programmatically
@onready var boss_hp_label: Label = get_node_or_null("Control/BossHealthBar/VBoxContainer/HPTextLabel") as Label
@onready var boss_name_label: Label = get_node_or_null("Control/BossHealthBar/VBoxContainer/BossNameLabel") as Label


# ─── STATE ────────────────────────────────────────────────────────────────────

var bound_player: Player = null
var _hp_segments: Array[ColorRect] = []
var _max_hp: int = 0
var _current_hp: int = 0
var _previous_combo_tier: int = 0
var _previous_dagger_marks: int = 0
var _overclock_gauge_bar: ColorRect = null
var _overclock_gauge_bg: ColorRect = null
var _wave_banner: Label = null
var _low_hp_pulse_tween: Tween = null
var _overclock_pulse_tween: Tween = null
var _skill_slot_borders: Dictionary = {}

const TIER_COLORS := [
	Color(0.9, 0.9, 0.95, 1.0),   # Tier 0: White
	Color(1.0, 0.53, 0.0, 1.0),   # Tier 1: REDLINE - Orange #FF8800
	Color(1.0, 0.2, 0.47, 1.0),   # Tier 2: FRENZY - Hot Pink #FF3377
	Color(1.0, 0.07, 0.07, 1.0),  # Tier 3: BLOODLUST - Red #FF1111
	Color(1.0, 0.0, 1.0, 1.0),    # Tier 4: OVERDRIVE - Magenta #FF00FF
	Color(1.0, 0.84, 0.0, 1.0),   # Tier 5: UNTOUCHABLE - Gold #FFD700
]

const TIER_FONT_SIZES := [14, 16, 18, 20, 22, 24]

const SLOT_KEYBINDS := {
	"SlotDash": "1",
	"SlotBladeSpin": "2",
	"SlotShuriken": "3",
	"SlotUltimate": "4",
}

const SLOT_BORDER_COLORS := {
	"SlotDash": Color(0.0, 0.85, 1.0, 0.8),
	"SlotBladeSpin": Color(1.0, 0.55, 0.1, 0.8),
	"SlotShuriken": Color(0.75, 0.25, 1.0, 0.9),
	"SlotUltimate": Color(1.0, 0.85, 0.0, 0.9),
}


# ─── READY ────────────────────────────────────────────────────────────────────

func _ready() -> void:
	if is_instance_valid(boss_health_bar):
		boss_health_bar.visible = false
	_setup_hud_style()
	_setup_keybind_labels()
	_setup_overclock_gauge()
	_setup_wave_banner()
	_setup_boss_bar_premium()
	_style_soul_orbs()
	call_deferred("_auto_bind_player")


# ─── CONSOLE & HP STYLING ────────────────────────────────────────────────────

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

	# Hide default progress bars - we use segmented HP instead
	if is_instance_valid(player_hp_bar):
		player_hp_bar.visible = false
	if is_instance_valid(player_hp_trail):
		player_hp_trail.visible = false

	_style_skill_slot(slot_dash, SLOT_BORDER_COLORS.get("SlotDash", Color.WHITE))
	_style_skill_slot(slot_spin, SLOT_BORDER_COLORS.get("SlotBladeSpin", Color.WHITE))
	_style_skill_slot(slot_ult, SLOT_BORDER_COLORS.get("SlotUltimate", Color.WHITE))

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
	_skill_slot_borders[slot.name] = border_color


# ─── 1. SEGMENTED HP BAR ─────────────────────────────────────────────────────

func _build_hp_segments(max_val: int) -> void:
	# Clear old segments
	for seg in _hp_segments:
		if is_instance_valid(seg):
			seg.queue_free()
	_hp_segments.clear()

	var container = get_node_or_null("Control/DotaConsole/Margin/VBox/TopHP/PlayerHPContainer")
	if not is_instance_valid(container):
		return

	# Create an HBox to hold segments
	var existing_hbox = container.get_node_or_null("SegmentedHP")
	if is_instance_valid(existing_hbox):
		existing_hbox.queue_free()

	var hbox = HBoxContainer.new()
	hbox.name = "SegmentedHP"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 1)
	container.add_child(hbox)

	for i in range(max_val):
		var seg = ColorRect.new()
		seg.name = "Seg%d" % i
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.custom_minimum_size = Vector2(0, 18)
		seg.color = Color(0.0, 0.9, 0.72, 0.95)  # Neon cyan
		hbox.add_child(seg)
		_hp_segments.append(seg)

	_max_hp = max_val


func _update_hp_segments(current: int, old_val: int) -> void:
	for i in range(_hp_segments.size()):
		var seg = _hp_segments[i]
		if not is_instance_valid(seg):
			continue

		if i < current:
			# Active segment
			seg.color = Color(0.0, 0.9, 0.72, 0.95)
			seg.visible = true
		elif i < old_val and i >= current:
			# Damage trail segment - fade from red to transparent
			seg.color = Color(0.95, 0.2, 0.25, 0.95)
			seg.visible = true
			var tw = create_tween()
			tw.tween_property(seg, "color", Color(0.95, 0.2, 0.25, 0.0), 0.4).set_delay(0.2).set_trans(Tween.TRANS_CUBIC)
			tw.tween_callback(func(): if is_instance_valid(seg): seg.visible = false)
		elif i >= current:
			# Empty segment
			seg.color = Color(0.08, 0.08, 0.12, 0.5)
			seg.visible = true

	# Low HP warning pulse
	var hp_ratio = float(current) / float(_max_hp) if _max_hp > 0 else 1.0
	if hp_ratio <= 0.25 and current > 0:
		_start_low_hp_pulse()
	else:
		_stop_low_hp_pulse()


func _start_low_hp_pulse() -> void:
	if is_instance_valid(_low_hp_pulse_tween) and _low_hp_pulse_tween.is_running():
		return

	_low_hp_pulse_tween = create_tween().set_loops()
	for i in range(_hp_segments.size()):
		if i < _current_hp and is_instance_valid(_hp_segments[i]):
			_hp_segments[i].color = Color(1.0, 0.2, 0.2, 0.95)

	# Pulse the console border red
	if is_instance_valid(dota_console):
		var sb = dota_console.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			_low_hp_pulse_tween.tween_callback(func():
				var pulse_sb = sb.duplicate() as StyleBoxFlat
				pulse_sb.border_color = Color(1.0, 0.15, 0.1, 0.8)
				dota_console.add_theme_stylebox_override("panel", pulse_sb)
			)
			_low_hp_pulse_tween.tween_interval(0.3)
			_low_hp_pulse_tween.tween_callback(func():
				var normal_sb = sb.duplicate() as StyleBoxFlat
				normal_sb.border_color = Color(0.0, 0.8, 1.0, 0.4)
				dota_console.add_theme_stylebox_override("panel", normal_sb)
			)
			_low_hp_pulse_tween.tween_interval(0.3)


func _stop_low_hp_pulse() -> void:
	if is_instance_valid(_low_hp_pulse_tween) and _low_hp_pulse_tween.is_running():
		_low_hp_pulse_tween.kill()
		_low_hp_pulse_tween = null

	# Restore normal border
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


# ─── 2. KEYBIND LABELS & SKILL SLOT FEEDBACK ─────────────────────────────────

func _setup_keybind_labels() -> void:
	_add_keybind_label(slot_dash, "1")
	_add_keybind_label(slot_spin, "2")
	_add_keybind_label(slot_shuriken, "3")
	_add_keybind_label(slot_ult, "4")


func _add_keybind_label(slot: Control, key: String) -> void:
	if not is_instance_valid(slot): return
	var lbl = Label.new()
	lbl.name = "KeybindLabel"
	lbl.text = key
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.6))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl.position = Vector2(-14, 2)
	lbl.z_index = 10
	slot.add_child(lbl)


func _flash_skill_slot(slot: Control) -> void:
	if not is_instance_valid(slot): return

	# Flash white scale pop
	var tw = create_tween()
	slot.modulate = Color(2.5, 2.5, 2.5, 1.0)
	slot.pivot_offset = slot.size / 2.0
	slot.scale = Vector2(1.15, 1.15)
	tw.tween_property(slot, "modulate", Color.WHITE, 0.2)
	tw.parallel().tween_property(slot, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)

	# Pulse border 3 times
	var border_color: Color = _skill_slot_borders.get(slot.name, Color.WHITE)
	var pulse_tw = create_tween().set_loops(3)
	pulse_tw.tween_callback(func():
		_style_skill_slot(slot, Color(border_color.r * 2.0, border_color.g * 2.0, border_color.b * 2.0, 1.0))
	)
	pulse_tw.tween_interval(0.08)
	pulse_tw.tween_callback(func():
		_style_skill_slot(slot, border_color)
	)
	pulse_tw.tween_interval(0.08)


func _flash_skill_use(slot: Control) -> void:
	if not is_instance_valid(slot): return
	slot.pivot_offset = slot.size / 2.0
	var tw = create_tween()
	slot.modulate = Color(3.0, 3.0, 3.0, 1.0)
	slot.scale = Vector2(1.15, 1.15)
	tw.tween_property(slot, "modulate", Color.WHITE, 0.15)
	tw.parallel().tween_property(slot, "scale", Vector2.ONE, 0.15).set_ease(Tween.EASE_OUT)


# ─── 3. COMBO COUNTER ────────────────────────────────────────────────────────

func update_combo(count: int, tier: int) -> void:
	if not combo_badge:
		return

	if count > 0:
		var tier_names = ["", "REDLINE", "FRENZY", "BLOODLUST", "OVERDRIVE", "UNTOUCHABLE"]
		var safe_tier = clampi(tier, 0, 5)
		var tier_str = " %s" % tier_names[safe_tier] if safe_tier > 0 else ""
		combo_badge.text = "COMBO x%d%s" % [count, tier_str]
		combo_badge.visible = true

		# Tier color & font size
		combo_badge.add_theme_color_override("font_color", TIER_COLORS[safe_tier])
		combo_badge.add_theme_font_size_override("font_size", TIER_FONT_SIZES[safe_tier])

		# Count increment pop
		combo_badge.pivot_offset = combo_badge.size / 2.0
		var pop_tw = create_tween()
		combo_badge.scale = Vector2(1.15, 1.15)
		pop_tw.tween_property(combo_badge, "scale", Vector2.ONE, 0.1).set_ease(Tween.EASE_OUT)

		# Tier-up bounce
		if safe_tier > _previous_combo_tier and _previous_combo_tier >= 0:
			var bounce_tw = create_tween()
			combo_badge.scale = Vector2(1.5, 1.5)
			bounce_tw.tween_property(combo_badge, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
			if safe_tier >= 3:
				shake_hud()

		_previous_combo_tier = safe_tier
	else:
		combo_badge.visible = false
		_previous_combo_tier = 0


# ─── 4. SOUL ORBS (DAGGER MARKS) ─────────────────────────────────────────────

func _style_soul_orbs() -> void:
	if not is_instance_valid(soul_orbs_container):
		return

	for i in range(soul_orbs_container.get_child_count()):
		var orb = soul_orbs_container.get_child(i)
		if orb is ColorRect:
			# Make circular with rounded stylebox
			var panel = PanelContainer.new()
			panel.name = "Orb%d" % i
			panel.custom_minimum_size = Vector2(18, 18)
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.15, 0.15, 0.2, 0.3)
			sb.corner_radius_top_left = 9
			sb.corner_radius_top_right = 9
			sb.corner_radius_bottom_left = 9
			sb.corner_radius_bottom_right = 9
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(0.0, 0.8, 1.0, 0.3)
			panel.add_theme_stylebox_override("panel", sb)
			orb.replace_by(panel)
			orb.queue_free()


func update_dagger_marks(current: int, _max_val: int) -> void:
	if not soul_orbs_container:
		return

	for i in range(soul_orbs_container.get_child_count()):
		var orb = soul_orbs_container.get_child(i)
		if not is_instance_valid(orb):
			continue

		if i < current:
			# Active - glowing cyan
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.0, 0.94, 1.0, 0.9)
			sb.corner_radius_top_left = 9
			sb.corner_radius_top_right = 9
			sb.corner_radius_bottom_left = 9
			sb.corner_radius_bottom_right = 9
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(0.5, 1.0, 1.0, 0.8)
			if orb is PanelContainer:
				orb.add_theme_stylebox_override("panel", sb)
			orb.modulate = Color(1.0, 1.0, 1.0, 1.0)

			# Mark gained animation
			if i >= _previous_dagger_marks:
				orb.scale = Vector2.ZERO
				orb.pivot_offset = orb.size / 2.0 if orb.size.length() > 0 else Vector2(9, 9)
				var tw = create_tween()
				tw.tween_property(orb, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
				orb.modulate = Color(2.0, 2.0, 2.0, 1.0)
				tw.parallel().tween_property(orb, "modulate", Color.WHITE, 0.2)
		else:
			# Inactive - dark
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.15, 0.15, 0.2, 0.3)
			sb.corner_radius_top_left = 9
			sb.corner_radius_top_right = 9
			sb.corner_radius_bottom_left = 9
			sb.corner_radius_bottom_right = 9
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(0.0, 0.8, 1.0, 0.15)
			if orb is PanelContainer:
				orb.add_theme_stylebox_override("panel", sb)
			orb.modulate = Color(1.0, 1.0, 1.0, 0.3)

			# Mark consumed burst animation
			if i < _previous_dagger_marks and i >= current:
				orb.pivot_offset = orb.size / 2.0 if orb.size.length() > 0 else Vector2(9, 9)
				var tw = create_tween()
				orb.modulate = Color(3.0, 3.0, 3.0, 1.0)
				orb.scale = Vector2(1.5, 1.5)
				tw.tween_property(orb, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(orb, "modulate", Color(1.0, 1.0, 1.0, 0.3), 0.2)

	_previous_dagger_marks = current


# ─── 5. OVERCLOCK GAUGE BAR ──────────────────────────────────────────────────

func _setup_overclock_gauge() -> void:
	if not is_instance_valid(slot_ult):
		return

	# Background bar
	_overclock_gauge_bg = ColorRect.new()
	_overclock_gauge_bg.name = "OverclockGaugeBG"
	_overclock_gauge_bg.custom_minimum_size = Vector2(5, 52)
	_overclock_gauge_bg.color = Color(0.08, 0.08, 0.12, 0.7)
	_overclock_gauge_bg.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_overclock_gauge_bg.position = Vector2(62, 0)
	slot_ult.add_child(_overclock_gauge_bg)

	# Fill bar
	_overclock_gauge_bar = ColorRect.new()
	_overclock_gauge_bar.name = "OverclockGaugeFill"
	_overclock_gauge_bar.custom_minimum_size = Vector2(5, 0)
	_overclock_gauge_bar.color = Color(0.2, 0.3, 0.8, 0.9)
	_overclock_gauge_bar.anchor_top = 1.0
	_overclock_gauge_bar.anchor_bottom = 1.0
	_overclock_gauge_bar.anchor_left = 0.0
	_overclock_gauge_bar.anchor_right = 1.0
	_overclock_gauge_bar.offset_top = 0
	_overclock_gauge_bg.add_child(_overclock_gauge_bar)


func update_overclock_gauge(gauge: float) -> void:
	if ult_cd_label:
		if gauge >= 1.0:
			ult_cd_label.text = ""
		else:
			var pct = int(ceil(gauge * 100))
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

	# Update vertical gauge bar
	if is_instance_valid(_overclock_gauge_bar) and is_instance_valid(_overclock_gauge_bg):
		var bar_height = _overclock_gauge_bg.size.y * gauge
		var tw = create_tween()
		tw.tween_property(_overclock_gauge_bar, "custom_minimum_size:y", bar_height, 0.15)

		# Color gradient: dark blue → gold
		var fill_color = Color(0.2, 0.3, 0.8, 0.9).lerp(Color(1.0, 0.85, 0.0, 1.0), gauge)
		_overclock_gauge_bar.color = fill_color

		# Full gauge glow
		if gauge >= 1.0:
			_start_overclock_ready_pulse()
		else:
			_stop_overclock_ready_pulse()


func _start_overclock_ready_pulse() -> void:
	if is_instance_valid(_overclock_pulse_tween) and _overclock_pulse_tween.is_running():
		return
	_overclock_pulse_tween = create_tween().set_loops()
	_overclock_pulse_tween.tween_property(_overclock_gauge_bar, "modulate", Color(2.0, 2.0, 1.5, 1.0), 0.4)
	_overclock_pulse_tween.tween_property(_overclock_gauge_bar, "modulate", Color.WHITE, 0.4)


func _stop_overclock_ready_pulse() -> void:
	if is_instance_valid(_overclock_pulse_tween) and _overclock_pulse_tween.is_running():
		_overclock_pulse_tween.kill()
		_overclock_pulse_tween = null
	if is_instance_valid(_overclock_gauge_bar):
		_overclock_gauge_bar.modulate = Color.WHITE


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

	# Active state - gauge bar golden-white rapid pulse
	if is_instance_valid(_overclock_gauge_bar):
		if time_left > 0.0:
			_overclock_gauge_bar.color = Color(1.0, 0.92, 0.4, 1.0)
			if not (is_instance_valid(_overclock_pulse_tween) and _overclock_pulse_tween.is_running()):
				_overclock_pulse_tween = create_tween().set_loops()
				_overclock_pulse_tween.tween_property(_overclock_gauge_bar, "modulate", Color(3.0, 2.5, 1.0, 1.0), 0.15)
				_overclock_pulse_tween.tween_property(_overclock_gauge_bar, "modulate", Color.WHITE, 0.15)
		else:
			_stop_overclock_ready_pulse()


# ─── 6. WAVE / FLOOR BANNER ──────────────────────────────────────────────────

func _setup_wave_banner() -> void:
	var control = get_node_or_null("Control")
	if not is_instance_valid(control):
		return

	_wave_banner = Label.new()
	_wave_banner.name = "WaveBanner"
	_wave_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_banner.position = Vector2(-200, 50)
	_wave_banner.custom_minimum_size = Vector2(400, 40)
	_wave_banner.add_theme_font_size_override("font_size", 22)
	_wave_banner.add_theme_color_override("font_color", Color(0.0, 0.9, 1.0, 1.0))
	_wave_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_wave_banner.add_theme_constant_override("shadow_offset_x", 2)
	_wave_banner.add_theme_constant_override("shadow_offset_y", 2)
	_wave_banner.modulate.a = 0.0
	_wave_banner.visible = false
	control.add_child(_wave_banner)


func show_wave_banner(wave: int, floor_num: int, theme_name: String = "") -> void:
	if not is_instance_valid(_wave_banner):
		return

	var text = "WAVE %d / FLOOR %d" % [wave, floor_num]
	if theme_name != "":
		text += " — %s" % theme_name.to_upper()

	_wave_banner.text = text
	_wave_banner.visible = true

	var tw = create_tween()
	tw.tween_property(_wave_banner, "modulate:a", 1.0, 0.3)
	tw.tween_interval(3.0)
	tw.tween_property(_wave_banner, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): _wave_banner.visible = false)


# ─── 7. BOSS HEALTH BAR PREMIUM ──────────────────────────────────────────────

func _setup_boss_bar_premium() -> void:
	if not is_instance_valid(boss_health_bar):
		return

	# Widen boss bar
	boss_health_bar.offset_left = -250
	boss_health_bar.offset_right = 250

	# Style boss name
	if is_instance_valid(boss_name_label):
		boss_name_label.add_theme_font_size_override("font_size", 16)
		boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.15, 0.25, 1.0))

	# Style boss HP bar
	if is_instance_valid(boss_hp_bar):
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color(0.95, 0.1, 0.15, 0.95)
		fill.corner_radius_top_left = 3
		fill.corner_radius_top_right = 3
		fill.corner_radius_bottom_left = 3
		fill.corner_radius_bottom_right = 3
		boss_hp_bar.add_theme_stylebox_override("fill", fill)

		var bg = StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.06, 0.06, 0.8)
		bg.border_width_left = 2
		bg.border_width_top = 2
		bg.border_width_right = 2
		bg.border_width_bottom = 2
		bg.border_color = Color(1.0, 0.15, 0.2, 0.5)
		bg.corner_radius_top_left = 4
		bg.corner_radius_top_right = 4
		bg.corner_radius_bottom_left = 4
		bg.corner_radius_bottom_right = 4
		boss_hp_bar.add_theme_stylebox_override("background", bg)

		# Create trail bar behind boss HP
		var vbox = boss_hp_bar.get_parent()
		if is_instance_valid(vbox):
			boss_hp_trail = ProgressBar.new()
			boss_hp_trail.name = "BossHPTrail"
			boss_hp_trail.show_percentage = false
			boss_hp_trail.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var trail_fill = StyleBoxFlat.new()
			trail_fill.bg_color = Color(1.0, 0.5, 0.1, 0.8)
			trail_fill.corner_radius_top_left = 3
			trail_fill.corner_radius_top_right = 3
			trail_fill.corner_radius_bottom_left = 3
			trail_fill.corner_radius_bottom_right = 3
			boss_hp_trail.add_theme_stylebox_override("fill", trail_fill)
			boss_hp_trail.add_theme_stylebox_override("background", StyleBoxEmpty.new())
			# Insert before the actual HP bar
			var hp_idx = boss_hp_bar.get_index()
			vbox.add_child(boss_hp_trail)
			vbox.move_child(boss_hp_trail, hp_idx)


var _boss_last_hp: int = -1

func update_boss_hp(current: int, max_val: int, visible_state: bool = true) -> void:
	if is_instance_valid(boss_health_bar):
		boss_health_bar.visible = visible_state

	if is_instance_valid(boss_hp_bar):
		boss_hp_bar.max_value = max_val
		boss_hp_bar.value = current

	if is_instance_valid(boss_hp_trail):
		boss_hp_trail.max_value = max_val
		if _boss_last_hp >= 0 and current < _boss_last_hp:
			# Trail lags behind
			var tw = create_tween()
			tw.tween_property(boss_hp_trail, "value", float(current), 0.4).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

			# Big hit shake (>10% max HP)
			var damage = _boss_last_hp - current
			if float(damage) / float(max_val) > 0.10:
				_shake_boss_bar()
		else:
			boss_hp_trail.value = current

	if is_instance_valid(boss_hp_label):
		boss_hp_label.text = "HP: %d / %d" % [current, max_val]

	_boss_last_hp = current


func _shake_boss_bar() -> void:
	if not is_instance_valid(boss_health_bar): return
	var tw = create_tween()
	var orig = boss_health_bar.position
	for i in range(5):
		var shake_off = Vector2(randf_range(-6, 6), randf_range(-3, 3))
		tw.tween_property(boss_health_bar, "position", orig + shake_off, 0.03)
	tw.tween_property(boss_health_bar, "position", orig, 0.03)


# ─── PLAYER BINDING ──────────────────────────────────────────────────────────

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
		player.skills.shuriken_cooldown_updated.connect(update_shuriken)
		player.skills.overclock_gauge_changed.connect(update_overclock_gauge)
		player.skills.overclock_active_updated.connect(update_overclock_active)
		update_dagger_marks(player.skills.dagger_marks, player.skills.max_dagger_marks)
		update_dash(player.skills.current_dash_charges, player.skills.max_dash_charges, 1.0)
		update_overclock_gauge(player.skills.overclock_gauge)

	if is_instance_valid(player.combat):
		if player.combat.has_signal("combo_updated"):
			player.combat.combo_updated.connect(update_combo)

	update_health(player.current_health, player.max_health)


# ─── HEALTH UPDATE ────────────────────────────────────────────────────────────

func update_health(current: int, max_val: int) -> void:
	# Build segments if needed
	if max_val != _max_hp or _hp_segments.size() == 0:
		_build_hp_segments(max_val)

	var old_hp = _current_hp
	_current_hp = current
	_update_hp_segments(current, old_hp)

	if current < old_hp:
		shake_hud()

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


# ─── SKILL COOLDOWN UPDATES ──────────────────────────────────────────────────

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


func update_shuriken(current: float, max_val: float) -> void:
	if shuriken_cd_label:
		if current > 0.0:
			shuriken_cd_label.text = "%.1fs" % current
		else:
			shuriken_cd_label.text = ""
	if is_instance_valid(shuriken_cd_overlay):
		var was_visible = shuriken_cd_overlay.visible
		shuriken_cd_overlay.visible = (current > 0.0)
		shuriken_cd_overlay.anchor_top = (current / max_val) if max_val > 0.0 else 0.0
		if was_visible and not shuriken_cd_overlay.visible:
			_flash_skill_slot(slot_shuriken)


func update_score(score: int) -> void:
	if score_label:
		score_label.text = "THREATS: %d" % score
