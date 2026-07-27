class_name BotAnalyticsOverlay
extends Control

var stats_panel: PanelContainer = null
var title_label: Label = null
var metrics_label: Label = null
var skills_label: Label = null

func _ready() -> void:
	name = "BotAnalyticsOverlay"
	anchors_preset = Control.PRESET_TOP_RIGHT
	anchor_left = 1.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 0.0
	offset_left = -280.0
	offset_top = 20.0
	offset_right = -20.0
	offset_bottom = 260.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	stats_panel = PanelContainer.new()
	stats_panel.anchors_preset = Control.PRESET_FULL_RECT
	stats_panel.anchor_right = 1.0
	stats_panel.anchor_bottom = 1.0

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.06, 0.85)
	style.border_color = Color(0.5, 0.5, 0.55, 0.6)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 12
	style.content_margin_top = 10
	style.content_margin_right = 12
	style.content_margin_bottom = 10
	stats_panel.add_theme_stylebox_override("panel", style)
	add_child(stats_panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	stats_panel.add_child(vbox)

	title_label = Label.new()
	title_label.text = "BOT AUTOPLAY [F4]"
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.modulate = Color(0.9, 0.9, 0.95, 1.0)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title_label)

	var hs = HSeparator.new()
	vbox.add_child(hs)

	metrics_label = Label.new()
	metrics_label.text = "DPS: 0.0\nKills: 0  |  Dmg: 0  |  Taken: 0\nSurvived: 0.0s  |  Max Combo: 0\nParries: 0"
	metrics_label.add_theme_font_size_override("font_size", 11)
	metrics_label.modulate = Color(0.9, 0.95, 1.0, 0.9)
	vbox.add_child(metrics_label)

	skills_label = Label.new()
	skills_label.text = ""
	skills_label.add_theme_font_size_override("font_size", 11)
	skills_label.modulate = Color(0.7, 0.85, 1.0, 0.85)
	vbox.add_child(skills_label)

func update_analytics(stats: Dictionary) -> void:
	visible = stats.get("active", false)
	if not visible:
		return

	var dps: float = stats.get("dps", 0.0)
	var dmg: float = stats.get("damage_dealt", 0.0)
	var taken: float = stats.get("damage_taken", 0.0)
	var kills: int = stats.get("kills", 0)
	var time_sec: float = stats.get("survival_time", 0.0)
	var parries: int = stats.get("parry_successes", 0)
	var execs: int = stats.get("executions", 0)
	var max_combo_val: int = stats.get("max_combo", 0)

	metrics_label.text = "DPS: %.1f\nKills: %d  |  Dmg: %d  |  Taken: %d\nSurvived: %.1fs  |  Max Cmb: %d\nParries: %d  |  Exec: %d" % [
		dps, kills, int(dmg), int(taken), time_sec, max_combo_val, parries, execs
	]

	var breach: int = stats.get("breach_uses", 0)
	var blade: int = stats.get("blade_spin_uses", 0)
	var shuri: int = stats.get("shuriken_uses", 0)
	var over: int = stats.get("overclock_uses", 0)
	var dash: int = stats.get("dash_uses", 0)
	var msl: int = stats.get("momentum_slash_uses", 0)

	var parts: Array[String] = []
	if breach > 0: parts.append("Breach:%d" % breach)
	if blade > 0: parts.append("Spin:%d" % blade)
	if shuri > 0: parts.append("Shuri:%d" % shuri)
	if over > 0: parts.append("OC:%d" % over)
	if dash > 0: parts.append("Dash:%d" % dash)
	if msl > 0: parts.append("Moment:%d" % msl)

	skills_label.text = "Skills:  " + "  ".join(parts) if not parts.is_empty() else ""
