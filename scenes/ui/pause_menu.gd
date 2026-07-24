class_name PauseMenu
extends ColorRect

signal pause_state_changed(is_paused: bool)

@onready var main_panel: VBoxContainer = $CenterContainer/MainPanel
@onready var settings_panel: VBoxContainer = $CenterContainer/SettingsPanel

# Main Panel Controls
@onready var resume_button: Button = $CenterContainer/MainPanel/ResumeButton
@onready var settings_button: Button = $CenterContainer/MainPanel/SettingsButton
@onready var restart_button: Button = $CenterContainer/MainPanel/RestartButton
@onready var quit_button: Button = $CenterContainer/MainPanel/QuitButton

# Settings Panel Controls
@onready var master_slider: HSlider = $CenterContainer/SettingsPanel/GridContainer/MasterSlider
@onready var master_val_label: Label = $CenterContainer/SettingsPanel/GridContainer/MasterValLabel
@onready var sfx_slider: HSlider = $CenterContainer/SettingsPanel/GridContainer/SFXSlider
@onready var sfx_val_label: Label = $CenterContainer/SettingsPanel/GridContainer/SFXValLabel
@onready var bgm_slider: HSlider = $CenterContainer/SettingsPanel/GridContainer/BGMSlider
@onready var bgm_val_label: Label = $CenterContainer/SettingsPanel/GridContainer/BGMValLabel

@onready var fullscreen_check: CheckBox = $CenterContainer/SettingsPanel/GridContainer/FullscreenCheck
@onready var shake_slider: HSlider = $CenterContainer/SettingsPanel/GridContainer/ShakeSlider
@onready var shake_val_label: Label = $CenterContainer/SettingsPanel/GridContainer/ShakeValLabel
@onready var mobile_check: CheckBox = $CenterContainer/SettingsPanel/GridContainer/MobileCheck

@onready var apply_button: Button = $CenterContainer/SettingsPanel/ActionButtons/ApplyButton
@onready var cancel_button: Button = $CenterContainer/SettingsPanel/ActionButtons/CancelButton
@onready var reset_button: Button = $CenterContainer/SettingsPanel/ActionButtons/ResetButton

func _ready() -> void:
	visible = false
	process_mode = PROCESS_MODE_ALWAYS
	
	# Connect Main Panel Buttons
	if resume_button:
		resume_button.pressed.connect(resume_game)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
		
	# Connect Settings Panel Sliders & Buttons
	if master_slider:
		master_slider.value_changed.connect(func(val): if master_val_label: master_val_label.text = "%d%%" % int(val * 100))
	if sfx_slider:
		sfx_slider.value_changed.connect(func(val): if sfx_val_label: sfx_val_label.text = "%d%%" % int(val * 100))
	if bgm_slider:
		bgm_slider.value_changed.connect(func(val): if bgm_val_label: bgm_val_label.text = "%d%%" % int(val * 100))
	if shake_slider:
		shake_slider.value_changed.connect(func(val): if shake_val_label: shake_val_label.text = "%d%%" % int(val * 100))

	if apply_button:
		apply_button.pressed.connect(_on_apply_pressed)
	if cancel_button:
		cancel_button.pressed.connect(_on_cancel_pressed)
	if reset_button:
		reset_button.pressed.connect(_on_reset_pressed)

func toggle_pause() -> void:
	if get_tree().paused:
		resume_game()
	else:
		pause_game()

func pause_game() -> void:
	get_tree().paused = true
	visible = true
	main_panel.visible = true
	settings_panel.visible = false
	pause_state_changed.emit(true)

func resume_game() -> void:
	get_tree().paused = false
	visible = false
	pause_state_changed.emit(false)

func _on_settings_pressed() -> void:
	main_panel.visible = false
	settings_panel.visible = true
	_populate_settings_ui()

func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")

func _populate_settings_ui() -> void:
	var sm = _get_settings_manager()
	if not sm:
		return
	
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

func _on_apply_pressed() -> void:
	var sm = _get_settings_manager()
	if sm:
		if master_slider: sm.master_volume = master_slider.value
		if sfx_slider: sm.sfx_volume = sfx_slider.value
		if bgm_slider: sm.bgm_volume = bgm_slider.value
		if fullscreen_check: sm.fullscreen = fullscreen_check.button_pressed
		if shake_slider: sm.screen_shake_scale = shake_slider.value
		if mobile_check: sm.show_mobile_controls = mobile_check.button_pressed
		sm.save_settings()
		
	settings_panel.visible = false
	main_panel.visible = true

func _on_cancel_pressed() -> void:
	settings_panel.visible = false
	main_panel.visible = true

func _on_reset_pressed() -> void:
	var sm = _get_settings_manager()
	if sm:
		sm.reset_to_defaults()
		_populate_settings_ui()

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
