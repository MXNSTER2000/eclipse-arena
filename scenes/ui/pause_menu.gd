class_name PauseMenu
extends ColorRect

signal pause_state_changed(is_paused: bool)

@onready var background: ColorRect = $Background
@onready var center_container: CenterContainer = $CenterContainer
@onready var main_panel: VBoxContainer = $CenterContainer/MainPanel
@onready var settings_container: PanelContainer = $CenterContainer/SettingsContainer
@onready var settings_panel: VBoxContainer = $CenterContainer/SettingsContainer/SettingsPanel

@onready var resume_button: Button = $CenterContainer/MainPanel/ResumeButton
@onready var settings_button: Button = $CenterContainer/MainPanel/SettingsButton
@onready var restart_button: Button = $CenterContainer/MainPanel/RestartButton
@onready var main_menu_button: Button = get_node_or_null("CenterContainer/MainPanel/MainMenuButton") as Button
@onready var quit_button: Button = $CenterContainer/MainPanel/QuitButton

@onready var master_slider: HSlider = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/MasterSlider
@onready var master_val_label: Label = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/MasterValLabel
@onready var sfx_slider: HSlider = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/SFXSlider
@onready var sfx_val_label: Label = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/SFXValLabel
@onready var bgm_slider: HSlider = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/BGMSlider
@onready var bgm_val_label: Label = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/BGMValLabel
@onready var fullscreen_check: CheckBox = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/FullscreenCheck
@onready var shake_slider: HSlider = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/ShakeSlider
@onready var shake_val_label: Label = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/ShakeValLabel
@onready var mobile_check: CheckBox = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/MobileCheck
@onready var basic_auto_lock_check: CheckBox = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/BasicAutoLockCheck
@onready var spin_key_button: Button = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/SpinKeyButton
@onready var dash_key_button: Button = $CenterContainer/SettingsContainer/SettingsPanel/GridContainer/DashKeyButton
@onready var apply_button: Button = $CenterContainer/SettingsContainer/SettingsPanel/ActionButtons/ApplyButton
@onready var cancel_button: Button = $CenterContainer/SettingsContainer/SettingsPanel/ActionButtons/CancelButton
@onready var reset_button: Button = $CenterContainer/SettingsContainer/SettingsPanel/ActionButtons/ResetButton

@onready var title_label: Label = $CenterContainer/MainPanel/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/MainPanel/SubtitleLabel

var active_rebind_action: String = ""
var temp_keybindings: Dictionary = {}

func _ready() -> void:
	visible = false
	process_mode = PROCESS_MODE_ALWAYS
	_setup_shaders()
	_setup_button_styles()
	_setup_settings_style()
	_setup_settings_container_style()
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

func _setup_settings_container_style() -> void:
	if not is_instance_valid(settings_container):
		return
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.95)
	bg.border_color = Color(0.5, 0.5, 0.55, 0.3)
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.content_margin_left = 24
	bg.content_margin_top = 16
	bg.content_margin_right = 24
	bg.content_margin_bottom = 16
	settings_container.add_theme_stylebox_override("panel", bg)

func _setup_settings_style() -> void:
	for label in [master_val_label, sfx_val_label, bgm_val_label, shake_val_label]:
		if is_instance_valid(label):
			label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75, 0.9))

	var grid_container = settings_panel.get_node_or_null("GridContainer") as GridContainer
	if is_instance_valid(grid_container):
		for child in grid_container.get_children():
			if child is Label:
				child.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 1.0))
			elif child is CheckBox:
				child.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 1.0))

	for btn in [spin_key_button, dash_key_button, apply_button, cancel_button, reset_button]:
		if not is_instance_valid(btn):
			continue
		var normal = StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0)
		normal.content_margin_left = 12
		normal.border_width_left = 2
		normal.border_color = Color(0.5, 0.5, 0.55, 0.4)

		var hover = StyleBoxFlat.new()
		hover.bg_color = Color(0.12, 0.12, 0.16, 0.6)
		hover.content_margin_left = 14
		hover.border_width_left = 3
		hover.border_color = Color(0.85, 0.85, 0.9, 0.8)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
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

	if master_slider:
		master_slider.value_changed.connect(func(val): if master_val_label: master_val_label.text = "%d%%" % int(val * 100))
	if sfx_slider:
		sfx_slider.value_changed.connect(func(val): if sfx_val_label: sfx_val_label.text = "%d%%" % int(val * 100))
	if bgm_slider:
		bgm_slider.value_changed.connect(func(val): if bgm_val_label: bgm_val_label.text = "%d%%" % int(val * 100))
	if shake_slider:
		shake_slider.value_changed.connect(func(val): if shake_val_label: shake_val_label.text = "%d%%" % int(val * 100))

	if spin_key_button:
		spin_key_button.pressed.connect(func(): _start_rebind("skill_blade_spin", spin_key_button))
	if dash_key_button:
		dash_key_button.pressed.connect(func(): _start_rebind("dash", dash_key_button))

	if apply_button:
		apply_button.pressed.connect(_on_apply_pressed)
	if cancel_button:
		cancel_button.pressed.connect(_on_cancel_pressed)
	if reset_button:
		reset_button.pressed.connect(_on_reset_pressed)

	for btn in [apply_button, cancel_button, reset_button]:
		if is_instance_valid(btn):
			btn.mouse_entered.connect(_on_settings_btn_hover.bind(btn))
			btn.mouse_exited.connect(_on_settings_btn_unhover.bind(btn))

func _on_settings_btn_hover(btn: Button) -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "theme_override_colors/font_color", Color(0.95, 0.95, 1.0, 1.0), 0.12)

func _on_settings_btn_unhover(btn: Button) -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "theme_override_colors/font_color", Color(0.85, 0.85, 0.9, 1.0), 0.12)

func _input(event: InputEvent) -> void:
	if active_rebind_action != "" and event is InputEventKey and event.pressed and not event.echo:
		var keycode = event.keycode
		temp_keybindings[active_rebind_action] = keycode
		
		var button_to_update = spin_key_button if active_rebind_action == "skill_blade_spin" else dash_key_button
		if button_to_update:
			button_to_update.text = "[ %s ]" % OS.get_keycode_string(keycode)
			
		active_rebind_action = ""
		get_viewport().set_input_as_handled()

func _start_rebind(action: String, btn: Button) -> void:
	active_rebind_action = action
	btn.text = "[ PRESS KEY... ]"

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
	settings_container.visible = false
	active_rebind_action = ""
	
	# Cyberpunk Smooth Fade/Scale Transition
	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "modulate:a", 1.0, 0.15)
	
	pause_state_changed.emit(true)

func resume_game() -> void:
	active_rebind_action = ""
	get_tree().paused = false
	visible = false
	pause_state_changed.emit(false)

func _on_settings_pressed() -> void:
	main_panel.visible = false
	settings_container.visible = true
	_populate_settings_ui()

func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")

func _populate_settings_ui() -> void:
	var sm = _get_settings_manager()
	if not sm:
		return

	temp_keybindings = sm.custom_keybindings.duplicate()
	
	if master_slider:
		master_slider.value = sm.master_volume
		if master_val_label: master_val_label.text = "%d%%" % int(sm.master_volume * 100)
	if sfx_slider:
		sfx_slider.value = sm.sfx_volume
		if sfx_val_label: sfx_val_label.text = "%d%%" % int(sm.sfx_volume * 100)
	if bgm_slider:
		bgm_slider.value = sm.bgm_volume
		if bgm_val_label: bgm_val_label.text = "%d%%" % int(sm.bgm_volume * 100)
		
	if fullscreen_check:
		fullscreen_check.button_pressed = sm.fullscreen
	if shake_slider:
		shake_slider.value = sm.screen_shake_scale
		if shake_val_label: shake_val_label.text = "%d%%" % int(sm.screen_shake_scale * 100)
	if mobile_check:
		mobile_check.button_pressed = sm.show_mobile_controls
	if basic_auto_lock_check:
		basic_auto_lock_check.button_pressed = sm.basic_attack_auto_lock

	if spin_key_button:
		var code = temp_keybindings.get("skill_blade_spin", KEY_2)
		spin_key_button.text = "[ %s ]" % OS.get_keycode_string(code)
	if dash_key_button:
		var code = temp_keybindings.get("dash", KEY_Q)
		dash_key_button.text = "[ %s ]" % OS.get_keycode_string(code)

func _on_apply_pressed() -> void:
	var sm = _get_settings_manager()
	if sm:
		if master_slider: sm.master_volume = master_slider.value
		if sfx_slider: sm.sfx_volume = sfx_slider.value
		if bgm_slider: sm.bgm_volume = bgm_slider.value
		if fullscreen_check: sm.fullscreen = fullscreen_check.button_pressed
		if shake_slider: sm.screen_shake_scale = shake_slider.value
		if mobile_check: sm.show_mobile_controls = mobile_check.button_pressed
		if basic_auto_lock_check: sm.basic_attack_auto_lock = basic_auto_lock_check.button_pressed
		sm.custom_keybindings = temp_keybindings.duplicate()
		sm.save_settings()

	settings_container.visible = false
	main_panel.visible = true

func _on_cancel_pressed() -> void:
	active_rebind_action = ""
	settings_container.visible = false
	main_panel.visible = true

func _on_reset_pressed() -> void:
	var sm = _get_settings_manager()
	if sm:
		sm.reset_to_defaults()
		_populate_settings_ui()

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
