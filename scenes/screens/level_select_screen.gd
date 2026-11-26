class_name LevelSelectScreen
extends Control
## Scrollable grid of all levels with locked / current / completed states.

signal back_pressed
signal level_chosen(level_id: int)

const COLUMNS := 5


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Backdrop.new())

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := SafeArea.margins(get_viewport())
	margin.add_theme_constant_override("margin_left", int(m.x) + 32)
	margin.add_theme_constant_override("margin_right", int(m.z) + 32)
	margin.add_theme_constant_override("margin_top", int(m.y) + 28)
	margin.add_theme_constant_override("margin_bottom", int(m.w) + 20)
	add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	margin.add_child(col)

	var header := HBoxContainer.new()
	col.add_child(header)
	var back := UiKit.icon_button("back")
	back.pressed.connect(func() -> void: back_pressed.emit())
	header.add_child(back)
	var title := UiKit.label("Levels", 56, Palette.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var count := UiKit.label("%d/%d" % [SaveManager.completed_count(), LevelDB.count()], 28, Palette.INK_SOFT)
	count.custom_minimum_size = Vector2(92, 0)
	header.add_child(count)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	col.add_child(scroll)

	var center := MarginContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("margin_top", 10)
	center.add_theme_constant_override("margin_bottom", 30)
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 18)
	center.add_child(grid)

	var current_id := SaveManager.next_level_to_play(LevelDB.count())
	var current_cell: Control
	for def in LevelDB.all():
		var id := int(def["id"])
		var cell := _cell(id, current_id)
		grid.add_child(cell)
		if id == current_id:
			current_cell = cell
	if current_cell:
		# bring the current level into view
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(current_cell):
			scroll.scroll_vertical = int(maxf(current_cell.position.y - 200.0, 0.0))


func _cell(id: int, current_id: int) -> Control:
	var unlocked := SaveManager.is_level_unlocked(id)
	var done := SaveManager.is_level_completed(id)
	var bg := Palette.CARD
	var edge := Color("#ead9d6")
	if done:
		bg = Palette.MINT
		edge = Palette.MINT_DARK
	elif id == current_id and unlocked:
		bg = Palette.PRIMARY
		edge = Palette.PRIMARY_DARK
	elif not unlocked:
		bg = Color("#efe6e4")
		edge = Color("#ddd0ce")

	var cb: Array = UiKit.content_button(bg, edge, Vector2(110, 116), 30)
	var b: Button = cb[0]
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # let drags scroll the list
	var box: VBoxContainer = cb[1]
	if unlocked:
		var fg := Color.WHITE if (done or id == current_id) else Palette.INK
		box.add_child(UiKit.label(str(id), 40, fg))
		var goal := LevelObjective.new(LevelDB.get_level(id))
		var tag: String = {"score": "SCORE", "reach_level": "MAKE", "merges": "MERGE", "chain": "CHAIN"}.get(goal.type, "")
		box.add_child(UiKit.label("✓" if done else tag, 15, Color(fg, 0.85)))
		b.pressed.connect(func() -> void: level_chosen.emit(id))
	else:
		b.disabled = true
		var glyph := UiKit.IconGlyph.new()
		glyph.icon = "lock"
		glyph.color = Color("#c9bbb9")
		glyph.custom_minimum_size = Vector2(60, 60)
		glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(glyph)
	return b
