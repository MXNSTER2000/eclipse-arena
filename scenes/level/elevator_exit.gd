class_name ElevatorExit
extends Area2D

signal elevator_entered

@onready var visual_rect: Polygon2D = get_node_or_null("VisualRect") as Polygon2D
@onready var laser_barrier: Line2D = get_node_or_null("LaserBarrier") as Line2D
@onready var status_label: Label = get_node_or_null("StatusLabel") as Label

var is_locked: bool = true

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_set_locked_state(true)

func _set_locked_state(locked: bool) -> void:
	is_locked = locked
	var col = Color(1.0, 0.2, 0.2, 0.9) if locked else Color(0.1, 1.0, 0.4, 0.9)
	
	if is_instance_valid(visual_rect):
		visual_rect.modulate = col
	if is_instance_valid(laser_barrier):
		laser_barrier.default_color = col
	if is_instance_valid(status_label):
		status_label.text = "LOCKED" if locked else "ASCEND"
		status_label.add_theme_color_override("font_color", col)

func unlock() -> void:
	if not is_locked:
		return
	_set_locked_state(false)

	FloatingText.spawn(get_tree().current_scene, "ELEVATOR UNLOCKED!", global_position + Vector2(0, -50), FloatingText.TextType.HEAL)

func _on_body_entered(body: Node2D) -> void:
	if not is_locked and body.is_in_group("player"):
		elevator_entered.emit()
		
		var cm = get_node_or_null("/root/CampaignManager")
		if cm:
			if cm.is_campaign_mode:
				cm.call_deferred("go_to_elevator_hub")
			else:
				cm.call_deferred("load_next_floor")
