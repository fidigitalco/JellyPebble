class_name DangerLine
extends Node2D
## Dashed line near the jar top. Calm by default; pulses only while the board
## is actually in danger (no constant flashing).

var x_from := 60.0
var x_to := 660.0
var intensity := 0.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if absf(v - intensity) > 0.01 or (v == 0.0 and intensity != 0.0):
			intensity = v
			queue_redraw()

var _t := 0.0


func _process(delta: float) -> void:
	if intensity > 0.0:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 10.0) if intensity > 0.0 else 0.0
	var a := lerpf(0.35, 0.95, intensity * (0.6 + 0.4 * pulse))
	var col := Color(Palette.DANGER, a)
	var w := lerpf(3.0, 5.0, intensity)
	draw_dashed_line(Vector2(x_from + 10, 0), Vector2(x_to - 10, 0), col, w, 16.0, true, true)
	if intensity > 0.0:
		var glow := Color(Palette.DANGER, 0.10 * intensity * (0.5 + pulse * 0.5))
		draw_rect(Rect2(x_from, -14, x_to - x_from, 28), glow)
