class_name BotAnalyticsOverlay
extends Control

var stats_panel: PanelContainer = null
var title_label: Label = null
var metrics_label: Label = null

func _ready() -> void:
	name = "BotAnalyticsOverlay"
	anchors_preset = Control.PRESET_TOP_RIGHT
	anchor_left = 1.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 0.0
	offset_left = -260.0
	offset_top = 20.0
	offset_right = -20.0
	offset_bottom = 180.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	# Create PanelContainer dynamically
	stats_panel = PanelContainer.new()
	stats_panel.anchors_preset = Control.PRESET_FULL_RECT
	stats_panel.anchor_right = 1.0
	stats_panel.anchor_bottom = 1.0

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.10, 0.85)
	style.border_color = Color(0.0, 0.95, 1.0, 0.9)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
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
	vbox.add_theme_constant_override("separation", 6)
	stats_panel.add_child(vbox)

	title_label = Label.new()
	title_label.text = "⚡ BOT AUTOPLAY ACTIVE"
	title_label.add_theme_font_size_override("font_size", 14)
	title_label.modulate = Color(0.0, 0.95, 1.0, 1.0)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title_label)

	var hs = HSeparator.new()
	vbox.add_child(hs)

	metrics_label = Label.new()
	metrics_label.text = "DPS: 0.0\nKills: 0\nDamage: 0\nSurvived: 0s\nParries: 0"
	metrics_label.add_theme_font_size_override("font_size", 12)
	metrics_label.modulate = Color(0.9, 0.95, 1.0, 0.9)
	vbox.add_child(metrics_label)

func update_analytics(stats: Dictionary) -> void:
	visible = stats.get("active", false)
	if not visible:
		return

	var dps: float = stats.get("dps", 0.0)
	var dmg: float = stats.get("damage_dealt", 0.0)
	var kills: int = stats.get("kills", 0)
	var time_sec: float = stats.get("survival_time", 0.0)
	var parries: int = stats.get("parry_successes", 0)

	metrics_label.text = "DPS: %.1f\nKills: %d\nTotal Damage: %d\nSurvival Time: %.1fs\nParries: %d" % [
		dps, kills, int(dmg), time_sec, parries
	]
