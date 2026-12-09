extends Node2D

const SYMBOLS := ["7", "11", "BAR", "OVR"]
const ReelScript := preload("res://scripts/reel_symbol.gd")

@export_group("Gameplay")
@export var max_pulls := 5
@export var max_power := 11.0
@export var charge_rate := 8.2
@export var overdrive_threshold := 9.5
@export var weak_power_threshold := 4.0
@export var mult_max_power := 2.0
@export var mult_overdrive := 1.5
@export var mult_weak := 0.75

@onready var cabinet: Control = $Cabinet
@onready var score_label: Label = $TopBadges/ScoreBadge/ScoreLabel
@onready var pulls_label: Label = $TopBadges/PullsBadge/PullsLabel
@onready var top_menu_button: Button = $TopMenuButton
@onready var mute_button: Button = $MuteButton
@onready var reel_1: ReelScript = $Cabinet/ReelsFrame/ReelsBox/Reel1
@onready var reel_2: ReelScript = $Cabinet/ReelsFrame/ReelsBox/Reel2
@onready var reel_3: ReelScript = $Cabinet/ReelsFrame/ReelsBox/Reel3
@onready var hold_1: Button = $Cabinet/HoldRow/Hold1
@onready var hold_2: Button = $Cabinet/HoldRow/Hold2
@onready var hold_3: Button = $Cabinet/HoldRow/Hold3
@onready var power_bar: ProgressBar = $Cabinet/PowerBar
@onready var led_label: Label = $Cabinet/PowerBar/LedLabel
@onready var status_label: Label = $Cabinet/StatusLabel
@onready var menu_button: Button = $Cabinet/MenuButton
@onready var dome_light: Panel = $Cabinet/DomeLight
@onready var win_line: Line2D = $Cabinet/ReelsFrame/WinLine
@onready var marquee_bulbs: Control = $Cabinet/MarqueeBulbs
@onready var lever_pivot: Node2D = $LeverPivot
@onready var lever_shaft: ColorRect = $LeverPivot/Shaft
@onready var lever_shaft_shadow: ColorRect = $LeverPivot/ShaftShadow
@onready var lever_knob: Panel = $LeverPivot/Knob
@onready var win_particles: CPUParticles2D = $WinParticles
@onready var popup_layer: Node2D = $PopupLayer
@onready var spin_timer: Timer = $SpinTimer
@onready var stop_timer: Timer = $StopTimer
@onready var tick_sfx: AudioStreamPlayer = $TickSfx
@onready var snap_sfx: AudioStreamPlayer = $SnapSfx
@onready var thud_sfx: AudioStreamPlayer = $ThudSfx
@onready var win_sfx: AudioStreamPlayer = $WinSfx

var score := 0
var pulls_left := 5
var power := 0.0
var last_tick_step := 0
var charging := false
var spinning := false
var held := [false, false, false]
var locked := [false, false, false]
var values := ["7", "7", "7"]
var lever_target := 0.0

var base_pos := Vector2.ZERO
var cabinet_base_pos := Vector2.ZERO
var shake_amount := 0.0
var dome_flash := 0.0
var win_line_timer := 0.0
var bulb_phase := 0.0
var time_acc := 0.0
var popups: Array[Dictionary] = []

func _ready() -> void:
	randomize()
	pulls_left = max_pulls
	base_pos = position
	cabinet_base_pos = cabinet.position
	power_bar.min_value = 0.0
	power_bar.max_value = max_power
	power_bar.value = 0.0

	if ResourceLoader.exists("res://fonts/PressStart2P-Regular.ttf") and cabinet.theme != null:
		cabinet.theme.default_font = load("res://fonts/PressStart2P-Regular.ttf") as Font

	spin_timer.timeout.connect(_on_spin_tick)
	stop_timer.timeout.connect(_on_reel_stop)
	marquee_bulbs.draw.connect(_draw_bulbs)
	popup_layer.draw.connect(_draw_popups)
	top_menu_button.pressed.connect(_return_to_menu)
	menu_button.pressed.connect(_return_to_menu)
	mute_button.pressed.connect(_on_mute_pressed)

	var mm := get_node_or_null("/root/MusicManager")
	if mm != null:
		mm.connect("mute_changed", _update_mute_button)
		_update_mute_button(bool(mm.call("is_muted")))

	var buttons := _hold_buttons()
	for i in range(buttons.size()):
		buttons[i].toggled.connect(_on_hold_toggled.bind(i))

	for r in _reels():
		r.set_symbol("7")

	led_label.text = "READY TO SPIN"
	menu_button.visible = false
	_update_displays()

func _process(delta: float) -> void:
	time_acc += delta
	_handle_pull_input(delta)
	_update_lever(delta)
	_update_cabinet_motion(delta)
	_update_popups(delta)
	_update_lights(delta)

func _handle_pull_input(delta: float) -> void:
	if not spinning and pulls_left > 0:
		if Input.is_action_pressed("pull"):
			charging = true
			power = minf(power + charge_rate * delta, max_power)
			power_bar.value = power
			lever_target = deg_to_rad((power / max_power) * 50.0)
			status_label.text = "POWER %.1f" % power
			led_label.text = "OVERDRIVE ACTIVE" if power >= overdrive_threshold else "CHARGING %.1f / %.0f" % [power, max_power]
			var step := int((power / max_power) / 0.12)
			if step > last_tick_step:
				last_tick_step = step
				tick_sfx.pitch_scale = lerpf(0.9, 1.45, power / max_power)
				tick_sfx.play()
		elif charging:
			charging = false
			_start_spin()
	elif not spinning:
		lever_target = lerpf(lever_target, 0.0, 10.0 * delta)

func _update_lever(delta: float) -> void:
	lever_pivot.rotation = lerpf(lever_pivot.rotation, lever_target, 14.0 * delta)
	var pull_ratio := clampf(lever_pivot.rotation / deg_to_rad(60.0), 0.0, 1.0)
	var arm_len := lerpf(118.0, 84.0, pull_ratio)
	lever_shaft.offset_top = -arm_len
	lever_shaft_shadow.offset_top = -arm_len
	lever_knob.offset_top = -arm_len - 16.0
	lever_knob.offset_bottom = -arm_len + 16.0

func _update_cabinet_motion(delta: float) -> void:
	cabinet.position = cabinet_base_pos + Vector2(0.0, sin(time_acc * 2.0) * 2.5)
	if shake_amount > 0.05:
		position = base_pos + Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))
		shake_amount = lerpf(shake_amount, 0.0, 14.0 * delta)
	elif position != base_pos:
		position = base_pos

func _update_popups(delta: float) -> void:
	var remaining: Array[Dictionary] = []
	for p in popups:
		var life := float(p["life"]) - delta
		if life > 0.0:
			p["life"] = life
			p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, -45.0 * delta)
			remaining.append(p)
	popups = remaining
	popup_layer.queue_redraw()

func _update_lights(delta: float) -> void:
	if dome_flash > 0.0:
		dome_flash = maxf(0.0, dome_flash - delta)
		var lit := int(dome_flash * 16.0) % 2 == 0
		dome_light.modulate = Color(1.35, 1.15, 1.15) if lit else Color.WHITE
	else:
		dome_light.modulate = Color.WHITE

	if win_line_timer > 0.0:
		win_line_timer = maxf(0.0, win_line_timer - delta)
		win_line.visible = int(win_line_timer * 12.0) % 2 == 0
	else:
		win_line.visible = false

	bulb_phase += delta * (20.0 if dome_flash > 0.0 else (16.0 if spinning else 2.5))
	marquee_bulbs.queue_redraw()

func _on_hold_toggled(toggled_on: bool, idx: int) -> void:
	if spinning or pulls_left <= 0:
		_hold_buttons()[idx].set_pressed_no_signal(held[idx])
		return
	held[idx] = toggled_on
	_reels()[idx].set_held(toggled_on)

func _on_mute_pressed() -> void:
	var mm := get_node_or_null("/root/MusicManager")
	if mm != null:
		mm.call("toggle_mute")

func _update_mute_button(muted: bool) -> void:
	mute_button.text = "SOUND: OFF" if muted else "SOUND: ON"

func _save_high_score() -> void:
	var best := int(Engine.get_meta("high_score", 0))
	if score > best:
		Engine.set_meta("high_score", score)

func _return_to_menu() -> void:
	_save_high_score()
	get_tree().change_scene_to_file("res://title_screen.tscn")

func _start_spin() -> void:
	spinning = true
	pulls_left -= 1
	last_tick_step = 0
	locked = [held[0], held[1], held[2]]
	lever_target = deg_to_rad(60.0)
	shake_amount = 4.0
	snap_sfx.play()
	status_label.text = "SPINNING..."
	led_label.text = "SPINNING REELS..."
	_update_displays()

	var reels := _reels()
	for i in range(3):
		if not locked[i]:
			reels[i].set_spinning(true)

	spin_timer.wait_time = 0.04 if power >= overdrive_threshold else 0.065
	spin_timer.start()
	stop_timer.wait_time = 0.25 + (power / max_power) * 0.25
	stop_timer.start()

func _on_spin_tick() -> void:
	var reels := _reels()
	for i in range(3):
		if not locked[i]:
			values[i] = SYMBOLS[randi() % SYMBOLS.size()]
			reels[i].set_symbol(values[i])

func _on_reel_stop() -> void:
	var idx := locked.find(false)
	if idx == -1:
		_end_spin()
		return
	locked[idx] = true
	var reel: ReelScript = _reels()[idx]
	reel.set_spinning(false)
	reel.trigger_bounce()
	thud_sfx.pitch_scale = 0.95 + float(idx) * 0.06
	thud_sfx.play()
	shake_amount = 2.5
	if locked.find(false) != -1:
		stop_timer.start()
	else:
		_end_spin()

func _end_spin() -> void:
	spinning = false
	spin_timer.stop()
	lever_target = 0.0

	var spin_power := power
	var mult := _compute_multiplier(spin_power)
	var gained := int(round(_payout() * mult))
	score += gained
	power = 0.0
	power_bar.value = 0.0

	_save_high_score()
	_clear_holds()
	_trigger_win_feedback(gained, spin_power)
	_update_status_text(gained)
	_update_displays()

func _compute_multiplier(spin_power: float) -> float:
	if spin_power >= max_power:
		pulls_left = mini(pulls_left + 1, max_pulls)
		return mult_max_power
	if spin_power >= overdrive_threshold:
		return mult_overdrive
	if spin_power < weak_power_threshold:
		return mult_weak
	return 1.0

func _trigger_win_feedback(gained: int, spin_power: float) -> void:
	var pop_origin := cabinet.position + Vector2(cabinet.size.x * 0.5, 90.0)
	var is_overdrive := spin_power >= overdrive_threshold
	var is_max := spin_power >= max_power
	if gained > 0:
		var reels := _reels()
		for i in range(3):
			reels[i].trigger_bounce(float(i) * 0.10)
		win_sfx.pitch_scale = 1.28 if is_max else (1.16 if is_overdrive else 1.0)
		win_sfx.play()
		win_particles.amount = 72 if is_max else (52 if gained >= 150 else 28)
		win_particles.initial_velocity_max = 390.0 if is_max else 330.0
		win_particles.restart()
		win_particles.emitting = true
		win_line_timer = 2.0 if is_overdrive or gained >= 150 else 1.0
		popups.append({
			"pos": pop_origin,
			"tilt": -0.08,
			"text": "+%d!" % gained,
			"color": Color(1.0, 0.86, 0.24),
			"size": 24 if is_max else 22,
			"life": 1.2,
			"max_life": 1.2
		})
	else:
		popups.append({
			"pos": pop_origin,
			"tilt": 0.06,
			"text": "MISS",
			"color": Color(0.85, 0.88, 0.94),
			"size": 14,
			"life": 0.75,
			"max_life": 0.75
		})

	if is_max and gained > 0:
		dome_flash = 2.6
		shake_amount = 13.0
	elif is_overdrive or gained >= 150:
		dome_flash = 2.2
		shake_amount = 9.5

func _update_status_text(gained: int) -> void:
	if pulls_left > 0:
		menu_button.visible = false
		status_label.text = "+%d" % gained if gained > 0 else "MISS"
		if values[0] == "11" and values[1] == "11" and values[2] == "11":
			led_label.text = "TRIPLE 11 +%d!" % gained
		elif values[0] == values[1] and values[1] == values[2]:
			led_label.text = "TRIPLE %s +%d!" % [values[0], gained]
		elif gained > 0:
			led_label.text = "WIN +%d!" % gained
		else:
			led_label.text = "READY TO SPIN"
	else:
		menu_button.visible = true
		status_label.text = "PRESS [R] TO RESTART"
		led_label.text = "FINAL SCORE %d" % score

func _clear_holds() -> void:
	held = [false, false, false]
	var buttons := _hold_buttons()
	var reels := _reels()
	for i in range(3):
		buttons[i].set_pressed_no_signal(false)
		reels[i].set_held(false)

func _payout() -> int:
	if values[0] == "11" and values[1] == "11" and values[2] == "11":
		return 1100
	if values[0] == values[1] and values[1] == values[2]:
		return 300 if values[0] == "OVR" else 150
	if values.has("11") and values.has("OVR"):
		return 110
	return 25 if values.has("7") else 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_ESCAPE:
			_return_to_menu()
		elif key_ev.keycode == KEY_R and pulls_left <= 0 and not spinning:
			_reset()

func _reset() -> void:
	score = 0
	pulls_left = max_pulls
	power = 0.0
	last_tick_step = 0
	power_bar.value = 0.0
	values = ["7", "7", "7"]
	_clear_holds()
	for r in _reels():
		r.set_spinning(false)
		r.set_symbol("7")
	menu_button.visible = false
	status_label.text = "HOLD G"
	led_label.text = "READY TO SPIN"
	_update_displays()

func _update_displays() -> void:
	score_label.text = "SCORE %d" % score
	pulls_label.text = "PULLS %d" % pulls_left

func _draw_bulbs() -> void:
	var frame_rect := Rect2(Vector2.ZERO, marquee_bulbs.size)
	var bulb_idx := 0
	var step := 26.0
	var x := 14.0
	while x < frame_rect.size.x - 10.0:
		_draw_bulb(Vector2(x, 0.0), bulb_idx)
		bulb_idx += 1
		_draw_bulb(Vector2(x, frame_rect.size.y), bulb_idx)
		bulb_idx += 1
		x += step
	var y := 24.0
	while y < frame_rect.size.y - 16.0:
		_draw_bulb(Vector2(0.0, y), bulb_idx)
		bulb_idx += 1
		_draw_bulb(Vector2(frame_rect.size.x, y), bulb_idx)
		bulb_idx += 1
		y += step

func _draw_bulb(pos: Vector2, idx: int) -> void:
	var win_flash := dome_flash > 0.0 and int(dome_flash * 16.0) % 2 == 0
	var chase_on := (spinning or dome_flash > 0.0) and ((idx - int(bulb_phase)) % 4 == 0)
	var idle_on := not spinning and dome_flash <= 0.0 and ((idx + int(bulb_phase)) % 3 == 0)
	var on := win_flash or chase_on or idle_on
	marquee_bulbs.draw_rect(Rect2(pos.x - 3.5, pos.y - 3.5, 7.0, 7.0), Color(0.0, 0.0, 0.0))
	marquee_bulbs.draw_rect(Rect2(pos.x - 2.0, pos.y - 2.0, 4.0, 4.0), Color(1.0, 0.88, 0.30) if on else Color(0.32, 0.26, 0.16))

func _draw_popups() -> void:
	var font := score_label.get_theme_font("font")
	for p in popups:
		var alpha := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pos := p["pos"] as Vector2
		var tilt := float(p["tilt"])
		var txt := String(p["text"])
		var col := p["color"] as Color
		var fsize := int(p["size"])
		popup_layer.draw_set_transform(pos, tilt, Vector2.ONE)
		popup_layer.draw_string(font, Vector2(-110.0 + 4.0, 4.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 220.0, fsize, Color(0.0, 0.0, 0.0, alpha))
		popup_layer.draw_string(font, Vector2(-110.0, 0.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 220.0, fsize, Color(col.r, col.g, col.b, alpha))
		popup_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _reels() -> Array[ReelScript]:
	return [reel_1, reel_2, reel_3]

func _hold_buttons() -> Array[Button]:
	return [hold_1, hold_2, hold_3]
