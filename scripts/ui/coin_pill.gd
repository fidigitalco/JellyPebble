class_name CoinPill
extends PanelContainer
## Coin icon + amount. With live = true it tracks the wallet balance.

var live := true
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.9)
	sb.set_corner_radius_all(30)
	sb.anti_aliasing = true
	sb.content_margin_left = 8
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var icon := UiKit.IconGlyph.new()
	icon.icon = "coin"
	icon.custom_minimum_size = Vector2(52, 52)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	_label = UiKit.label("0", 30, Palette.INK)
	row.add_child(_label)


func _ready() -> void:
	if live:
		set_text(str(Progress.coins()))
		Progress.coins_changed.connect(func(total: int) -> void:
			set_text(str(total))
			pivot_offset = size / 2.0
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.08)
			tw.tween_property(self, "scale", Vector2.ONE, 0.15))


func set_text(t: String) -> void:
	_label.text = t
