class_name CorpoTerminal
extends PanelContainer

signal upgrade_selected(upgrade_type: String)

@onready var terminal_log: RichTextLabel = $MarginContainer/VBoxContainer/TerminalLog
@onready var command_input: LineEdit = $MarginContainer/VBoxContainer/HBoxInput/CommandInput
@onready var opt1_button: Button = $MarginContainer/VBoxContainer/OptionsContainer/Opt1Button
@onready var opt2_button: Button = $MarginContainer/VBoxContainer/OptionsContainer/Opt2Button
@onready var opt3_button: Button = $MarginContainer/VBoxContainer/OptionsContainer/Opt3Button

var _is_busy: bool = false

func _ready() -> void:
	if command_input:
		command_input.text_submitted.connect(_on_command_submitted)
	if opt1_button:
		opt1_button.pressed.connect(func(): _execute_upgrade("damage"))
	if opt2_button:
		opt2_button.pressed.connect(func(): _execute_upgrade("speed"))
	if opt3_button:
		opt3_button.pressed.connect(func(): _execute_upgrade("nano"))
		
	_display_initial_terminal_text()

func _display_initial_terminal_text() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	var current = cm.current_floor if cm else 1
	var next_fl = current + 1
	
	if is_instance_valid(terminal_log):
		terminal_log.clear()
		terminal_log.append_text("[color=#00f0ff]=== ECLIPSE CORP ELEVATOR TERMINAL v4.2 ===[/color]\n")
		terminal_log.append_text("[color=#00ff88]LOCATION: ELEVATOR HUB - ASCENDING TO FLOOR %d[/color]\n\n" % next_fl)
		terminal_log.append_text("[color=#ffff00]SELECT AUGMENTATION PACKAGE FOR FLOOR %d:[/color]\n" % next_fl)
		terminal_log.append_text("[color=#00f0ff][1] EXECUTE \"upgrade --damage\"[/color]  : Monomolecular Blade (+25% Damage, +10% Crit)\n")
		terminal_log.append_text("[color=#00f0ff][2] EXECUTE \"upgrade --speed\" [/color]  : Neural Overclock (+20% Speed)\n")
		terminal_log.append_text("[color=#00f0ff][3] EXECUTE \"upgrade --nano\"  [/color]  : Nano-Shield Matrix (+25 Max HP & Full Heal)\n\n")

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
			terminal_log.append_text("[color=#ff4444][ERROR] COMMAND NOT RECOGNIZED: '%s'. Type 1, 2, or 3.[/color]\n" % clean_cmd)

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
		terminal_log.append_text("\n[color=#00ff88]%s[/color]\n" % msg)
		terminal_log.append_text("[color=#ffff00][ELEVATOR] DOORS OPENING... ASCENDING...[/color]\n")
		
	upgrade_selected.emit(type)
	
	# Delay briefly to let user read the CLI confirmation before ascending
	var timer = get_tree().create_timer(1.2)
	timer.timeout.connect(func():
		if cm:
			cm.advance_floor()
	)
