class_name UiKit
extends RefCounted
## Small UI factory so every screen shares the same rounded, soft look.

static var _font: Font


## Bundled Nunito (SIL OFL, assets/fonts/Nunito-OFL.txt) at weight 800 covers
## Latin incl. Azerbaijani/Turkish letters and Cyrillic, so every language looks
## the same on every device. Symbols it lacks (▶ ★ ✓) fall back to the system font.
static func font() -> Font:
	if _font == null:
		var symbols := SystemFont.new()
		symbols.font_names = PackedStringArray(["SF Pro", "Apple Symbols", "Noto Sans Symbols 2", "Roboto", "sans-serif"])
		var base: FontFile = load("res://assets/fonts/Nunito.ttf")
		var fv := FontVariation.new()
		fv.base_font = base
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		fv.fallbacks = [symbols]
		_font = fv
	return _font


static func label(text: String, size: int, color: Color = Palette.INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func card_style(bg: Color = Palette.CARD, corner: int = 36) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(corner)
	sb.corner_detail = 10
	sb.anti_aliasing = true
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 32
	sb.content_margin_bottom = 32
	return sb


static func _button_style(bg: Color, edge: Color, pressed: bool, corner: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(corner)
	sb.corner_detail = 10
	sb.anti_aliasing = true
	# thick bottom border = pseudo-3D "key" look; pressed sinks it
	sb.border_color = edge
	sb.border_width_bottom = 2 if pressed else 8
	sb.content_margin_top = 14 + (6 if pressed else 0)
	sb.content_margin_bottom = 14
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.shadow_color = Color(edge, 0.25)
	sb.shadow_size = 2 if pressed else 10
	sb.shadow_offset = Vector2(0, 2 if pressed else 6)
	return sb


static func button(text: String, bg: Color = Palette.PRIMARY, edge: Color = Palette.PRIMARY_DARK,
		font_size: int = 36, min_size := Vector2(0, 96), corner: int = 32) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", font_size)
	var fg := Color.WHITE if bg.get_luminance() < 0.75 else Palette.INK
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg if bg.get_luminance() >= 0.75 else Palette.INK, 0.55))
	var normal := _button_style(bg, edge, false, corner)
	var hover := _button_style(bg.lightened(0.06), edge, false, corner)
	var pressed := _button_style(bg.darkened(0.04), edge, true, corner)
	var disabled := _button_style(bg.lerp(Color(0.85, 0.85, 0.88), 0.7), edge.lerp(Color(0.7, 0.7, 0.75), 0.7), false, corner)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pivot_offset = min_size / 2.0
	b.button_down.connect(func() -> void:
		Feedback.haptic(8)
		Audio.play("click", 0.05))
	return b


## Round icon button; the glyph is drawn by a child so it sits above the stylebox.
static func icon_button(icon: String, bg: Color = Palette.CARD, edge: Color = Color("#ead9d6"), size: int = 92) -> Button:
	var b := button("", bg, edge, 30, Vector2(size, size), size / 2)
	var glyph := IconGlyph.new()
	glyph.icon = icon
	glyph.color = Palette.INK
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(glyph)
	b.button_down.connect(func() -> void: glyph.position.y = 3)
	b.button_up.connect(func() -> void: glyph.position.y = 0)
	return b


class IconGlyph extends Control:
	var icon := "pause"
	var color := Palette.INK

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, -3)
		var u := minf(size.x, size.y) * 0.16
		match icon:
			"pause":
				draw_rect(Rect2(c + Vector2(-u * 1.1, -u * 1.3), Vector2(u * 0.75, u * 2.6)), color)
				draw_rect(Rect2(c + Vector2(u * 0.35, -u * 1.3), Vector2(u * 0.75, u * 2.6)), color)
			"play":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-u * 0.9, -u * 1.3), c + Vector2(u * 1.3, 0), c + Vector2(-u * 0.9, u * 1.3)]), color)
			"gear":
				for i in 8:
					var a := TAU * i / 8.0
					draw_set_transform(c + Vector2.from_angle(a) * u * 1.25, a, Vector2.ONE)
					draw_rect(Rect2(-u * 0.35, -u * 0.32, u * 0.7, u * 0.64), color)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				draw_circle(c, u * 1.25, color, true, -1.0, true)
				draw_circle(c, u * 0.5, Palette.CARD, true, -1.0, true)
			"back":
				draw_polyline(PackedVector2Array([c + Vector2(u * 0.5, -u * 1.2), c + Vector2(-u * 0.7, 0), c + Vector2(u * 0.5, u * 1.2)]),
					color, u * 0.5, true)
			"lock":
				draw_arc(c + Vector2(0, -u * 0.4), u * 0.7, PI, TAU, 16, color, u * 0.32, true)
				draw_rect(Rect2(c + Vector2(-u, -u * 0.4), Vector2(u * 2.0, u * 1.6)), color)
			"check":
				draw_polyline(PackedVector2Array([c + Vector2(-u * 1.0, 0), c + Vector2(-u * 0.25, u * 0.8), c + Vector2(u * 1.1, -u * 0.8)]),
					color, u * 0.45, true)
			"coin":
				draw_circle(c, u * 1.5, Palette.GOLD.darkened(0.18), true, -1.0, true)
				draw_circle(c + Vector2(0, -u * 0.12), u * 1.3, Palette.GOLD, true, -1.0, true)
				draw_arc(c + Vector2(0, -u * 0.12), u * 0.8, 0, TAU, 24, Color(1, 1, 1, 0.55), u * 0.22, true)
				draw_circle(c + Vector2(-u * 0.55, -u * 0.7), u * 0.25, Color(1, 1, 1, 0.8), true, -1.0, true)
			"gift":
				draw_rect(Rect2(c + Vector2(-u * 1.3, -u * 0.3), Vector2(u * 2.6, u * 1.7)), color)
				draw_rect(Rect2(c + Vector2(-u * 1.5, -u * 0.9), Vector2(u * 3.0, u * 0.7)), color.lightened(0.15))
				draw_rect(Rect2(c + Vector2(-u * 0.22, -u * 0.9), Vector2(u * 0.44, u * 2.3)), Palette.CARD)
				draw_circle(c + Vector2(-u * 0.5, -u * 1.2), u * 0.42, color, true, -1.0, true)
				draw_circle(c + Vector2(u * 0.5, -u * 1.2), u * 0.42, color, true, -1.0, true)
			"trophy":
				draw_arc(c + Vector2(0, -u * 0.6), u * 1.0, 0, PI, 20, color, u * 0.9, true)
				draw_rect(Rect2(c + Vector2(-u * 1.45, -u * 1.3), Vector2(u * 2.9, u * 0.7)), color)
				draw_arc(c + Vector2(-u * 1.3, -u * 0.6), u * 0.45, PI * 0.5, PI * 1.5, 12, color, u * 0.25, true)
				draw_arc(c + Vector2(u * 1.3, -u * 0.6), u * 0.45, -PI * 0.5, PI * 0.5, 12, color, u * 0.25, true)
				draw_rect(Rect2(c + Vector2(-u * 0.2, u * 0.3), Vector2(u * 0.4, u * 0.7)), color)
				draw_rect(Rect2(c + Vector2(-u * 0.8, u * 0.9), Vector2(u * 1.6, u * 0.45)), color)
			"bag":
				draw_arc(c + Vector2(0, -u * 0.6), u * 0.65, PI, TAU, 16, color, u * 0.3, true)
				var bag := StyleBoxFlat.new()
				bag.bg_color = color
				bag.set_corner_radius_all(int(u * 0.5))
				bag.anti_aliasing = true
				draw_style_box(bag, Rect2(c + Vector2(-u * 1.3, -u * 0.6), Vector2(u * 2.6, u * 2.0)))
			"hammer":
				draw_set_transform(c, -0.6, Vector2.ONE)
				draw_rect(Rect2(-u * 0.22, -u * 0.4, u * 0.44, u * 2.0), color.darkened(0.15))
				var head := StyleBoxFlat.new()
				head.bg_color = color
				head.set_corner_radius_all(int(u * 0.3))
				head.anti_aliasing = true
				draw_style_box(head, Rect2(-u * 1.2, -u * 1.35, u * 2.4, u * 1.0))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"shuffle":
				for k in 2:
					var y0 := -u * 0.75 if k == 0 else u * 0.75
					draw_line(c + Vector2(-u * 1.3, y0), c + Vector2(u * 0.6, -y0), color, u * 0.38, true)
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(u * 1.45, -y0), c + Vector2(u * 0.55, -y0 - u * 0.6), c + Vector2(u * 0.55, -y0 + u * 0.6)]), color)
			"upgrade":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -u * 1.5), c + Vector2(u * 1.3, -u * 0.1), c + Vector2(-u * 1.3, -u * 0.1)]), color)
				draw_rect(Rect2(c + Vector2(-u * 0.5, -u * 0.2), Vector2(u * 1.0, u * 1.5)), color)
			"close":
				draw_line(c + Vector2(-u, -u), c + Vector2(u, u), color, u * 0.45, true)
				draw_line(c + Vector2(-u, u), c + Vector2(u, -u), color, u * 0.45, true)
			"hand":
				# pointing finger: fingertip circle, finger body, palm
				var sk := StyleBoxFlat.new()
				sk.bg_color = Color.WHITE
				sk.set_corner_radius_all(int(u * 0.6))
				sk.border_color = color
				sk.set_border_width_all(int(maxf(u * 0.22, 2)))
				sk.anti_aliasing = true
				draw_style_box(sk, Rect2(c + Vector2(-u * 0.55, -u * 2.2), Vector2(u * 1.1, u * 2.6)))
				draw_style_box(sk, Rect2(c + Vector2(-u * 1.4, -u * 0.2), Vector2(u * 2.9, u * 2.1)))
				draw_circle(c + Vector2(0, -u * 2.6), u * 0.5, Color(Palette.PRIMARY, 0.55), true, -1.0, true)
			"restart":
				draw_arc(c, u * 1.25, deg_to_rad(-60), deg_to_rad(250), 24, color, u * 0.5, true)
				var tip := c + Vector2.from_angle(deg_to_rad(-60)) * u * 1.25
				draw_colored_polygon(PackedVector2Array([
					tip + Vector2(-u * 0.9, -u * 0.2), tip + Vector2(u * 0.5, -u * 0.6), tip + Vector2(u * 0.1, u * 0.8)]), color)


## Button whose content is arbitrary child controls (labels, art). The content
## sinks with the button when pressed.
static func content_button(bg: Color, edge: Color, min_size: Vector2, corner: int = 32) -> Array:
	var b := button("", bg, edge, 30, min_size, corner)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	b.button_down.connect(func() -> void: box.position.y = 5)
	b.button_up.connect(func() -> void: box.position.y = 0)
	return [b, box]


## ON/OFF pill toggle. Calls on_change(bool) when flipped.
static func toggle(value: bool, on_change: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = value
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(132, 64)
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", 26)
	var paint := func(on: bool) -> void:
		b.text = "ON" if on else "OFF"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.MINT if on else Color("#e6dcdc")
		sb.set_corner_radius_all(32)
		sb.anti_aliasing = true
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		var fg := Color.WHITE if on else Palette.INK_SOFT
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(st, fg)
	paint.call(value)
	b.toggled.connect(func(on: bool) -> void:
		paint.call(on)
		Feedback.haptic(8)
		on_change.call(on))
	return b
