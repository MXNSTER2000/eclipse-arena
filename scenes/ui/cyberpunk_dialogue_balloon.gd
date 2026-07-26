class_name CyberpunkDialogueBalloon
extends CanvasLayer

## Cyberpunk-themed dialogue balloon for Dialogue Manager in eclipse-arena

@export var dialogue_resource: DialogueResource
@export var start_from_title: String = ""
@export var auto_start: bool = false
@export var will_block_other_input: bool = true
@export var next_action: StringName = &"ui_accept"
@export var skip_action: StringName = &"ui_cancel"

@onready var balloon: Control = %Balloon
@onready var character_label: RichTextLabel = %CharacterLabel
@onready var dialogue_label: DialogueLabel = %DialogueLabel
@onready var responses_menu: DialogueResponsesMenu = %ResponsesMenu
@onready var progress: Polygon2D = %Progress
@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var panel_container: PanelContainer = %PanelContainer

var temporary_game_states: Array = []
var is_waiting_for_input: bool = false
var will_hide_balloon: bool = false
var locals: Dictionary = {}
var mutation_cooldown: Timer = Timer.new()

var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			apply_dialogue_line()
		else:
			_finish_dialogue()
	get:
		return dialogue_line

func _ready() -> void:
	balloon.hide()
	Engine.get_singleton("DialogueManager").mutated.connect(_on_mutated)

	if responses_menu and responses_menu.next_action.is_empty():
		responses_menu.next_action = next_action

	mutation_cooldown.timeout.connect(_on_mutation_cooldown_timeout)
	add_child(mutation_cooldown)

	_apply_cyberpunk_styles()

	if auto_start:
		if is_instance_valid(dialogue_resource):
			start()

func _apply_cyberpunk_styles() -> void:
	if not panel_container:
		return
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.95)
	bg.border_color = Color(0.0, 0.9, 1.0, 0.8) # Cyber cyan glow border
	bg.border_width_left = 2
	bg.border_width_top = 2
	bg.border_width_right = 2
	bg.border_width_bottom = 2
	bg.corner_radius_top_left = 6
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_right = 6
	bg.corner_radius_bottom_left = 6
	bg.shadow_color = Color(0.0, 0.9, 1.0, 0.2)
	bg.shadow_size = 8
	panel_container.add_theme_stylebox_override("panel", bg)

func _process(_delta: float) -> void:
	if is_instance_valid(dialogue_line) and progress:
		progress.visible = not dialogue_label.is_typing and dialogue_line.responses.size() == 0 and not dialogue_line.has_tag("voice")

func _unhandled_input(_event: InputEvent) -> void:
	if will_block_other_input:
		get_viewport().set_input_as_handled()

func start(with_dialogue_resource: DialogueResource = null, title: String = "", extra_game_states: Array = []) -> void:
	_set_player_interacting(true)
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false
	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource
	if not title.is_empty():
		start_from_title = title
	dialogue_line = await dialogue_resource.get_next_dialogue_line(start_from_title, temporary_game_states)
	show()

func apply_dialogue_line() -> void:
	mutation_cooldown.stop()
	if progress:
		progress.hide()
	is_waiting_for_input = false
	balloon.focus_mode = Control.FOCUS_ALL
	balloon.grab_focus()

	if character_label:
		character_label.visible = not dialogue_line.character.is_empty()
		character_label.text = "[color=#00e5ff][b]" + tr(dialogue_line.character, "dialogue") + "[/b][/color]"

	if dialogue_label:
		dialogue_label.hide()
		dialogue_label.dialogue_line = dialogue_line

	if responses_menu:
		responses_menu.hide()
		responses_menu.responses = dialogue_line.responses

	balloon.show()
	will_hide_balloon = false

	if dialogue_label:
		dialogue_label.show()
		if not dialogue_line.text.is_empty():
			dialogue_label.type_out()
			await dialogue_label.finished_typing

	if dialogue_line.has_tag("voice") and audio_stream_player:
		audio_stream_player.stream = load(dialogue_line.get_tag_value("voice"))
		audio_stream_player.play()
		await audio_stream_player.finished
		next(dialogue_line.next_id)
	elif dialogue_line.responses.size() > 0 and responses_menu:
		balloon.focus_mode = Control.FOCUS_NONE
		responses_menu.show()
	elif dialogue_line.time != "":
		var time: float = dialogue_line.text.length() * 0.02 if dialogue_line.time == "auto" else dialogue_line.time.to_float()
		await get_tree().create_timer(time).timeout
		next(dialogue_line.next_id)
	else:
		is_waiting_for_input = true
		balloon.focus_mode = Control.FOCUS_ALL
		balloon.grab_focus()

func next(next_id: String) -> void:
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)

func _finish_dialogue() -> void:
	_set_player_interacting(false)
	if owner == null:
		queue_free()
	else:
		hide()

func _set_player_interacting(interacting: bool) -> void:
	var players = get_tree().get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and "is_interacting" in p:
			p.is_interacting = interacting

func _on_mutation_cooldown_timeout() -> void:
	if will_hide_balloon:
		will_hide_balloon = false
		balloon.hide()

func _on_mutated(mutation: Dictionary) -> void:
	if not mutation.is_inline:
		is_waiting_for_input = false
		will_hide_balloon = true
		mutation_cooldown.start(0.1)

func _on_balloon_gui_input(event: InputEvent) -> void:
	if dialogue_label and dialogue_label.is_typing:
		var mouse_was_clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()
		var skip_button_was_pressed: bool = event.is_action_pressed(skip_action) or (event is InputEventKey and event.pressed and event.keycode == KEY_E)
		if mouse_was_clicked or skip_button_was_pressed:
			get_viewport().set_input_as_handled()
			dialogue_label.skip_typing()
			return

	if not is_waiting_for_input:
		return
	if dialogue_line and dialogue_line.responses.size() > 0:
		return

	get_viewport().set_input_as_handled()

	if (event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT) or \
	   (event.is_action_pressed(next_action) and get_viewport().gui_get_focus_owner() == balloon) or \
	   (event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_F, KEY_E]):
		next(dialogue_line.next_id)

func _on_responses_menu_response_selected(response: DialogueResponse) -> void:
	next(response.next_id)
