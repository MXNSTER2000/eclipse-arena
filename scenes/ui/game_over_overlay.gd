class_name GameOverOverlay
extends ColorRect

signal restart_requested
signal quit_requested

@onready var background: ColorRect = $Background
@onready var title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var stats_label: Label = $CenterContainer/VBoxContainer/StatsLabel
@onready var restart_button: Button = $CenterContainer/VBoxContainer/RestartButton
@onready var main_menu_button: Button = get_node_or_null("CenterContainer/VBoxContainer/MainMenuButton") as Button
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton

func _ready() -> void:
	visible = false
	process_mode = PROCESS_MODE_ALWAYS
	_setup_shaders()
	_setup_button_styles()
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)

func _setup_shaders() -> void:
	if not is_instance_valid(background):
		return
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/menu_terminal_bg.gdshader")
	background.material = mat

	var title_mat = ShaderMaterial.new()
	title_mat.shader = preload("res://shaders/menu_glitch.gdshader")
	title_label.material = title_mat

func _setup_button_styles() -> void:
	for btn in [restart_button, main_menu_button, quit_button]:
		if not is_instance_valid(btn):
			continue
		btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

		var normal = StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0)
		normal.content_margin_left = 16
		normal.border_width_left = 2
		normal.border_color = Color(0.5, 0.5, 0.55, 0.4)

		var hover = StyleBoxFlat.new()
		hover.bg_color = Color(0.12, 0.12, 0.16, 0.6)
		hover.content_margin_left = 20
		hover.border_width_left = 3
		hover.border_color = Color(0.85, 0.85, 0.9, 0.8)

		var pressed = StyleBoxFlat.new()
		pressed.bg_color = Color(0.15, 0.15, 0.2, 0.8)
		pressed.content_margin_left = 20
		pressed.border_width_left = 3
		pressed.border_color = Color(0.9, 0.9, 0.95, 1.0)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("focus", hover)

func show_game_over(enemies_defeated: int) -> void:
	stats_label.text = "THREATS ELIMINATED: %d" % enemies_defeated

	var cm = get_node_or_null("/root/CampaignManager")
	if cm and cm.is_campaign_mode:
		cm.delete_save()

	visible = true
	modulate.a = 0.5

	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.35)
	tween.parallel().tween_property(title_label, "theme_override_colors/font_color", Color(0.9, 0.9, 0.95, 1.0), 0.5)

	get_tree().paused = true

func _on_restart_pressed() -> void:
	restart_requested.emit()
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_quit_pressed() -> void:
	quit_requested.emit()
	get_tree().paused = false
	get_tree().quit()

