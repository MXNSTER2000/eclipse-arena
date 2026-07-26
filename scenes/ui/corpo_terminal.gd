class_name CorpoTerminal
extends PanelContainer

signal upgrade_selected(upgrade_type: String)

@onready var terminal_log: RichTextLabel = $MarginContainer/VBoxContainer/TerminalLog
@onready var command_input: LineEdit = $MarginContainer/VBoxContainer/HBoxInput/CommandInput
@onready var opt1_button: Button = $MarginContainer/VBoxContainer/OptionsContainer/Opt1Button
@onready var opt2_button: Button = $MarginContainer/VBoxContainer/OptionsContainer/Opt2Button
@onready var opt3_button: Button = $MarginContainer/VBoxContainer/OptionsContainer/Opt3Button

var _is_busy: bool = false

const C_HEADER: String = "#d9d9e6"
const C_INFO: String = "#c0c0cc"
const C_ACCENT: String = "#ffd700"
const C_ERROR: String = "#ff4444"

func _ready() -> void:
	_setup_panel_style()
	if command_input:
		command_input.text_submitted.connect(_on_command_submitted)
	if opt1_button:
		opt1_button.pressed.connect(func(): _execute_upgrade("damage"))
	if opt2_button:
		opt2_button.pressed.connect(func(): _execute_upgrade("speed"))
	if opt3_button:
		opt3_button.pressed.connect(func(): _execute_upgrade("nano"))

	_display_initial_terminal_text()

func _setup_panel_style() -> void:
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.03, 0.06, 0.95)
	bg.border_color = Color(0.5, 0.5, 0.55, 0.3)
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	add_theme_stylebox_override("panel", bg)

	for btn in [opt1_button, opt2_button, opt3_button]:
		if not is_instance_valid(btn):
			continue
		var normal = StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0)
		normal.content_margin_left = 12
		normal.border_width_left = 2
		normal.border_color = Color(0.5, 0.5, 0.55, 0.4)

		var hover = StyleBoxFlat.new()
		hover.bg_color = Color(0.12, 0.12, 0.16, 0.6)
		hover.content_margin_left = 14
		hover.border_width_left = 3
		hover.border_color = Color(0.85, 0.85, 0.9, 0.8)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_stylebox_override("focus", hover)

func _display_initial_terminal_text() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	var current = cm.current_floor if cm else 1
	var next_fl = current + 1

	if is_instance_valid(terminal_log):
		terminal_log.clear()
		terminal_log.append_text("[color=%s]=== ECLIPSE CORP ELEVATOR TERMINAL v4.2 ===[/color]\n" % C_HEADER)
		terminal_log.append_text("[color=%s]LOCATION: ELEVATOR HUB - ASCENDING TO FLOOR %d[/color]\n\n" % [C_INFO, next_fl])
		terminal_log.append_text("[color=%s]SELECT AUGMENTATION PACKAGE FOR FLOOR %d:[/color]\n" % [C_ACCENT, next_fl])
		terminal_log.append_text("[color=%s][1] EXECUTE \"upgrade --damage\"[/color]  : Monomolecular Blade (+25%% Damage, +10%% Crit)\n" % C_HEADER)
		terminal_log.append_text("[color=%s][2] EXECUTE \"upgrade --speed\" [/color]  : Neural Overclock (+20%% Speed)\n" % C_HEADER)
		terminal_log.append_text("[color=%s][3] EXECUTE \"upgrade --nano\"  [/color]  : Nano-Shield Matrix (+25 Max HP & Full Heal)\n\n" % C_HEADER)

func _on_command_submitted(cmd_text: String) -> void:
	if _is_busy:
		return
		
	var clean_cmd = cmd_text.strip_edges().to_lower()
	if command_input:
		command_input.text = ""
		
	if clean_cmd == "1" or clean_cmd == "upgrade --damage" or clean_cmd == "damage":
		_execute_upgrade("damage")
	elif clean_cmd == "2" or clean_cmd == "upgrade --speed" or clean_cmd == "speed":
		_execute_upgrade("speed")
	elif clean_cmd == "3" or clean_cmd == "upgrade --nano" or clean_cmd == "nano":
		_execute_upgrade("nano")
	else:
		if is_instance_valid(terminal_log):
			terminal_log.append_text("[color=%s][ERROR] COMMAND NOT RECOGNIZED: '%s'. Type 1, 2, or 3.[/color]\n" % [C_ERROR, clean_cmd])

func _execute_upgrade(type: String) -> void:
	if _is_busy:
		return
	_is_busy = true
	
	var cm = get_node_or_null("/root/CampaignManager")
	var msg = ""
	
	if type == "damage":
		if cm:
			cm.bonus_damage_multiplier += 0.25
			cm.bonus_crit_chance += 0.10
		msg = "[SUCCESS] INSTALLED: Monomolecular Blade (+25% Damage, +10% Crit)"
	elif type == "speed":
		if cm:
			cm.bonus_speed_multiplier += 0.20
		msg = "[SUCCESS] INSTALLED: Neural Overclock (+20% Speed)"
	elif type == "nano":
		if cm:
			cm.bonus_max_hp += 25
		msg = "[SUCCESS] INSTALLED: Nano-Shield Matrix (+25 Max HP & Full Heal)"

	if is_instance_valid(terminal_log):
		terminal_log.append_text("\n[color=%s]%s[/color]\n" % [C_INFO, msg])
		terminal_log.append_text("[color=%s][ELEVATOR] DOORS OPENING... ASCENDING...[/color]\n" % C_ACCENT)
		
	upgrade_selected.emit(type)
	
	# Delay briefly to let user read the CLI confirmation before ascending
	var timer = get_tree().create_timer(1.2)
	timer.timeout.connect(func():
		if cm:
			cm.advance_floor()
	)
