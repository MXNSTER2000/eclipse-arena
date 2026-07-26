class_name FloatingText
extends Node2D

@onready var label: Label = $Label

enum TextType { NORMAL, CRIT, MARK_DASH, HEAL }

func setup(value: String, type: TextType = TextType.NORMAL) -> void:
	if not is_node_ready():
		await ready
		
	label.text = value
	
	match type:
		TextType.NORMAL:
			label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95, 1.0))
			label.add_theme_font_size_override("font_size", 14)
		TextType.CRIT:
			label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1, 1.0))
			label.add_theme_font_size_override("font_size", 18)
		TextType.MARK_DASH:
			label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95, 1.0))
			label.add_theme_font_size_override("font_size", 16)
		TextType.HEAL:
			label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 1.0))
			label.add_theme_font_size_override("font_size", 14)

	# Animate float & fade out
	scale = Vector2(0.5, 0.5)
	modulate.a = 1.0
	
	var offset_x = randf_range(-12.0, 12.0)
	var target_pos = position + Vector2(offset_x, -35.0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", target_pos, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(self, "scale", Vector2(0.8, 0.8), 0.43)
	tween.tween_property(self, "modulate:a", 0.0, 0.35).set_delay(0.20)
	
	tween.chain().tween_callback(queue_free)

static func spawn(parent: Node, text: String, global_pos: Vector2, type: TextType = TextType.NORMAL) -> void:
	if not is_instance_valid(parent):
		return
	var scene = preload("res://scenes/ui/floating_text.tscn")
	var inst = scene.instantiate() as FloatingText
	if inst:
		inst.global_position = global_pos + Vector2(randf_range(-8, 8), randf_range(-8, 8))
		parent.add_child(inst)
		inst.setup(text, type)
