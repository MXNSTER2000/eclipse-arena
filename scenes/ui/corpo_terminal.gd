class_name CorpoTerminal
extends PanelContainer

signal upgrade_selected(upgrade_type: String)
signal terminal_closed

@onready var terminal_log: RichTextLabel = get_node_or_null("MarginContainer/VBoxContainer/TerminalLog") as RichTextLabel
@onready var command_input: LineEdit = get_node_or_null("MarginContainer/VBoxContainer/HBoxInput/CommandInput") as LineEdit
@onready var prompt_label: Label = get_node_or_null("MarginContainer/VBoxContainer/HBoxInput/PromptLabel") as Label

var _is_busy: bool = false
var _command_history: Array[String] = []
var _history_index: int = -1

# High-contrast Amber Phosphor Monospace Color Palette
const C_AMBER_BRIGHT: String = "#ffd700"
const C_AMBER_MAIN: String = "#ffaa00"
const C_AMBER_DIM: String = "#b87800"
const C_WHITE: String = "#ffffff"
const C_ERROR: String = "#ff4444"

const AVAILABLE_COMMANDS: Array[String] = [
	"help", "ls", "status", "upgrade 1", "upgrade 2", "upgrade 3",
	"clear", "matrix", "sudo", "exit"
]

func _ready() -> void:
	_setup_pure_terminal_style()
	gui_input.connect(_on_panel_gui_input)

	if command_input:
		command_input.text_submitted.connect(_on_command_submitted)
		command_input.gui_input.connect(_on_input_gui_input)
		command_input.call_deferred("grab_focus")

	_display_boot_sequence()

func _on_panel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if is_instance_valid(command_input):
			command_input.call_deferred("grab_focus")

func _setup_pure_terminal_style() -> void:
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.02, 0.04, 0.98) # Pitch-black dark mode
	bg.border_color = Color(1.0, 0.65, 0.0, 0.5) # Fine amber line
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_right = 4
	bg.corner_radius_bottom_left = 4
	add_theme_stylebox_override("panel", bg)

	# Apply SystemFont (Consolas / Courier New / Monospace) for 100% pixel-perfect CLI alignment
	var mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["Consolas", "Courier New", "Lucida Console", "monospace"])

	if is_instance_valid(terminal_log):
		terminal_log.add_theme_font_override("normal_font", mono_font)
		terminal_log.add_theme_font_override("mono_font", mono_font)
		terminal_log.add_theme_font_override("bold_font", mono_font)

	if is_instance_valid(command_input):
		command_input.add_theme_font_override("font", mono_font)
		var transparent_sb = StyleBoxEmpty.new()
		command_input.add_theme_stylebox_override("normal", transparent_sb)
		command_input.add_theme_stylebox_override("focus", transparent_sb)

	var title_lbl = get_node_or_null("MarginContainer/VBoxContainer/HeaderBar/TitleLabel") as Label
	var exit_lbl = get_node_or_null("MarginContainer/VBoxContainer/HeaderBar/ExitHint") as Label
	var prompt_lbl = get_node_or_null("MarginContainer/VBoxContainer/HBoxInput/PromptLabel") as Label
	for lbl in [title_lbl, exit_lbl, prompt_lbl]:
		if is_instance_valid(lbl):
			lbl.add_theme_font_override("font", mono_font)

func _display_boot_sequence() -> void:
	if not is_instance_valid(terminal_log):
		return

	var cm = get_node_or_null("/root/CampaignManager")
	var current = cm.current_floor if cm else 1
	var next_fl = current + 1

	terminal_log.clear()
	var ascii_art = """[font_size=11][color=%s] ╔══════════════════════════════════════════════════════╗
 ║   ███████╗ ██████╗██╗     ██╗██████╗ ███████╗███████╗║
 ║   ██╔════╝██╔════╝██║     ██║██╔══██╗██╔════╝██╔════╝║
 ║   █████╗  ██║     ██║     ██║██████╔╝███████╗█████╗  ║
 ║   ██╔══╝  ██║     ██║     ██║██╔═══╝ ╚════██║██╔══╝  ║
 ║   ███████╗╚██████╗███████╗██║██║     ███████║███████╗║
 ║   ╚══════╝ ╚═════╝╚══════╝╚═╝╚═╝     ╚══════╝╚══════╝║
 ║        [ ECLIPSE CORPORATION - TERMINAL v4.2 ]       ║
 ╚══════════════════════════════════════════════════════╝[/color][/font_size]
""" % C_AMBER_BRIGHT

	terminal_log.append_text(ascii_art)
	terminal_log.append_text("[color=%s]ECLIPSE CORP HARDWARE TELEMETRY & ELEVATOR TERMINAL OS [v4.2.0-LNX][/color]\n" % C_AMBER_MAIN)
	terminal_log.append_text("[color=%s]SYSTEM MEMORY: 640KB OK | BUS FREQUENCY: 133MHz | SECURE SHELL ACTIVE[/color]\n" % C_AMBER_DIM)
	terminal_log.append_text("[color=%s]LOGGED IN AS: runner@eclipse-corp (SECURITY CLEARANCE: LEVEL 4)[/color]\n" % C_AMBER_DIM)
	terminal_log.append_text("[color=%s]----------------------------------------------------------------------[/color]\n" % C_AMBER_DIM)
	terminal_log.append_text("[color=%s]ELEVATOR STATUS: ASCENDING TO FLOOR %d[/color]\n" % [C_AMBER_BRIGHT, next_fl])
	terminal_log.append_text("[color=%s]SELECT AUGMENTATION PACKAGE TO INITIALIZE INFLOW:[/color]\n" % C_AMBER_MAIN)
	terminal_log.append_text("[color=%s]  [1] upgrade 1 (or 1) : Monomolecular Blade (+25%% Damage, +10%% Crit)[/color]\n" % C_AMBER_BRIGHT)
	terminal_log.append_text("[color=%s]  [2] upgrade 2 (or 2) : Neural Overclock (+20%% Speed)[/color]\n" % C_AMBER_BRIGHT)
	terminal_log.append_text("[color=%s]  [3] upgrade 3 (or 3) : Nano-Shield Matrix (+25 Max HP & Full Heal)[/color]\n" % C_AMBER_BRIGHT)
	terminal_log.append_text("[color=%s]----------------------------------------------------------------------[/color]\n" % C_AMBER_DIM)
	terminal_log.append_text("[color=%s]Type 1, 2, 3 or 'upgrade <1-3>'. Type 'help' for manual, 'exit' or ESC to close.[/color]\n\n" % C_AMBER_DIM)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_cmd_exit()

func _on_input_gui_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return

	if event.keycode == KEY_UP:
		if _command_history.size() > 0:
			if _history_index == -1:
				_history_index = _command_history.size() - 1
			else:
				_history_index = max(0, _history_index - 1)
			command_input.text = _command_history[_history_index]
			command_input.caret_column = command_input.text.length()
			get_viewport().set_input_as_handled()

	elif event.keycode == KEY_DOWN:
		if _history_index != -1:
			_history_index += 1
			if _history_index >= _command_history.size():
				_history_index = -1
				command_input.text = ""
			else:
				command_input.text = _command_history[_history_index]
			command_input.caret_column = command_input.text.length()
			get_viewport().set_input_as_handled()

	elif event.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		_autocomplete_input()

func _autocomplete_input() -> void:
	var current_text = command_input.text.strip_edges().to_lower()
	if current_text.is_empty():
		return
	for cmd in AVAILABLE_COMMANDS:
		if cmd.begins_with(current_text):
			command_input.text = cmd
			command_input.caret_column = cmd.length()
			break

func _on_command_submitted(cmd_text: String) -> void:
	if _is_busy:
		return

	var clean_cmd = cmd_text.strip_edges()
	if clean_cmd.is_empty():
		return

	if command_input:
		command_input.text = ""
		command_input.call_deferred("grab_focus")

	_command_history.append(clean_cmd)
	_history_index = -1

	# Echo typed command in prompt style
	if is_instance_valid(terminal_log):
		terminal_log.append_text("[color=%s]runner@eclipse-os:~$ %s[/color]\n" % [C_AMBER_BRIGHT, clean_cmd])

	var lower_cmd = clean_cmd.to_lower()

	if lower_cmd in ["1", "upgrade 1", "upgrade --damage", "damage"]:
		_execute_upgrade("damage")
	elif lower_cmd in ["2", "upgrade 2", "upgrade --speed", "speed"]:
		_execute_upgrade("speed")
	elif lower_cmd in ["3", "upgrade 3", "upgrade --nano", "nano"]:
		_execute_upgrade("nano")
	elif lower_cmd in ["help", "?", "man"]:
		_cmd_help()
	elif lower_cmd in ["ls", "dir", "packages"]:
		_cmd_ls()
	elif lower_cmd in ["status", "info", "stats"]:
		_cmd_status()
	elif lower_cmd in ["clear", "cls"]:
		_cmd_clear()
	elif lower_cmd == "matrix":
		_cmd_matrix()
	elif lower_cmd.begins_with("sudo"):
		_cmd_sudo()
	elif lower_cmd in ["exit", "quit"]:
		_cmd_exit()
	else:
		if is_instance_valid(terminal_log):
			terminal_log.append_text("[color=%s][ERROR] command not found: '%s'. Type 'help' for command manual.[/color]\n\n" % [C_ERROR, clean_cmd])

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
		msg = "[SUCCESS] INITIALIZED: Monomolecular Blade (+25% Damage, +10% Crit)"
	elif type == "speed":
		if cm:
			cm.bonus_speed_multiplier += 0.20
		msg = "[SUCCESS] INITIALIZED: Neural Overclock (+20% Speed)"
	elif type == "nano":
		if cm:
			cm.bonus_max_hp += 25
		msg = "[SUCCESS] INITIALIZED: Nano-Shield Matrix (+25 Max HP & Full Heal)"

	if is_instance_valid(terminal_log):
		terminal_log.append_text("\n[color=%s]%s[/color]\n" % [C_AMBER_BRIGHT, msg])
		terminal_log.append_text("[color=%s][ELEVATOR] HYDRAULICS ENGAGED... ASCENDING TO NEXT FLOOR...[/color]\n\n" % C_AMBER_MAIN)

	upgrade_selected.emit(type)

	var timer = get_tree().create_timer(1.2)
	timer.timeout.connect(func():
		if cm:
			cm.advance_floor()
		else:
			_cmd_exit()
	)

func _cmd_help() -> void:
	if is_instance_valid(terminal_log):
		terminal_log.append_text("[color=%s]=== ECLIPSE SHELL COMMAND MANUAL ===[/color]\n" % C_AMBER_BRIGHT)
		terminal_log.append_text("  [color=%s]1, 2, 3 / upgrade <1-3>[/color] : Install augmentation package (1: Damage, 2: Speed, 3: Nano-HP)\n" % C_AMBER_MAIN)
		terminal_log.append_text("  [color=%s]ls / dir[/color]              : List available augmentation packages\n" % C_AMBER_MAIN)
		terminal_log.append_text("  [color=%s]status[/color]                : Display player hardware & campaign telemetry\n" % C_AMBER_MAIN)
		terminal_log.append_text("  [color=%s]clear[/color]                 : Clear screen terminal output\n" % C_AMBER_MAIN)
		terminal_log.append_text("  [color=%s]matrix[/color]                : Run retro matrix rain simulation\n" % C_AMBER_MAIN)
		terminal_log.append_text("  [color=%s]exit[/color]                  : Close terminal connection\n\n" % C_AMBER_MAIN)

func _cmd_ls() -> void:
	if is_instance_valid(terminal_log):
		terminal_log.append_text("[color=%s]AUGMENTATION PACKAGES AVAILABLE IN MEMORY:[/color]\n" % C_AMBER_BRIGHT)
		terminal_log.append_text("  drw-r--r--  [1] pkg_01_monomolecular.bin  (25%% DMG / 10%% CRIT)\n")
		terminal_log.append_text("  drw-r--r--  [2] pkg_02_neural_overclock.bin (20%% MOVE SPEED)\n")
		terminal_log.append_text("  drw-r--r--  [3] pkg_03_nano_shield_hp.bin  (+25 MAX HP & HEAL)\n\n")

func _cmd_status() -> void:
	var cm = get_node_or_null("/root/CampaignManager")
	var fl = cm.current_floor if cm else 1
	var dmg_m = cm.bonus_damage_multiplier if cm else 1.0
	var spd_m = cm.bonus_speed_multiplier if cm else 1.0
	var hp_b = cm.bonus_max_hp if cm else 0

	if is_instance_valid(terminal_log):
		terminal_log.append_text("[color=%s]=== PLAYER HARDWARE TELEMETRY ===[/color]\n" % C_AMBER_BRIGHT)
		terminal_log.append_text("  CURRENT FLOOR     : %d\n" % fl)
		terminal_log.append_text("  DAMAGE MULTIPLIER : %.2fx\n" % dmg_m)
		terminal_log.append_text("  SPEED MULTIPLIER  : %.2fx\n" % spd_m)
		terminal_log.append_text("  BONUS MAX HEALTH  : +%d HP\n\n" % hp_b)

func _cmd_clear() -> void:
	if is_instance_valid(terminal_log):
		terminal_log.clear()

func _cmd_matrix() -> void:
	if is_instance_valid(terminal_log):
		terminal_log.append_text("[color=%s]01000101 01000011 01001100 01001001 01000000 01010011 01000101[/color]\n" % C_AMBER_BRIGHT)
		terminal_log.append_text("[color=%s]ENTER THE MATRIX... ALL SYSTEMS OPERATIONAL[/color]\n\n" % C_AMBER_MAIN)

func _cmd_sudo() -> void:
	if is_instance_valid(terminal_log):
		terminal_log.append_text("[color=%s][SECURITY ALERT] runner is not in the sudoers file. This incident will be reported.[/color]\n\n" % C_ERROR)

func _cmd_exit() -> void:
	terminal_closed.emit()

	# Unfreeze player when terminal closes
	var players = get_tree().get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and "is_interacting" in p:
			p.is_interacting = false

	var parent = get_parent()
	if parent is CanvasLayer:
		parent.queue_free()
	else:
		hide()
