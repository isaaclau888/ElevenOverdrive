extends Node

signal mute_changed(muted: bool)

var player: AudioStreamPlayer
var _started := false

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
	
	await get_tree().process_frame
	_try_start_music()

func _try_start_music() -> void:
	if player ==null or player.stream == null:
		return
	if not player.playing:
		player.play()
	if player.playing:
		_started = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if not _started:
			_try_start_music()

func _input(event: InputEvent) -> void:
	if not _started:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed) or (event is InputEventScreenTouch and event.pressed):
			_try_start_music
		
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
