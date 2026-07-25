class_name MainMenu
extends Control

@onready var campaign_button: Button = get_node_or_null("CenterContainer/VBoxContainer/CampaignButton") as Button
@onready var endless_button: Button = get_node_or_null("CenterContainer/VBoxContainer/EndlessButton") as Button
@onready var training_button: Button = get_node_or_null("CenterContainer/VBoxContainer/TrainingButton") as Button
@onready var settings_button: Button = $CenterContainer/VBoxContainer/SettingsButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton
@onready var pause_menu: PauseMenu = get_node_or_null("PauseMenu") as PauseMenu
@onready var cyber_circuits: Node2D = get_node_or_null("Background/PlatformVisual/CyberCircuits") as Node2D

func _ready() -> void:
	if campaign_button:
		campaign_button.pressed.connect(_on_campaign_pressed)
	if endless_button:
		endless_button.pressed.connect(_on_endless_pressed)
	if training_button:
		training_button.pressed.connect(_on_training_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)

func _process(_delta: float) -> void:
	if is_instance_valid(cyber_circuits):
		var pulse = (sin(Time.get_ticks_msec() / 1000.0 * 2.0) + 1.0) / 2.0
		cyber_circuits.modulate.a = 0.45 + pulse * 0.45

func _on_campaign_pressed() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	if cm:
		cm.start_campaign()
	else:
		get_tree().change_scene_to_file("res://scenes/level/endless_mode.tscn")

func _on_endless_pressed() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	if cm:
		cm.is_campaign_mode = false
	get_tree().change_scene_to_file("res://scenes/level/endless_mode.tscn")

func _on_training_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level/training_ground.tscn")

func _on_settings_pressed() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.visible = true
		pause_menu._on_settings_pressed()

func _on_quit_pressed() -> void:
	get_tree().quit()
