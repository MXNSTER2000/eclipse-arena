class_name MainMenu
extends Control

enum MenuState { MAIN, SUB_PLAY, SETTINGS }

var _state: MenuState = MenuState.MAIN
var _hovered_button: Button = null
var _button_tweens: Dictionary = {}
var _glitch_time: float = 0.0
var _next_glitch: float = 2.0
var _cinematic_done: bool = false

@onready var background: ColorRect = $Background
@onready var logo_label: Label = $Content/LogoLabel
@onready var tagline_label: Label = $Content/TaglineLabel
@onready var menu_items: VBoxContainer = $Content/MenuItems
@onready var play_sub_menu: VBoxContainer = $Content/PlaySubMenu
@onready var play_btn: Button = $Content/MenuItems/PlayButton
@onready var endless_btn: Button = $Content/MenuItems/EndlessButton
@onready var settings_btn: Button = $Content/MenuItems/SettingsButton
@onready var quit_btn: Button = $Content/MenuItems/QuitButton
@onready var campaign_btn: Button = $Content/PlaySubMenu/CampaignButton
@onready var training_btn: Button = $Content/PlaySubMenu/TrainingButton
@onready var back_btn: Button = $Content/PlaySubMenu/BackButton
@onready var continue_btn: Button = $Content/PlaySubMenu/ContinueButton
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var confirm_panel: ColorRect = $ConfirmPanel
@onready var confirm_btn: Button = $ConfirmPanel/ConfirmButton
@onready var cancel_btn: Button = $ConfirmPanel/CancelButton
@onready var all_buttons: Array[Button] = []

func _ready() -> void:
	_setup_shaders()
	_setup_button_styles()
	all_buttons = [play_btn, endless_btn, settings_btn, quit_btn, continue_btn, campaign_btn, training_btn, back_btn]
	_connect_buttons()
	_setup_focus()
	_check_continue_visibility()
	_play_cinematic_intro()

func _check_continue_visibility() -> void:
	if is_instance_valid(continue_btn):
		var cm = get_node_or_null("/root/CampaignManager")
		continue_btn.visible = cm and cm.has_save()

func _setup_shaders() -> void:
	if not is_instance_valid(background):
		return
	var bg_mat = ShaderMaterial.new()
	bg_mat.shader = preload("res://shaders/menu_terminal_bg.gdshader")
	background.material = bg_mat

	var logo_mat = ShaderMaterial.new()
	logo_mat.shader = preload("res://shaders/menu_glitch.gdshader")
	logo_label.material = logo_mat

func _setup_button_styles() -> void:
	for btn in [play_btn, endless_btn, settings_btn, quit_btn, continue_btn, campaign_btn, training_btn, back_btn, confirm_btn, cancel_btn]:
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
	play_btn.pressed.connect(_on_play_pressed)
	endless_btn.pressed.connect(_on_endless_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	campaign_btn.pressed.connect(_on_campaign_pressed)
	training_btn.pressed.connect(_on_training_pressed)
	back_btn.pressed.connect(_on_back_pressed)
	confirm_btn.pressed.connect(_on_confirm_new_campaign)
	cancel_btn.pressed.connect(_on_cancel_new_campaign)

	for btn in all_buttons:
		if not is_instance_valid(btn):
			continue
		btn.mouse_entered.connect(_on_button_hover.bind(btn))
		btn.focus_entered.connect(_on_button_hover.bind(btn))
		btn.mouse_exited.connect(_on_button_unhover.bind(btn))

func _setup_focus() -> void:
	play_btn.focus_neighbor_top = play_btn.get_path()
	play_btn.focus_neighbor_bottom = endless_btn.get_path()
	endless_btn.focus_neighbor_top = play_btn.get_path()
	endless_btn.focus_neighbor_bottom = settings_btn.get_path()
	settings_btn.focus_neighbor_top = endless_btn.get_path()
	settings_btn.focus_neighbor_bottom = quit_btn.get_path()
	quit_btn.focus_neighbor_top = settings_btn.get_path()
	quit_btn.focus_neighbor_bottom = quit_btn.get_path()

	continue_btn.focus_neighbor_top = continue_btn.get_path()
	continue_btn.focus_neighbor_bottom = campaign_btn.get_path()
	campaign_btn.focus_neighbor_top = continue_btn.get_path()
	campaign_btn.focus_neighbor_bottom = training_btn.get_path()
	training_btn.focus_neighbor_top = campaign_btn.get_path()
	training_btn.focus_neighbor_bottom = back_btn.get_path()
	back_btn.focus_neighbor_top = training_btn.get_path()
	back_btn.focus_neighbor_bottom = back_btn.get_path()

func _play_cinematic_intro() -> void:
	var nodes = [logo_label, tagline_label, menu_items]
	for n in nodes:
		if is_instance_valid(n):
			n.modulate = Color(1, 1, 1, 0)
			if n is Control:
				n.position = n.position + Vector2(-60, 0)

	await get_tree().create_timer(0.3).timeout

	for i in range(nodes.size()):
		var n = nodes[i]
		if not is_instance_valid(n):
			continue
		var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.set_parallel(true)
		tween.tween_property(n, "modulate", Color(1, 1, 1, 1), 0.8)
		if n is Control:
			tween.tween_property(n, "position", n.position - Vector2(-60, 0), 0.8)
		await tween.finished
		await get_tree().create_timer(0.15).timeout

	_cinematic_done = true

func _process(delta: float) -> void:
	_glitch_time += delta
	if _glitch_time >= _next_glitch and _cinematic_done:
		_trigger_logo_glitch()

func _trigger_logo_glitch() -> void:
	_glitch_time = 0.0
	_next_glitch = 1.5 + randf() * 4.0

	var mat = logo_label.material as ShaderMaterial
	if not mat:
		return
	mat.set_shader_parameter("glitch_strength", 0.04)
	mat.set_shader_parameter("chromatic_strength", 0.015)
	mat.set_shader_parameter("tear_frequency", 15.0)
	mat.set_shader_parameter("tear_amount", 0.12)

	var tween = create_tween()
	tween.tween_method(_glitch_lerp.bind(mat), 1.0, 0.0, 0.15)

func _glitch_lerp(t: float, mat: ShaderMaterial) -> void:
	if not is_instance_valid(mat):
		return
	mat.set_shader_parameter("glitch_strength", 0.04 * t)
	mat.set_shader_parameter("chromatic_strength", 0.015 * t)
	mat.set_shader_parameter("tear_amount", 0.12 * t)

func _on_button_hover(btn: Button) -> void:
	if _hovered_button == btn:
		return
	_hovered_button = btn

	if _button_tweens.has(btn):
		_button_tweens[btn].kill()
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "theme_override_colors/font_color", Color(0.95, 0.95, 1.0, 1.0), 0.15)
	_button_tweens[btn] = tween

func _on_button_unhover(btn: Button) -> void:
	if _hovered_button == btn:
		_hovered_button = null
	if _button_tweens.has(btn):
		_button_tweens[btn].kill()
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "theme_override_colors/font_color", Color(0.85, 0.85, 0.9, 1.0), 0.15)
	_button_tweens[btn] = tween

func _switch_state(new_state: MenuState) -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	match _state:
		MenuState.MAIN:
			tween.tween_property(menu_items, "modulate", Color(1, 1, 1, 0), 0.2)
			tween.parallel().tween_property(menu_items, "position", menu_items.position + Vector2(-30, 0), 0.2)
		MenuState.SUB_PLAY:
			tween.tween_property(play_sub_menu, "modulate", Color(1, 1, 1, 0), 0.2)
		MenuState.SETTINGS:
			tween.tween_property(pause_menu, "modulate", Color(1, 1, 1, 0), 0.2)

	await tween.finished

	match _state:
		MenuState.MAIN:
			menu_items.visible = false
		MenuState.SUB_PLAY:
			play_sub_menu.visible = false
		MenuState.SETTINGS:
			pause_menu.visible = false

	_state = new_state

	match _state:
		MenuState.MAIN:
			menu_items.visible = true
			menu_items.modulate = Color(1, 1, 1, 0)
			menu_items.position = Vector2(menu_items.position.x - 30, menu_items.position.y)
			var enter = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			enter.tween_property(menu_items, "modulate", Color(1, 1, 1, 1), 0.25)
			enter.parallel().tween_property(menu_items, "position", menu_items.position - Vector2(-30, 0), 0.25)
			play_btn.grab_focus()
		MenuState.SUB_PLAY:
			play_sub_menu.visible = true
			play_sub_menu.modulate = Color(1, 1, 1, 0)
			var enter = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			enter.tween_property(play_sub_menu, "modulate", Color(1, 1, 1, 1), 0.25)
			if continue_btn.visible:
				continue_btn.grab_focus()
			else:
				campaign_btn.grab_focus()
		MenuState.SETTINGS:
			pause_menu.visible = true
			pause_menu.modulate = Color(1, 1, 1, 0)
			var enter = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			enter.tween_property(pause_menu, "modulate", Color(1, 1, 1, 1), 0.25)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and confirm_panel.visible:
			_on_cancel_new_campaign()
			get_viewport().set_input_as_handled()

func _on_play_pressed() -> void:
	_switch_state(MenuState.SUB_PLAY)

func _on_back_pressed() -> void:
	_switch_state(MenuState.MAIN)

func _on_endless_pressed() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	if cm:
		cm.is_campaign_mode = false
	get_tree().change_scene_to_file("res://scenes/level/endless_mode.tscn")

func _on_continue_pressed() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	if cm and cm.has_save():
		cm.continue_campaign()

func _on_campaign_pressed() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	if cm and cm.has_save():
		confirm_panel.visible = true
		confirm_btn.grab_focus()
	elif cm:
		cm.delete_save()
		cm.start_campaign()
	else:
		get_tree().change_scene_to_file("res://scenes/level/endless_mode.tscn")

func _on_confirm_new_campaign() -> void:
	confirm_panel.visible = false
	var cm = get_node_or_null("/root/CampaignManager")
	if cm:
		cm.delete_save()
		cm.start_campaign()

func _on_cancel_new_campaign() -> void:
	confirm_panel.visible = false
	campaign_btn.grab_focus()

func _on_training_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level/training_ground.tscn")

func _on_settings_pressed() -> void:
	_switch_state(MenuState.SETTINGS)
	pause_menu._on_settings_pressed()

func _on_quit_pressed() -> void:
	get_tree().quit()
