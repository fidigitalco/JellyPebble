class_name PebbleArt
extends Node2D
## Glossy jelly pebble drawing. Three layers, each drawn once and cached by the
## renderer; per-frame work is only transform updates:
##  - base:  shadow, rim shading, body, inner glow (rotation-invariant)
##  - motif: rim dots that spin with the physics body, so rolling reads
##  - number: the pebble's value (2 ... 1024), always upright
##  - gloss: specular highlights, always lit from the top-left

var level := 1:
	set(v):
		level = v
		_refresh()
var radius := 20.0:
	set(v):
		radius = v
		_refresh()

## Optional color override (shop previews). Empty = active skin.
var palette: Array[Color] = []:
	set(v):
		palette = v
		_refresh()

var _base: _Layer
var _motif: _Layer
var _number: _Layer
var _gloss: _Layer


class _Layer extends Node2D:
	var art: PebbleArt
	var kind := 0

	func _draw() -> void:
		art._draw_layer(self, kind)


func _init() -> void:
	_base = _make_layer(0)
	_motif = _make_layer(1)
	_number = _make_layer(3)
	_gloss = _make_layer(2)


func setup(p_level: int, p_radius: float = -1.0) -> PebbleArt:
	level = p_level
	radius = p_radius if p_radius > 0.0 else PebbleDefs.radius(p_level)
	return self


## Rotation of the emblem only (the body is round, the light stays fixed).
func set_spin(angle: float) -> void:
	_motif.rotation = angle


func _make_layer(kind: int) -> _Layer:
	var l := _Layer.new()
	l.art = self
	l.kind = kind
	add_child(l)
	return l


func _refresh() -> void:
	if _base:
		_base.queue_redraw()
		_motif.queue_redraw()
		_number.queue_redraw()
		_gloss.queue_redraw()


func _draw_layer(c: CanvasItem, kind: int) -> void:
	match kind:
		0: _draw_base(c)
		1: _draw_motif(c)
		2: _draw_gloss(c)
		3: _draw_number(c)


func _color() -> Color:
	if palette.size() == PebbleDefs.MAX_LEVEL:
		return palette[clampi(level, 1, PebbleDefs.MAX_LEVEL) - 1]
	return PebbleDefs.color(level)


func _draw_base(c: CanvasItem) -> void:
	var col := _color()
	var r := radius
	# soft contact shadow
	c.draw_circle(Vector2(0, r * 0.12), r * 1.02, Color(0.2, 0.12, 0.3, 0.14), true, -1.0, true)
	# dark rim gives the volume
	c.draw_circle(Vector2.ZERO, r, col.darkened(0.30), true, -1.0, true)
	# body, nudged up so the rim reads thicker at the bottom
	c.draw_circle(Vector2(0, -r * 0.05), r * 0.93, col, true, -1.0, true)
	# inner glow (jelly translucency)
	c.draw_circle(Vector2(0, -r * 0.20), r * 0.66, Color(col.lightened(0.20), 0.55), true, -1.0, true)
	# subsurface bounce light along the bottom
	c.draw_arc(Vector2(0, -r * 0.02), r * 0.80, deg_to_rad(35), deg_to_rad(145), 24,
		Color(col.lightened(0.42), 0.45), maxf(r * 0.08, 1.5), true)


func _draw_motif(c: CanvasItem) -> void:
	var r := radius
	var ink := Color(1, 1, 1, 0.38)
	if level == PebbleDefs.MAX_LEVEL:
		ink = Color(1.0, 0.83, 0.43, 0.95)
	# Two small dots near the rim: they turn with the body, so a rolling pebble looks like it rolls.
	var dot := maxf(r * 0.07, 1.6)
	for i in 2:
		c.draw_circle(Vector2.from_angle(PI * i + PI / 4) * r * 0.74, dot, ink, true, -1.0, true)
	if level == PebbleDefs.MAX_LEVEL:
		c.draw_arc(Vector2.ZERO, r * 0.86, 0, TAU, 64, Color(ink, 0.5), r * 0.03, true)


## The value, sized to fit inside the body, with a soft outline in the pebble's own dark tone.
func _draw_number(c: CanvasItem) -> void:
	var r := radius
	var text := str(PebbleDefs.value(level))
	var font := UiKit.font()
	var digits := text.length()
	var size := int(minf(r * 0.95, r * 1.5 / (0.62 * float(digits))))
	size = maxi(size, 10)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(-w / 2.0, (font.get_ascent(size) - font.get_descent(size)) / 2.0 - r * 0.02)
	var col := _color()
	var fill := Color(1, 1, 1, 0.97)
	if level == PebbleDefs.MAX_LEVEL:
		fill = Color(1.0, 0.86, 0.48)
	var outline := maxi(int(size * 0.16), 2)
	c.draw_string_outline(font, pos + Vector2(0, size * 0.05), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline,
		Color(col.darkened(0.55), 0.35))
	c.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, col.darkened(0.38))
	c.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)


func _draw_star(c: CanvasItem, outer: float, inner: float, points: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var rad := outer if i % 2 == 0 else inner
		pts.append(Vector2.from_angle(-PI / 2 + PI * i / points) * rad)
	c.draw_colored_polygon(pts, col)


func _draw_gloss(c: CanvasItem) -> void:
	var r := radius
	# main soft highlight (ellipse via transform)
	c.draw_set_transform(Vector2(-r * 0.30, -r * 0.42), -0.55, Vector2(1.0, 0.58))
	c.draw_circle(Vector2.ZERO, r * 0.38, Color(1, 1, 1, 0.42), true, -1.0, true)
	c.draw_circle(Vector2.ZERO, r * 0.24, Color(1, 1, 1, 0.38), true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# sharp specular dot
	c.draw_circle(Vector2(r * 0.12, -r * 0.62), maxf(r * 0.07, 1.5), Color(1, 1, 1, 0.85), true, -1.0, true)
	# faint rim light bottom-right
	c.draw_arc(Vector2.ZERO, r * 0.94, deg_to_rad(-10), deg_to_rad(50), 16,
		Color(1, 1, 1, 0.22), maxf(r * 0.05, 1.0), true)
