class_name FloatingText
extends Node2D

## Spawns an animated floating combat text at [param spawn_pos] in world space.
static func spawn(node_tree: Node, spawn_pos: Vector2, text: String, color: Color = Color.WHITE, is_crit: bool = false) -> FloatingText:
	if not is_instance_valid(node_tree):
		return null
		
	var inst = FloatingText.new()
	# Random horizontal offset so overlapping numbers remain legible
	inst.global_position = spawn_pos + Vector2(randf_range(-14.0, 14.0), randf_range(-6.0, 6.0))
	inst.z_index = 100 # Ensure floating text renders over game elements
	
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	# Crisp outline and drop shadow for maximum readability over any background
	var settings = LabelSettings.new()
	settings.font_size = 24 if is_crit else 17
	settings.font_color = color
	settings.outline_size = 4
	settings.outline_color = Color(0.04, 0.04, 0.06, 0.95)
	settings.shadow_size = 3
	settings.shadow_color = Color(0.0, 0.0, 0.0, 0.8)
	settings.shadow_offset = Vector2(1, 1)
	label.label_settings = settings
	
	inst.add_child(label)
	node_tree.add_child(inst)
	
	# Pop-in scale and floating upward tween animation
	inst.scale = Vector2(0.3, 0.3)
	var tween = inst.create_tween()
	tween.set_parallel(true)
	
	var pop_scale = Vector2(1.35, 1.35) if is_crit else Vector2(1.1, 1.1)
	tween.tween_property(inst, "scale", pop_scale, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(inst, "scale", Vector2(1.0, 1.0), 0.08)
	
	var rise_height = 55.0 if is_crit else 38.0
	var target_y = inst.global_position.y - rise_height
	tween.tween_property(inst, "global_position:y", target_y, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(inst, "modulate:a", 0.0, 0.28).set_delay(0.32)
	
	tween.chain().tween_callback(inst.queue_free)
	return inst
