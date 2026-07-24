class_name FloatingText
extends Node2D

## Spawns a streamlined animated floating combat text at [param spawn_pos] in world space.
static func spawn(node_tree: Node, spawn_pos: Vector2, text: String, color: Color = Color.WHITE, is_crit: bool = false) -> FloatingText:
	if not is_instance_valid(node_tree):
		return null
		
	var inst = FloatingText.new()
	inst.global_position = spawn_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0))
	inst.z_index = 100
	
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BOTH
	
	# Compact font size & crisp outline for fast, clean reading
	var settings = LabelSettings.new()
	settings.font_size = 18 if is_crit else 13
	settings.font_color = color
	settings.outline_size = 3
	settings.outline_color = Color(0.04, 0.04, 0.06, 0.95)
	settings.shadow_size = 2
	settings.shadow_color = Color(0.0, 0.0, 0.0, 0.7)
	settings.shadow_offset = Vector2(1, 1)
	label.label_settings = settings
	
	inst.add_child(label)
	node_tree.add_child(inst)
	
	# Fast pop-in & rapid 0.32s upward float to avoid screen clutter
	inst.scale = Vector2(0.4, 0.4)
	var tween = inst.create_tween()
	tween.set_parallel(true)
	
	var pop_scale = Vector2(1.2, 1.2) if is_crit else Vector2(1.0, 1.0)
	tween.tween_property(inst, "scale", pop_scale, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(inst, "scale", Vector2(1.0, 1.0), 0.05)
	
	var rise_height = 26.0 if is_crit else 18.0
	var target_y = inst.global_position.y - rise_height
	tween.tween_property(inst, "global_position:y", target_y, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(inst, "modulate:a", 0.0, 0.14).set_delay(0.18)
	
	tween.chain().tween_callback(inst.queue_free)
	return inst
