class_name InteractiveNPC
extends Area2D

signal dialogue_started(npc_name: String)
signal dialogue_ended(npc_name: String)
signal custom_event_triggered(event_name: String)

@export var npc_name: String = "Cyber Citizen"
@export var dialogue_resource: Resource = null
@export var dialogue_start_title: String = "cyber_doc_vex"
@export var npc_color: Color = Color(0.0, 0.9, 1.0, 1.0)

@onready var button_prompt: ButtonPrompt = get_node_or_null("ButtonPrompt") as ButtonPrompt
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var label: Label = get_node_or_null("NameLabel") as Label

const BalloonScene: PackedScene = preload("res://scenes/ui/cyberpunk_dialogue_balloon.tscn")

var _player_in_range: bool = false
var _is_in_dialogue: bool = false

func _ready() -> void:
	if not is_instance_valid(dialogue_resource):
		dialogue_resource = load("res://scenes/level/test_dialogue.dialogue")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if button_prompt:
		button_prompt.hide_prompt()
		button_prompt.setup_prompt("[E]", "TALK TO " + npc_name.to_upper(), npc_color)

	if label:
		label.text = npc_name
		label.modulate = npc_color

	if sprite:
		sprite.modulate = npc_color

	call_deferred("_check_initial_overlap")

func _check_initial_overlap() -> void:
	for body in get_overlapping_bodies():
		if _is_player(body):
			_on_body_entered(body)
			break

func _is_player(body: Node2D) -> bool:
	if not is_instance_valid(body):
		return false
	return body is Player or body.is_in_group("player") or body.name == "Player" or body.get_script() != null and "player" in body.name.to_lower()

func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and not _is_in_dialogue:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_F or event.keycode == KEY_E:
				get_viewport().set_input_as_handled()
				start_dialogue()

func start_dialogue() -> void:
	if not is_instance_valid(dialogue_resource):
		dialogue_resource = load("res://scenes/level/test_dialogue.dialogue")

	if not is_instance_valid(dialogue_resource):
		push_warning("InteractiveNPC: Missing dialogue resource for " + npc_name)
		return

	_is_in_dialogue = true
	if button_prompt:
		button_prompt.hide_prompt()

	dialogue_started.emit(npc_name)

	# Instantiate custom Cyberpunk Dialogue Balloon
	var balloon = BalloonScene.instantiate() as CanvasLayer
	get_tree().current_scene.add_child(balloon)
	balloon.start(dialogue_resource, dialogue_start_title, [self])

	# Listen for tree exited to know when dialogue ends
	balloon.tree_exited.connect(_on_dialogue_finished)

func trigger_sandbox_event(event_name: String) -> void:
	custom_event_triggered.emit(event_name)
	# Relay to current scene if it has handler
	var current_scene = get_tree().current_scene
	if current_scene and current_scene.has_method("handle_sandbox_event"):
		current_scene.handle_sandbox_event(event_name)

func _on_dialogue_finished() -> void:
	_is_in_dialogue = false
	dialogue_ended.emit(npc_name)
	if _player_in_range and button_prompt:
		button_prompt.show_prompt("[E]", "TALK TO " + npc_name.to_upper(), npc_color)

func _on_body_entered(body: Node2D) -> void:
	if _is_player(body):
		_player_in_range = true
		if not _is_in_dialogue and button_prompt:
			button_prompt.show_prompt("[E]", "TALK TO " + npc_name.to_upper(), npc_color)

func _on_body_exited(body: Node2D) -> void:
	if _is_player(body):
		_player_in_range = false
		if button_prompt:
			button_prompt.hide_prompt()
