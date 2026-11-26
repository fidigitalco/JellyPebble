class_name ContainerView
extends Node2D
## Draws the glass jar. Back layer sits behind pebbles, front layer (lip and
## walls highlight) is drawn above them for a pseudo-3D look.

var inner := Rect2(60, 330, 600, 820)
var wall := 16.0
var front := false


func _draw() -> void:
	if front:
		_draw_front()
	else:
		_draw_back()


func _draw_back() -> void:
	var outer := inner.grow_individual(wall, 40.0, wall, wall)

	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0)
	shadow.shadow_color = Color(0.36, 0.22, 0.42, 0.16)
	shadow.shadow_size = 28
	shadow.shadow_offset = Vector2(0, 14)
	shadow.set_corner_radius_all(44)
	draw_style_box(shadow, outer)

	var theme := Cosmetics.jar()
	var body := StyleBoxFlat.new()
	body.bg_color = theme["outer"]
	body.set_corner_radius_all(44)
	body.corner_detail = 12
	body.anti_aliasing = true
	draw_style_box(body, outer)

	var glass := StyleBoxFlat.new()
	glass.bg_color = theme["inner"]
	glass.set_corner_radius_all(30)
	glass.corner_radius_top_left = 6
	glass.corner_radius_top_right = 6
	glass.corner_detail = 10
	glass.anti_aliasing = true
	draw_style_box(glass, inner)

	# faint horizontal grid gives depth without clutter
	var y := inner.end.y - 120.0
	while y > inner.position.y + 60.0:
		draw_line(Vector2(inner.position.x + 24, y), Vector2(inner.end.x - 24, y), theme["grid"], 2.0, true)
		y -= 120.0


func _draw_front() -> void:
	var left := Rect2(inner.position.x - wall, inner.position.y - 40.0, wall, inner.size.y + 40.0)
	var right := Rect2(inner.end.x, inner.position.y - 40.0, wall, inner.size.y + 40.0)
	var cap: Color = Cosmetics.jar()["cap"]
	var hl := Color(1, 1, 1, 0.75)
	# glossy vertical streaks on the walls
	draw_line(left.position + Vector2(wall * 0.5, 20), Vector2(left.position.x + wall * 0.5, left.end.y - 60), hl, 3.0, true)
	draw_line(right.position + Vector2(wall * 0.5, 20), Vector2(right.position.x + wall * 0.5, right.end.y - 60), Color(1, 1, 1, 0.45), 3.0, true)
	# rounded lip caps
	draw_circle(Vector2(left.position.x + wall * 0.5, left.position.y), wall * 0.62, cap, true, -1.0, true)
	draw_circle(Vector2(right.position.x + wall * 0.5, right.position.y), wall * 0.62, cap, true, -1.0, true)
	draw_circle(Vector2(left.position.x + wall * 0.4, left.position.y - 2), wall * 0.25, Color(1, 1, 1, 0.9), true, -1.0, true)
	draw_circle(Vector2(right.position.x + wall * 0.4, right.position.y - 2), wall * 0.25, Color(1, 1, 1, 0.9), true, -1.0, true)
