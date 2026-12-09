extends Control

@onready var marquee_panel: PanelContainer = $CenterContainer/VBoxContainer/MarqueeHolder/MarqueePanel
@onready var high_score_label: Label = $CenterContainer/VBoxContainer/HighScoreLabel
@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton
@onready var mute_button: Button = $MuteButton

var base_y := 0.0
var time_acc := 0.0

func _ready() -> void:
	base_y = marquee_panel.position.y
	var best := int(Engine.get_meta("high_score", 0))
	high_score_label.text = "BEST SCORE: %d" % best
	quit_button.visible = not OS.has_feature("web")
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	mute_button.pressed.connect(_on_mute_pressed)
	
	var mm := get_node_or_null("/root/MusicManager")
	if mm != null:
		mm.connect("mute_changed", _update_mute_button)
		_update_mute_button(bool(mm.call("is_muted")))
		
func _process(delta: float) -> void:
	time_acc += delta
	marquee_panel.position.y = base_y + sin(time_acc * 2.2) * 5.0
	
func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://main.tscn")
	
func _on_quit_pressed() -> void:
	get_tree().quit()
	
func _on_mute_pressed() -> void:
	var mm := get_node_or_null("/root/MusicManager")
	if mm != null:
		mm.call("toggle_mute")

func _update_mute_button(muted: bool) -> void:
	mute_button.text = "SOUND: OFF" if muted else "SOUND: ON"
