class_name Backdrop
extends Control
## Full-screen soft gradient with a few oversized faint pebble blobs.
## Colors come from the selected background cosmetic.

var blobs := [[0.08, 0.10, 0.22, 1], [0.95, 0.30, 0.18, 6], [0.05, 0.78, 0.20, 5], [0.92, 0.92, 0.26, 8]]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Progress.cosmetics_changed.connect(queue_redraw)


func _draw() -> void:
	var bg := Cosmetics.background()
	var top: Color = bg.get("top", Palette.CREAM)
	var bottom: Color = bg.get("bottom", Palette.CREAM_DEEP)
	var r := Rect2(Vector2.ZERO, size)
	draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	for b in blobs:
		draw_circle(Vector2(size.x * b[0], size.y * b[1]), size.x * b[2], Color(PebbleDefs.color(b[3]), 0.07), true, -1.0, true)
