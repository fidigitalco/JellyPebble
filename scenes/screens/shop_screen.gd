class_name ShopScreen
extends Control
## Cosmetics and boosters for coins. Cosmetics are visual only.

signal back_pressed

const TABS := ["skin", "jar", "bg", "fx", "boosters"]

var _tab := "skin"
var _tab_buttons := {}
var _grid: GridContainer


class Preview extends Control:
	var item_id := ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var it := Cosmetics.item(item_id)
		if it.get("cat") == "skin":
			var pal := Cosmetics.palette_of(item_id)
			var specs := [[1, Vector2(-70, 40)], [4, Vector2(-14, 30)], [7, Vector2(62, 22)]]
			for sp in specs:
				var a := PebbleArt.new().setup(sp[0])
				a.palette = pal
				a.scale = Vector2.ONE * (34.0 / PebbleDefs.radius(sp[0])) * (0.8 + sp[0] * 0.06)
				a.set_meta("off", sp[1])
				add_child(a)
			resized.connect(_place)

	func _place() -> void:
		for a in get_children():
			a.position = size / 2.0 + Vector2(0, -10) + (a.get_meta("off") as Vector2) * Vector2(1, 0.5)

	func _draw() -> void:
		var it := Cosmetics.item(item_id)
		var r := Rect2(Vector2(16, 8), size - Vector2(32, 16))
		match it.get("cat", ""):
			"jar":
				var outer := StyleBoxFlat.new()
				outer.bg_color = it["outer"]
				outer.set_corner_radius_all(22)
				outer.anti_aliasing = true
				outer.shadow_color = Palette.SHADOW
				outer.shadow_size = 6
				draw_style_box(outer, r.grow_individual(-30, 0, -30, 0))
				var inner := StyleBoxFlat.new()
				inner.bg_color = it["inner"]
				inner.set_corner_radius_all(16)
				inner.anti_aliasing = true
				draw_style_box(inner, r.grow_individual(-40, -14, -40, -10))
				draw_circle(Vector2(r.get_center().x - 20, r.end.y - 34), 22, PebbleDefs.color(5), true, -1.0, true)
				draw_circle(Vector2(r.get_center().x + 26, r.end.y - 30), 16, PebbleDefs.color(2), true, -1.0, true)
			"bg":
				var top: Color = it["top"]
				var bottom: Color = it["bottom"]
				draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
					PackedColorArray([top, top, bottom, bottom]))
				draw_circle(r.position + r.size * Vector2(0.25, 0.3), r.size.x * 0.18, Color(PebbleDefs.color(1), 0.12), true, -1.0, true)
				draw_circle(r.position + r.size * Vector2(0.8, 0.75), r.size.x * 0.22, Color(PebbleDefs.color(6), 0.12), true, -1.0, true)
			"fx":
				var c := r.get_center()
				draw_circle(c, 30, PebbleDefs.color(6), true, -1.0, true)
				for i in 8:
					var p := c + Vector2.from_angle(TAU * i / 8.0) * 62.0
					var col := PebbleDefs.color(6).lightened(0.2)
					match it["style"]:
						"stars":
							var pts := PackedVector2Array()
							for k in 10:
								pts.append(p + Vector2.from_angle(-PI / 2 + PI * k / 5.0) * (11.0 if k % 2 == 0 else 5.0))
							draw_colored_polygon(pts, col)
						"petals":
							draw_set_transform(p, TAU * i / 8.0, Vector2(1.0, 0.5))
							draw_circle(Vector2.ZERO, 12, col, true, -1.0, true)
							draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
						_:
							draw_circle(p, 8, col, true, -1.0, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Backdrop.new())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := SafeArea.margins(get_viewport())
	margin.add_theme_constant_override("margin_left", int(m.x) + 28)
	margin.add_theme_constant_override("margin_right", int(m.z) + 28)
	margin.add_theme_constant_override("margin_top", int(m.y) + 28)
	margin.add_theme_constant_override("margin_bottom", int(m.w) + 20)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	margin.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	col.add_child(header)
	var back := UiKit.icon_button("back")
	back.pressed.connect(func() -> void: back_pressed.emit())
	header.add_child(back)
	var title := UiKit.label("Shop", 56, Palette.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var wallet := CoinPill.new()
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(wallet)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	for t in TABS:
		var label: String = "Boosters" if t == "boosters" else Cosmetics.CATEGORY_TITLES[t]
		if t == "bg":
			label = "Scenes"
		var b := UiKit.button(label, Palette.CARD, Color("#ead9d6"), 22, Vector2(0, 70), 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _select_tab(t))
		tabs.add_child(b)
		_tab_buttons[t] = b

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	col.add_child(scroll)
	var center := MarginContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("margin_bottom", 30)
	scroll.add_child(center)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 20)
	center.add_child(_grid)
	_select_tab("skin")


func _select_tab(t: String) -> void:
	_tab = t
	for k in _tab_buttons:
		var b: Button = _tab_buttons[k]
		var active: bool = k == t
		var sb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
		sb.bg_color = Palette.ACCENT if active else Palette.CARD
		sb.border_color = Palette.ACCENT_DARK if active else Color("#ead9d6")
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		var fg := Color.WHITE if active else Palette.INK
		b.add_theme_color_override("font_color", fg)
		b.add_theme_color_override("font_hover_color", fg)
	_rebuild()


func _rebuild() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	if _tab == "boosters":
		for kind in Progress.BOOSTERS:
			_grid.add_child(_booster_card(kind))
	else:
		for id in Cosmetics.items_in(_tab):
			_grid.add_child(_cosmetic_card(id))


func _card_shell() -> Array:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(310, 0)
	var sb := UiKit.card_style(Palette.CARD, 30)
	sb.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	return [p, v]


func _cosmetic_card(id: String) -> Control:
	var it := Cosmetics.item(id)
	var shell := _card_shell()
	var v: VBoxContainer = shell[1]
	var prev := Preview.new()
	prev.item_id = id
	prev.custom_minimum_size = Vector2(0, 170)
	v.add_child(prev)
	v.add_child(UiKit.label(it["name"], 30, Palette.INK))

	var owned := Progress.owns(id)
	var selected := Cosmetics.selected(it["cat"]) == id
	var price := int(it["price"])
	var b: Button
	if selected:
		b = UiKit.button("Selected", Color("#d9f4ef"), Color("#bfe6de"), 26, Vector2(0, 76), 24)
		b.disabled = true
	elif owned:
		b = UiKit.button("Select", Palette.MINT, Palette.MINT_DARK, 26, Vector2(0, 76), 24)
		b.pressed.connect(func() -> void:
			Progress.select_cosmetic(id)
			_rebuild())
	elif price < 0:
		b = UiKit.button("Day 7 reward", Color("#efe6e4"), Color("#ddd0ce"), 24, Vector2(0, 76), 24)
		b.disabled = true
	else:
		var affordable := Progress.coins() >= price
		b = UiKit.button(L.f("%d coins", price), Palette.GOLD if affordable else Color("#efe6e4"),
			Palette.GOLD.darkened(0.25) if affordable else Color("#ddd0ce"), 26, Vector2(0, 76), 24)
		b.disabled = not affordable
		b.pressed.connect(func() -> void:
			if Progress.buy_cosmetic(id):
				Progress.select_cosmetic(id)
				Toasts.show_toast("bag", L.f("%s unlocked!", L.t(it["name"])))
				_rebuild())
	v.add_child(b)
	return shell[0]


func _booster_card(kind: String) -> Control:
	var shell := _card_shell()
	var v: VBoxContainer = shell[1]
	var icon := UiKit.IconGlyph.new()
	icon.icon = kind
	icon.color = Palette.PRIMARY
	icon.custom_minimum_size = Vector2(0, 130)
	v.add_child(icon)
	v.add_child(UiKit.label(Progress.BOOSTER_NAMES[kind], 30, Palette.INK))
	v.add_child(UiKit.label(L.f("You have %d", Progress.booster_count(kind)), 22, Palette.INK_SOFT))
	var price: int = Progress.BOOSTER_PRICES[kind]
	var affordable := Progress.coins() >= price
	var b := UiKit.button(L.f("%d coins", price), Palette.GOLD if affordable else Color("#efe6e4"),
		Palette.GOLD.darkened(0.25) if affordable else Color("#ddd0ce"), 26, Vector2(0, 76), 24)
	b.disabled = not affordable
	b.pressed.connect(func() -> void:
		if Progress.buy_booster(kind):
			Toasts.show_toast(kind, L.f("+1 %s", L.t(Progress.BOOSTER_NAMES[kind])))
			_rebuild())
	v.add_child(b)
	return shell[0]
