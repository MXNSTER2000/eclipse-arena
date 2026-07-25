class_name GameOverOverlay
extends ColorRect

signal restart_requested
signal quit_requested

@onready var stats_label: Label = $CenterContainer/VBoxContainer/StatsLabel
@onready var restart_button: Button = $CenterContainer/VBoxContainer/RestartButton
@onready var main_menu_button: Button = get_node_or_null("CenterContainer/VBoxContainer/MainMenuButton") as Button
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton

func _ready() -> void:
	visible = false
	process_mode = PROCESS_MODE_ALWAYS
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)

## Shows the Game Over overlay with updated stats and handles tree pause.
func show_game_over(enemies_defeated: int) -> void:
	if stats_label:
		stats_label.text = "THREATS ELIMINATED: %d" % enemies_defeated
		
	visible = true
	modulate.a = 0.0
	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "modulate:a", 1.0, 0.35)
	
	get_tree().paused = true

func _on_restart_pressed() -> void:
	restart_requested.emit()
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_quit_pressed() -> void:
	quit_requested.emit()
	get_tree().paused = false
	get_tree().quit()

