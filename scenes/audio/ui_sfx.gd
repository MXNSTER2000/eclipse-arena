extends Node

const ToneGen = preload("res://scenes/audio/tone_generator.gd")

var _player: AudioStreamPlayer
var _hover_stream: AudioStream
var _click_stream: AudioStream

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "UISFXPlayer"
	_player.bus = "SFX"
	add_child(_player)
	_hover_stream = ToneGen.sine_wave(0.03, 800.0)
	_click_stream = ToneGen.sine_wave(0.06, 600.0)

func play_hover() -> void:
	if is_instance_valid(_player):
		_player.stream = _hover_stream
		_player.play()

func play_click() -> void:
	if is_instance_valid(_player):
		_player.stream = _click_stream
		_player.play()
