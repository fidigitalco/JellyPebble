class_name Effects
extends RefCounted
## Lightweight, self-freeing visual effects (no textures, no particle servers).


class MergeBurst extends Node2D:
	var color := Color.WHITE
	var radius := 30.0
	var life := 0.0
	var duration := 0.55
	var drops: Array = []
	var style := "splash"

	func _init(p_color: Color, p_radius: float, seed_value: int) -> void:
		color = p_color
		radius = p_radius
		style = Cosmetics.fx_style()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var n := 9 + int(p_radius / 20.0)
		for i in n:
			var ang := TAU * i / n + rng.randf_range(-0.25, 0.25)
			drops.append({
				"dir": Vector2.from_angle(ang),
				"speed": rng.randf_range(0.9, 1.6) * (140.0 + p_radius * 1.5),
				"size": rng.randf_range(0.10, 0.18) * clampf(p_radius, 22.0, 90.0),
			})

	func _process(delta: float) -> void:
		life += delta
		if life >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := life / duration
		var e := 1.0 - pow(1.0 - t, 3.0)
		# expanding ring
		draw_arc(Vector2.ZERO, radius * (0.9 + 0.7 * e), 0, TAU, 48,
			Color(color.lightened(0.3), 0.55 * (1.0 - t)), maxf(radius * 0.12 * (1.0 - t), 1.0), true)
		for d in drops:
			var p: Vector2 = d["dir"] * d["speed"] * e * 0.45 + Vector2(0, 140.0 * t * t)
			var s: float = d["size"] * (1.0 - t * 0.7)
			match style:
				"stars":
					var pts := PackedVector2Array()
					for k in 10:
						var rr := s * (1.5 if k % 2 == 0 else 0.65)
						pts.append(p + Vector2.from_angle(-PI / 2 + PI * k / 5.0 + t * 4.0) * rr)
					draw_colored_polygon(pts, Color(color.lightened(0.15), 1.0 - t))
				"petals":
					draw_set_transform(p, (d["dir"] as Vector2).angle() + t * 3.0, Vector2(1.0, 0.5))
					draw_circle(Vector2.ZERO, s * 1.3, Color(color.lightened(0.25), 1.0 - t), true, -1.0, true)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				_:
					draw_circle(p, s, Color(color, 1.0 - t), true, -1.0, true)
					draw_circle(p - Vector2(s, s) * 0.3, s * 0.35, Color(1, 1, 1, 0.7 * (1.0 - t)), true, -1.0, true)


static func spawn_burst(parent: Node, pos: Vector2, color: Color, radius: float, seed_value: int) -> void:
	var b := MergeBurst.new(color, radius, seed_value)
	b.position = pos
	b.z_index = 4
	parent.add_child(b)


static func spawn_popup(parent: Node, pos: Vector2, text: String, color: Color, font_size: int = 34) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiKit.font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 60)
	l.position = pos - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.z_index = 6
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.scale = Vector2(0.4, 0.4)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y - 70.0, 0.8).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tw.tween_callback(l.queue_free)
