class_name SettingsMenu
extends Control

signal closed(applied: bool)

@onready var container: PanelContainer = $CenterContainer/SettingsContainer
@onready var settings_panel: VBoxContainer = $CenterContainer/SettingsContainer/SettingsPanel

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

var active_rebind_action: String = ""
var temp_keybindings: Dictionary = {}

func _ready() -> void:
	visible = false
	_setup_container_style()
	_setup_settings_style()
	_connect_buttons()

func _setup_container_style() -> void:
	if not is_instance_valid(container):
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
	container.add_theme_stylebox_override("panel", bg)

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
	if not visible:
		return
	if active_rebind_action != "" and event is InputEventKey and event.pressed and not event.echo:
		var keycode = event.keycode
		temp_keybindings[active_rebind_action] = keycode
		
		var button_to_update = spin_key_button if active_rebind_action == "skill_blade_spin" else dash_key_button
		if button_to_update:
			button_to_update.text = "[ %s ]" % OS.get_keycode_string(keycode)
			
		active_rebind_action = ""
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if active_rebind_action != "":
			active_rebind_action = ""
			populate_ui()
			get_viewport().set_input_as_handled()
		else:
			_on_cancel_pressed()
			get_viewport().set_input_as_handled()

func _start_rebind(action: String, btn: Button) -> void:
	active_rebind_action = action
	btn.text = "[ PRESS KEY... ]"

func open() -> void:
	active_rebind_action = ""
	visible = true
	populate_ui()
	if apply_button:
		apply_button.grab_focus()

func close() -> void:
	active_rebind_action = ""
	visible = false

func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")

func populate_ui() -> void:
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

	close()
	closed.emit(true)

func _on_cancel_pressed() -> void:
	close()
	closed.emit(false)

func _on_reset_pressed() -> void:
	var sm = _get_settings_manager()
	if sm:
		sm.reset_to_defaults()
		populate_ui()
