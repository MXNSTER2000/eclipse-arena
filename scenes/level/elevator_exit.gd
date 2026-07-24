class_name ElevatorExit
extends Area2D

signal elevator_entered

@onready var laser_barrier: Line2D = $LaserBarrier
@onready var status_label: Label = $StatusLabel
@onready var door_visual: Polygon2D = $DoorVisual

var is_unlocked: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_set_locked_state(true)

func _set_locked_state(locked: bool) -> void:
	is_unlocked = not locked
	if is_instance_valid(laser_barrier):
		laser_barrier.default_color = Color(1.0, 0.2, 0.2, 0.9) if locked else Color(0.1, 1.0, 0.4, 0.9)
	if is_instance_valid(status_label):
		status_label.text = "LOCKED" if locked else "ASCEND"
		status_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2) if locked else Color(0.1, 1.0, 0.4))

func unlock() -> void:
	if is_unlocked:
		return
	_set_locked_state(false)
	
	if is_instance_valid(door_visual):
		var tween = create_tween()
		tween.tween_property(door_visual, "scale:x", 0.2, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -50), "ELEVATOR UNLOCKED!", Color(0.1, 1.0, 0.4), true)

func _on_body_entered(body: Node2D) -> void:
	if is_unlocked and body.is_in_group("player"):
		elevator_entered.emit()
		
		# Ascend elevator transition UI announcement
		var cm = get_node_or_null("/root/CampaignManager")
		if cm and cm.is_campaign_mode:
			var text = "FLOOR %d CLEARED! ASCENDING TO FLOOR %d..." % [cm.current_floor, cm.current_floor + 1]
			FloatingText.spawn(get_tree().current_scene, body.global_position + Vector2(0, -60), text, Color(1.0, 0.85, 0.1), true)
			call_deferred("_trigger_next_floor", cm)

func _trigger_next_floor(cm: Node) -> void:
	cm.go_to_elevator_hub()
