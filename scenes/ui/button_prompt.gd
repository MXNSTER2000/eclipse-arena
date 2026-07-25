class_name ButtonPrompt
extends Node2D

@export var key_text: String = "[F]"
@export var action_text: String = "EXECUTE"
@export var prompt_color: Color = Color(1.0, 0.25, 0.25, 1.0)

@onready var container: PanelContainer = get_node_or_null("PanelContainer") as PanelContainer
@onready var key_label: Label = get_node_or_null("PanelContainer/Margin/HBox/KeyLabel") as Label
@onready var action_label: Label = get_node_or_null("PanelContainer/Margin/HBox/ActionLabel") as Label

var _float_offset: float = 0.0

func _ready() -> void:
	_float_offset = randf() * TAU
	setup_prompt(key_text, action_text, prompt_color)

func setup_prompt(key: String, action: String, color: Color = Color(1.0, 0.25, 0.25, 1.0)) -> void:
	key_text = key
	action_text = action
	prompt_color = color

	if key_label:
		key_label.text = key_text
	if action_label:
		action_label.text = action_text
	if container:
		container.modulate = prompt_color

func _process(_delta: float) -> void:
	if visible:
		# Floating sine wave pulse
		var pulse = (sin((Time.get_ticks_msec() / 1000.0) * 5.0 + _float_offset) + 1.0) * 0.15 + 0.85
		scale = Vector2(pulse, pulse)

func show_prompt(key: String = "", action: String = "", color: Color = Color.WHITE) -> void:
	if key != "":
		key_text = key
	if action != "":
		action_text = action
	if color != Color.WHITE:
		prompt_color = color
	setup_prompt(key_text, action_text, prompt_color)
	visible = true

func hide_prompt() -> void:
	visible = false
