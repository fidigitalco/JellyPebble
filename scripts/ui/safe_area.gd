class_name SafeArea
extends RefCounted
## Converts the OS safe area (screen pixels) into viewport units.


## Returns Vector4(left, top, right, bottom) margins in viewport coordinates.
static func margins(vp: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return Vector4.ZERO
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var vis := vp.get_visible_rect().size
	var k := vis.x / win.x
	return Vector4(
		maxf(safe.position.x, 0.0) * k,
		maxf(safe.position.y, 0.0) * k,
		maxf(win.x - safe.end.x, 0.0) * k,
		maxf(win.y - safe.end.y, 0.0) * k)
