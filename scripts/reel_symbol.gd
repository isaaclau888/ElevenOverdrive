extends Control
class_name ReelSymbol

@export var reel_index := 0

var symbol := "7"
var spinning := false
var held := false
var time_acc := 0.0
var bounce_t := 0.0
var bounce_delay := 0.0

func set_symbol(sym: String) -> void:
	symbol = sym
	queue_redraw()
	
func set_spinning(is_spinning: bool) -> void:
	spinning = is_spinning
	queue_redraw()
	
func set_held(is_held: bool) -> void:
	held = is_held
	queue_redraw()
	
func trigger_bounce(delay: float = 0.0) -> void:
	if delay > 0.0:
		bounce_delay = delay
	else:
		bounce_t = 1.0

func _process(delta: float) -> void:
	time_acc += delta
	if bounce_delay > 0.0:
		bounce_delay = maxf(0.0, bounce_delay - delta)
		if bounce_delay <= 0.0:
			bounce_t = 1.0
	elif bounce_t > 0.0:
		bounce_t = maxf(0.0, bounce_t - delta * 2.5)
	queue_redraw()
	
func _draw() -> void:
	var r_rect := Rect2(Vector2.ZERO, size)
	draw_rect(r_rect, Color(0.97, 0.95, 0.88))
	draw_rect(Rect2(0.0, 0.0, size.x, 12.0), Color(0.08, 0.08, 0.12, 0.28))
	draw_rect(Rect2(0.0, size.y - 12.0, size.x, 12.0), Color(0.08, 0.08, 0.12, 0.28))
	draw_rect(r_rect, Color(1.0, 0.52, 0.20) if held else Color(0.06, 0.06, 0.09), false, 3.0 if held else 2.5)
	
	if spinning:
		for k in range(4):
			var sx := 12.0 + float(k) * ((size.x - 24.0) / 3.0)
			draw_line(Vector2(sx, 8.0), Vector2(sx, size.y - 8.0), Color(0.20, 0.22, 0.30, 0.28), 3.0)
	
	var wobble := sin(time_acc * 2.8 + float(reel_index) * 1.3) * 0.045
	var bounce_y := -sin(bounce_t * PI) * 14.0 if bounce_t > 0.0 else sin(time_acc * 2.4 + float(reel_index)) * 1.8
	var sc := 1.0 + sin(bounce_t * PI) * 0.16 if bounce_t > 0.0 else 1.0
	var font := get_theme_font("font")
	var c := size * 0.5 + Vector2(0.0, bounce_y)
	
	draw_set_transform(c, wobble, Vector2(sc, sc))
	match symbol:
		"7":
			draw_string(font, Vector2(-size.x * 0.5 + 4.0, 20.0), "7", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Color(0.0, 0.0, 0.0))
			var gold := Color(1.0, 0.82, 0.22)
			draw_string(font, Vector2(-size.x * 0.5 - 2.0, 16.0), "7", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, gold)
			draw_string(font, Vector2(-size.x * 0.5 + 2.0, 16.0), "7", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, gold)
			draw_string(font, Vector2(-size.x * 0.5, 14.0), "7", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, gold)
			draw_string(font, Vector2(-size.x * 0.5, 18.0), "7", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, gold)			
			draw_string(font, Vector2(-size.x * 0.5, 16.0), "7", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Color(0.90, 0.12, 0.16))
		"11":
			var badge := Rect2(-31.0, -21.0, 62.0, 42.0)
			draw_rect(Rect2(badge.position + Vector2(4.0, 4.0), badge.size), Color(0.0, 0.0, 0.0))
			draw_rect(badge, Color(0.14, 0.44, 0.94))	
			draw_rect(badge, Color(0.0, 0.0, 0.0), false, 3.0)
			draw_rect(badge.grow(-3.0), Color(1.0, 0.84, 0.25), false, 2.0)
			draw_string(font, Vector2(-31.0, 10.0), "11", HORIZONTAL_ALIGNMENT_CENTER, 62.0, 22, Color(1.0, 0.92, 0.35))
		"BAR":
			var badge := Rect2(-32.0, -16.0, 64.0, 32.0)
			draw_rect(Rect2(badge.position + Vector2(4.0, 4.0), badge.size), Color(0.0, 0.0, 0.0))
			draw_rect(badge, Color(0.12, 0.14, 0.22))
			draw_rect(badge, Color(0.0, 0.0, 0.0), false, 3.0)
			draw_rect(Rect2(-27.0, -11.0, 54.0, 4.0), Color(0.92, 0.22, 0.24))
			draw_string(font, Vector2(-32.0, 9.0), "BAR", HORIZONTAL_ALIGNMENT_CENTER, 64.0, 14, Color(1.0, 1.0, 1.0))
		"OVR":
			draw_circle(Vector2(-9.0, 10.0) + Vector2(3.0, 3.0), 10.0, Color(0.0, 0.0, 0.0))
			draw_circle(Vector2(10.0, 12.0) + Vector2(3.0, 3.0), 10.0, Color(0.0, 0.0, 0.0))
			draw_circle(Vector2(-9.0, 10.0), 10.0, Color(0.90, 0.14, 0.20))
			draw_circle(Vector2(10.0, 12.0), 10.0, Color(0.90, 0.14, 0.20))
			draw_circle(Vector2(-9.0, 10.0), 10.0, Color(0.0, 0.0, 0.0), false, 2.5)
			draw_circle(Vector2(10.0, 12.0), 10.0, Color(0.0, 0.0, 0.0), false, 2.5)
			draw_rect(Rect2(-13.0, 5.0, 4.0, 4.0), Color(1.0, 0.82, 0.82))
			draw_rect(Rect2(6.0, 7.0, 4.0, 4.0), Color(1.0, 0.82, 0.82))
			draw_line(Vector2(-9.0, 1.0), Vector2(0.0, -17.0), Color(0.16, 0.68, 0.30), 3.5)
			draw_line(Vector2(10.0, 3.0), Vector2(0.0, -17.0), Color(0.16, 0.68, 0.30), 3.5)
			draw_string(font, Vector2(-size.x * 0.5, -13.0), "OVR", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0.10, 0.45, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
