class_name ElevatorHub
extends Node2D

@onready var player: Player = $Player
@onready var corpo_terminal: PanelContainer = $UI/CorpoTerminal as PanelContainer

func _ready() -> void:
	if is_instance_valid(player):
		player.global_position = Vector2.ZERO
		if is_instance_valid(player.camera):
			player.camera.make_current()
		
	var cm = get_node_or_null("/root/CampaignManager")
	if cm:
		cm.apply_buffs_to_player(player)

	if is_instance_valid(corpo_terminal):
		corpo_terminal.visible = true
