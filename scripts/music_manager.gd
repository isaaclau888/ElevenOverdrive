extends Node

signal mute_changed(muted: bool)

var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.bus = "Master"
	player.volume_db = -8.0
	if ResourceLoader.exists("res://audio/bgm.mp3"):
		var stream := load("res://audio/bgm.mp3") as AudioStreamMP3
		if stream != null:
			stream.loop = true
			player.stream = stream 
	add_child(player)
	if player.stream != null:
		player.play()
		
func is_muted() -> bool:
	return AudioServer.is_bus_mute(0)
	
func toggle_mute() -> void:
	var muted := not is_muted()
	AudioServer.set_bus_mute(0, muted)
	mute_changed.emit(muted)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_M:
			toggle_mute()
