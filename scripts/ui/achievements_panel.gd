class_name AchievementsPanel
extends OverlayPanel


func _ready() -> void:
	card.custom_minimum_size = Vector2(620, 0)
	content.add_child(UiKit.label("Achievements", 48, Palette.INK))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 720)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	list.name = "List"
	scroll.add_child(list)
	var close_btn := UiKit.button("Close", Palette.CARD, Color("#ead9d6"), 30, Vector2(0, 84))
	close_btn.pressed.connect(close)
	content.add_child(close_btn)


func open() -> void:
	var list: VBoxContainer = content.get_child(1).get_child(0)
	for c in list.get_children():
		c.queue_free()
	var stats := Progress.stats_snapshot()
	for def in Achievements.LIST:
		list.add_child(_row(def, stats))
	super.open()


func _row(def: Dictionary, stats: Dictionary) -> Control:
	var done := Progress.is_unlocked(def["id"])
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fff3ec") if done else Color("#f7f2f1")
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 12
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	var icon := UiKit.IconGlyph.new()
	icon.icon = "trophy"
	icon.color = Palette.GOLD.darkened(0.1) if done else Color("#d8cfcd")
	icon.custom_minimum_size = Vector2(64, 64)
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	texts.add_child(UiKit.label(def["title"], 28, Palette.INK if done else Palette.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT))
	texts.add_child(UiKit.label(def["desc"], 20, Palette.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT))
	var right := "✓" if done else "%d/%d" % [mini(Achievements.progress(def, stats), int(def["goal"])), int(def["goal"])]
	if def["stat"] == "max_level" and not done:
		right = "+%d" % int(def["coins"])
	var r := UiKit.label(right, 24, Palette.MINT_DARK if done else Palette.INK_SOFT)
	r.custom_minimum_size = Vector2(110, 0)
	row.add_child(r)
	return p
