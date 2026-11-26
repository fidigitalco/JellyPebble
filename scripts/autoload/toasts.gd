extends CanvasLayer
## Small non-blocking banners (achievements, challenges, rewards), queued so
## they never stack into clutter.

var _queue: Array = []
var _busy := false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	Progress.achievement_unlocked.connect(func(d: Dictionary) -> void:
		show_toast("trophy", L.t(d["title"]), L.f("+%d coins", int(d["coins"]))))
	Progress.challenge_completed.connect(func(d: Dictionary) -> void:
		show_toast("gift", L.t("Daily challenge done!"), L.f("+%d coins", Daily.CHALLENGE_COINS)))


func show_toast(icon: String, title: String, subtitle: String = "") -> void:
	_queue.append([icon, title, subtitle])
	if not _busy:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var item: Array = _queue.pop_front()
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.card_style(Palette.CARD, 30)
	sb.content_margin_left = 20
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var glyph := UiKit.IconGlyph.new()
	glyph.icon = item[0]
	glyph.color = Palette.GOLD.darkened(0.1)
	glyph.custom_minimum_size = Vector2(56, 56)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(glyph)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	texts.add_child(UiKit.label(item[1], 28, Palette.INK, HORIZONTAL_ALIGNMENT_LEFT))
	if item[2] != "":
		texts.add_child(UiKit.label(item[2], 22, Palette.MINT_DARK, HORIZONTAL_ALIGNMENT_LEFT))
	add_child(panel)

	await get_tree().process_frame
	var vis := get_viewport().get_visible_rect().size
	var top := SafeArea.margins(get_viewport()).y + 150.0
	panel.position = Vector2((vis.x - panel.size.x) / 2.0, -panel.size.y - 20)
	var tw := create_tween()
	tw.tween_property(panel, "position:y", top, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	tw.tween_property(panel, "modulate:a", 0.0, 0.3)
	await tw.finished
	panel.queue_free()
	_next()
