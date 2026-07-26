class_name PauseMenu
extends ColorRect

signal pause_state_changed(is_paused: bool)

@onready var background: ColorRect = $Background
@onready var center_container: CenterContainer = $CenterContainer
@onready var main_panel: VBoxContainer = $CenterContainer/MainPanel
@onready var settings_menu: Control = $SettingsMenu

@onready var resume_button: Button = $CenterContainer/MainPanel/ResumeButton
@onready var settings_button: Button = $CenterContainer/MainPanel/SettingsButton
@onready var restart_button: Button = $CenterContainer/MainPanel/RestartButton
@onready var main_menu_button: Button = get_node_or_null("CenterContainer/MainPanel/MainMenuButton") as Button
@onready var quit_button: Button = $CenterContainer/MainPanel/QuitButton

@onready var title_label: Label = $CenterContainer/MainPanel/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/MainPanel/SubtitleLabel

func _ready() -> void:
	visible = false
	process_mode = PROCESS_MODE_ALWAYS
	_setup_shaders()
	_setup_button_styles()
	_connect_buttons()

func _setup_shaders() -> void:
	if not is_instance_valid(background):
		return
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/menu_terminal_bg.gdshader")
	background.material = mat

func _setup_button_styles() -> void:
	for btn in [resume_button, settings_button, restart_button, main_menu_button, quit_button]:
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

func _connect_buttons() -> void:
	if resume_button:
		resume_button.pressed.connect(resume_game)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)

	if is_instance_valid(settings_menu):
		settings_menu.closed.connect(_on_settings_closed)

func toggle_pause() -> void:
	if get_tree().paused:
		resume_game()
	else:
		pause_game()

func pause_game() -> void:
	get_tree().paused = true
	visible = true
	modulate.a = 0.0
	main_panel.visible = true
	if is_instance_valid(settings_menu):
		settings_menu.close()

	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "modulate:a", 1.0, 0.15)

	pause_state_changed.emit(true)
	if resume_button:
		resume_button.grab_focus()

func resume_game() -> void:
	if is_instance_valid(settings_menu):
		settings_menu.close()
	get_tree().paused = false
	visible = false
	pause_state_changed.emit(false)

func _on_settings_pressed() -> void:
	main_panel.visible = false
	if is_instance_valid(settings_menu):
		settings_menu.open()

func _on_settings_closed(_applied: bool) -> void:
	main_panel.visible = true
	if settings_button:
		settings_button.grab_focus()

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
