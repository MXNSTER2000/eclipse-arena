class_name CorpoTerminalProp
extends Area2D

signal terminal_opened
signal terminal_closed

@export var terminal_color: Color = Color(0.0, 0.95, 0.4, 1.0)
@export var terminal_scene: PackedScene = preload("res://scenes/ui/corpo_terminal.tscn")

@onready var button_prompt: ButtonPrompt = get_node_or_null("ButtonPrompt") as ButtonPrompt
@onready var screen_visual: Polygon2D = get_node_or_null("ScreenVisual") as Polygon2D

var _player_in_range: bool = false
var _is_terminal_open: bool = false
var _active_terminal_ui: Control = null
var _active_canvas_layer: CanvasLayer = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if button_prompt:
		button_prompt.hide_prompt()
		button_prompt.setup_prompt("[E]", "ACCESS CORPO TERMINAL", terminal_color)

	if screen_visual:
		screen_visual.modulate = terminal_color

	call_deferred("_check_initial_overlap")

func _process(_delta: float) -> void:
	if screen_visual:
		var pulse = (sin(Time.get_ticks_msec() / 250.0) + 1.0) * 0.15 + 0.85
		screen_visual.self_modulate.a = pulse

func _check_initial_overlap() -> void:
	for body in get_overlapping_bodies():
		if _is_player(body):
			_on_body_entered(body)
			break

func _is_player(body: Node2D) -> bool:
	if not is_instance_valid(body):
		return false
	return body is Player or body.is_in_group("player") or body.name == "Player" or (body.get_script() != null and "player" in body.name.to_lower())

func _unhandled_input(event: InputEvent) -> void:
	if _is_terminal_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				close_terminal()
		return

	if _player_in_range and not _is_terminal_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_E or event.keycode == KEY_F:
				get_viewport().set_input_as_handled()
				open_terminal()

func open_terminal() -> void:
	if _is_terminal_open or not is_instance_valid(terminal_scene):
		return

	_is_terminal_open = true
	_set_player_interacting(true)

	if button_prompt:
		button_prompt.hide_prompt()

	_active_canvas_layer = CanvasLayer.new()
	_active_canvas_layer.layer = 95
	get_tree().current_scene.add_child(_active_canvas_layer)

	_active_terminal_ui = terminal_scene.instantiate() as Control
	_active_canvas_layer.add_child(_active_terminal_ui)

	# Add an explicit Close Button to the terminal UI
	var close_btn = Button.new()
	close_btn.text = "[X] CLOSE TERMINAL [ESC]"
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_btn.add_theme_color_override("font_color", Color(1, 0.3, 0.3, 1))
	close_btn.pressed.connect(close_terminal)

	var vbox = _active_terminal_ui.get_node_or_null("MarginContainer/VBoxContainer")
	if vbox:
		vbox.add_child(close_btn)

	terminal_opened.emit()

func close_terminal() -> void:
	if not _is_terminal_open:
		return

	_is_terminal_open = false
	_set_player_interacting(false)

	if is_instance_valid(_active_canvas_layer):
		_active_canvas_layer.queue_free()

	_active_terminal_ui = null
	_active_canvas_layer = null

	terminal_closed.emit()

	if _player_in_range and button_prompt:
		button_prompt.show_prompt("[E]", "ACCESS CORPO TERMINAL", terminal_color)

func _set_player_interacting(interacting: bool) -> void:
	var players = get_tree().get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and "is_interacting" in p:
			p.is_interacting = interacting

func _on_body_entered(body: Node2D) -> void:
	if _is_player(body):
		_player_in_range = true
		if not _is_terminal_open and button_prompt:
			button_prompt.show_prompt("[E]", "ACCESS CORPO TERMINAL", terminal_color)

func _on_body_exited(body: Node2D) -> void:
	if _is_player(body):
		_player_in_range = false
		if button_prompt:
			button_prompt.hide_prompt()
