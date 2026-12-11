class_name HomeScreen
extends Control
## Title screen: logo, big Play (next level), Classic and Levels cards, Settings.

signal play_level_pressed(level_id: int)
signal classic_pressed(resume: bool)
signal levels_pressed
signal shop_pressed

var _logo_pebbles: Array[PebbleArt] = []
var _t := 0.0
var _settings: SettingsPanel
var _daily: DailyRewardPanel
var _awards: AchievementsPanel
var _daily_dot: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Backdrop.new())

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := SafeArea.margins(get_viewport())
	margin.add_theme_constant_override("margin_left", int(m.x) + 40)
	margin.add_theme_constant_override("margin_right", int(m.z) + 40)
	margin.add_theme_constant_override("margin_top", int(m.y) + 28)
	margin.add_theme_constant_override("margin_bottom", int(m.w) + 48)
	add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	margin.add_child(col)

	# top bar
	var top := HBoxContainer.new()
	col.add_child(top)
	var wallet := CoinPill.new()
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(wallet)
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(filler)
	var gear := UiKit.icon_button("gear")
	gear.pressed.connect(func() -> void: _settings.open())
	top.add_child(gear)

	var above := Control.new()
	above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	above.size_flags_stretch_ratio = 0.5
	col.add_child(above)

	# logo
	col.add_child(_build_logo())

	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grow)

	# play button
	var next_id := SaveManager.next_level_to_play(LevelDB.count())
	var all_done := SaveManager.completed_count() >= LevelDB.count()
	var pb: Array = UiKit.content_button(Palette.PRIMARY, Palette.PRIMARY_DARK, Vector2(0, 150), 44)
	var play: Button = pb[0]
	pb[1].add_child(UiKit.label("Play", 64, Color.WHITE))
	pb[1].add_child(UiKit.label(L.t("All levels done!") if all_done else L.f("Level %d", next_id), 26, Color(1, 1, 1, 0.85)))
	play.pressed.connect(func() -> void: play_level_pressed.emit(next_id))
	col.add_child(play)
	_breathe(play)

	# mode cards
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)

	var has_save := SaveManager.has_classic_save()
	var cb: Array = UiKit.content_button(Palette.ACCENT, Palette.ACCENT_DARK, Vector2(0, 150), 36)
	var classic: Button = cb[0]
	classic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb[1].add_child(UiKit.label("Continue" if has_save else "Classic", 36, Color.WHITE))
	cb[1].add_child(UiKit.label(L.f("Best %d", SaveManager.get_best_score()), 24, Color(1, 1, 1, 0.85)))
	classic.pressed.connect(func() -> void: classic_pressed.emit(has_save))
	row.add_child(classic)

	var lb: Array = UiKit.content_button(Palette.MINT, Palette.MINT_DARK, Vector2(0, 150), 36)
	var levels: Button = lb[0]
	levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb[1].add_child(UiKit.label("Levels", 36, Color.WHITE))
	lb[1].add_child(UiKit.label("%d / %d" % [SaveManager.completed_count(), LevelDB.count()], 24, Color(1, 1, 1, 0.85)))
	levels.pressed.connect(func() -> void: levels_pressed.emit())
	row.add_child(levels)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 20)
	col.add_child(meta_row)
	var daily_btn := _meta_button(meta_row, "gift", "Daily")
	daily_btn.pressed.connect(func() -> void: _daily.open())
	_daily_dot = Panel.new()
	var dot_sb := StyleBoxFlat.new()
	dot_sb.bg_color = Palette.DANGER
	dot_sb.set_corner_radius_all(14)
	_daily_dot.add_theme_stylebox_override("panel", dot_sb)
	_daily_dot.size = Vector2(28, 28)
	_daily_dot.position = Vector2(14, 8)
	_daily_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	daily_btn.add_child(_daily_dot)
	_meta_button(meta_row, "bag", "Shop").pressed.connect(func() -> void: shop_pressed.emit())
	_meta_button(meta_row, "trophy", "Awards").pressed.connect(func() -> void: _awards.open())

	if has_save:
		var fresh := UiKit.button("New classic game", Palette.CARD, Color("#ead9d6"), 26, Vector2(0, 76), 28)
		fresh.pressed.connect(func() -> void: classic_pressed.emit(false))
		col.add_child(fresh)

	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, 30)
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.size_flags_stretch_ratio = 0.35
	col.add_child(bottom)

	_settings = SettingsPanel.new()
	add_child(_settings)
	_daily = DailyRewardPanel.new()
	_daily.claimed.connect(_refresh_dot)
	add_child(_daily)
	_awards = AchievementsPanel.new()
	add_child(_awards)
	_refresh_dot()
	# greet returning players with the reward once per day
	if Progress.daily_available() and SaveManager.data["stats"]["games_played"] > 0:
		_daily.open.call_deferred()


func _refresh_dot() -> void:
	_daily_dot.visible = Progress.daily_available()


func _meta_button(parent: Control, icon: String, text: String) -> Button:
	var mb: Array = UiKit.content_button(Palette.CARD, Color("#ead9d6"), Vector2(0, 124), 32)
	var b: Button = mb[0]
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := UiKit.IconGlyph.new()
	g.icon = icon
	g.color = Palette.PRIMARY if icon == "gift" else (Palette.ACCENT if icon == "bag" else Palette.GOLD.darkened(0.1))
	g.custom_minimum_size = Vector2(0, 62)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mb[1].add_child(g)
	mb[1].add_child(UiKit.label(text, 24, Palette.INK))
	parent.add_child(b)
	return b


func _build_logo() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var art_holder := Control.new()
	art_holder.custom_minimum_size = Vector2(0, 190)
	art_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(art_holder)
	var specs := [[1, Vector2(-122, 118), 46.0], [10, Vector2(10, 92), 80.0], [4, Vector2(124, 112), 54.0]]
	for sp in specs:
		var a := PebbleArt.new().setup(sp[0], sp[2])
		a.set_meta("base", sp[1])
		art_holder.add_child(a)
		_logo_pebbles.append(a)
	art_holder.resized.connect(func() -> void:
		for a in _logo_pebbles:
			a.position = Vector2(art_holder.size.x / 2.0, 0) + a.get_meta("base"))

	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	for part in [["Jelly", Palette.PRIMARY], ["Pebble", Palette.ACCENT]]:
		var l := UiKit.label(part[0], 96, part[1])
		l.add_theme_color_override("font_outline_color", Color.WHITE)
		l.add_theme_constant_override("outline_size", 22)
		l.add_theme_color_override("font_shadow_color", Color(0.3, 0.2, 0.4, 0.18))
		l.add_theme_constant_override("shadow_offset_y", 8)
		l.add_theme_constant_override("shadow_offset_x", 0)
		title.add_child(l)
	box.add_child(UiKit.label("MERGE  PUZZLE", 26, Palette.INK_SOFT))
	return box


func _breathe(c: Control) -> void:
	c.resized.connect(func() -> void: c.pivot_offset = c.size / 2.0)
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(1.03, 1.03), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	for i in _logo_pebbles.size():
		var a := _logo_pebbles[i]
		var ph := _t * 2.2 + i * 1.7
		a.scale = Vector2(1.0 + sin(ph) * 0.03, 1.0 - sin(ph) * 0.03)
		a.set_spin(sin(_t * 0.8 + i) * 0.3)
