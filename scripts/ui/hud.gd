class_name GameHud
extends CanvasLayer
## Gameplay HUD: pause button, score / best, next-pebble preview.
## Respects the device safe area (notch, home indicator).

signal pause_pressed
signal booster_pressed(kind: String)
signal targeting_cancelled

var root: MarginContainer
var score_label: Label
var best_label: Label
var pause_button: Button
var next_art: PebbleArt
var info_row: HBoxContainer
var goal_chip: PanelContainer
var goal_art: PebbleArt
var goal_art_holder: Control
var goal_label: Label
var goal_bar: ProgressBar
var moves_chip: PanelContainer
var moves_label: Label
var booster_bar: HBoxContainer
var booster_buttons := {}
var booster_badges := {}
var target_hint: PanelContainer
var target_label: Label
var _level_id := 0
var _shown_score := 0
var _score_tween: Tween


func _ready() -> void:
	layer = 10
	root = MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bar)

	pause_button = UiKit.icon_button("pause")
	pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	bar.add_child(pause_button)

	var mid := VBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", -6)
	bar.add_child(mid)
	score_label = UiKit.label("0", 76, Palette.INK)
	score_label.add_theme_color_override("font_outline_color", Color.WHITE)
	score_label.add_theme_constant_override("outline_size", 14)
	mid.add_child(score_label)
	best_label = UiKit.label("BEST 0", 24, Palette.INK_SOFT)
	mid.add_child(best_label)

	var next_panel := PanelContainer.new()
	next_panel.custom_minimum_size = Vector2(112, 112)
	next_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.card_style(Palette.CARD, 30)
	sb.set_content_margin_all(6)
	sb.shadow_size = 10
	next_panel.add_theme_stylebox_override("panel", sb)
	bar.add_child(next_panel)
	var next_box := VBoxContainer.new()
	next_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next_box.add_theme_constant_override("separation", 0)
	next_panel.add_child(next_box)
	next_box.add_child(UiKit.label("NEXT", 18, Palette.INK_SOFT))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(100, 72)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next_box.add_child(holder)
	next_art = PebbleArt.new().setup(1)
	next_art.position = Vector2(50, 34)
	holder.add_child(next_art)

	_build_info_row(mid)
	_build_booster_bar()
	_build_target_hint()

	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func set_score(value: int) -> void:
	if value == _shown_score:
		return
	var from := _shown_score
	_shown_score = value
	if _score_tween:
		_score_tween.kill()
	_score_tween = create_tween()
	_score_tween.tween_method(func(v: float) -> void: score_label.text = str(int(v)), float(from), float(value), 0.25)
	score_label.pivot_offset = score_label.size / 2.0
	_score_tween.parallel().tween_property(score_label, "scale", Vector2(1.12, 1.12), 0.08)
	_score_tween.tween_property(score_label, "scale", Vector2.ONE, 0.14)


func reset_score() -> void:
	if _score_tween:
		_score_tween.kill()
	_shown_score = 0
	score_label.text = "0"
	score_label.scale = Vector2.ONE


func set_best(value: int) -> void:
	best_label.text = L.f("BEST %d", value)


func show_classic(best: int) -> void:
	set_best(best)
	best_label.visible = true
	info_row.visible = false
	score_label.add_theme_font_size_override("font_size", 76)


func show_level(id: int, obj: LevelObjective) -> void:
	_level_id = id
	best_label.visible = false
	info_row.visible = true
	score_label.add_theme_font_size_override("font_size", 60)
	goal_art_holder.visible = obj.type == "reach_level"
	if goal_art_holder.visible:
		goal_art.setup(obj.target)
		goal_art.scale = Vector2.ONE * (17.0 / PebbleDefs.radius(obj.target))
	moves_chip.visible = obj.has_move_limit()
	update_objective(obj)


func update_objective(obj: LevelObjective) -> void:
	if obj.type == "reach_level":
		goal_label.text = L.f("Make %s", PebbleDefs.display_name(obj.target)) if not obj.is_complete() else L.t("Done!")
	else:
		goal_label.text = obj.short_text()
	goal_label.text = L.f("Lv %d · %s", [_level_id, goal_label.text])
	goal_bar.visible = obj.type != "reach_level"
	goal_bar.value = obj.progress_ratio() * 100.0
	if obj.has_move_limit():
		var left := obj.drops_left()
		moves_label.text = "%d" % left
		moves_label.add_theme_color_override("font_color", Palette.DANGER if left <= 5 else Palette.INK)


func _chip() -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.card_style(Color(1, 1, 1, 0.85), 26)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	chip.add_theme_stylebox_override("panel", sb)
	return chip


func _build_info_row(column: Container) -> void:
	info_row = HBoxContainer.new()
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_row.alignment = BoxContainer.ALIGNMENT_CENTER
	info_row.add_theme_constant_override("separation", 8)
	column.add_child(info_row)

	goal_chip = _chip()
	info_row.add_child(goal_chip)
	var goal_box := HBoxContainer.new()
	goal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_box.add_theme_constant_override("separation", 10)
	goal_chip.add_child(goal_box)
	goal_art_holder = Control.new()
	goal_art_holder.custom_minimum_size = Vector2(36, 36)
	goal_art_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_box.add_child(goal_art_holder)
	goal_art = PebbleArt.new().setup(5)
	goal_art.position = Vector2(18, 18)
	goal_art_holder.add_child(goal_art)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	goal_box.add_child(texts)
	goal_label = UiKit.label("", 21, Palette.INK)
	texts.add_child(goal_label)
	goal_bar = ProgressBar.new()
	goal_bar.show_percentage = false
	goal_bar.custom_minimum_size = Vector2(170, 8)
	goal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#f1e4e0")
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.MINT
	fill.set_corner_radius_all(6)
	goal_bar.add_theme_stylebox_override("background", bg)
	goal_bar.add_theme_stylebox_override("fill", fill)
	texts.add_child(goal_bar)

	moves_chip = _chip()
	info_row.add_child(moves_chip)
	var mbox := VBoxContainer.new()
	mbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mbox.add_theme_constant_override("separation", -6)
	moves_chip.add_child(mbox)
	mbox.add_child(UiKit.label("DROPS", 13, Palette.INK_SOFT))
	moves_label = UiKit.label("0", 24, Palette.INK)
	mbox.add_child(moves_label)
	info_row.visible = false


func _build_booster_bar() -> void:
	booster_bar = HBoxContainer.new()
	booster_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booster_bar.size_flags_vertical = Control.SIZE_SHRINK_END
	booster_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	booster_bar.add_theme_constant_override("separation", 34)
	root.add_child(booster_bar)
	for kind in Progress.BOOSTERS:
		var b := UiKit.icon_button(kind, Palette.CARD, Color("#ead9d6"), 84)
		b.pressed.connect(func() -> void: booster_pressed.emit(kind))
		booster_bar.add_child(b)
		booster_buttons[kind] = b
		var badge := UiKit.label("0", 20, Color.WHITE)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.PRIMARY
		sb.set_corner_radius_all(16)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		badge.add_theme_stylebox_override("normal", sb)
		badge.custom_minimum_size = Vector2(32, 32)
		badge.position = Vector2(58, -6)
		b.add_child(badge)
		booster_badges[kind] = badge
	Progress.boosters_changed.connect(update_boosters)
	update_boosters()


func update_boosters() -> void:
	for kind in booster_badges:
		var n := Progress.booster_count(kind)
		var badge: Label = booster_badges[kind]
		badge.text = str(n) if n > 0 else "+"
		var sb: StyleBoxFlat = badge.get_theme_stylebox("normal")
		sb.bg_color = Palette.PRIMARY if n > 0 else Palette.MINT


func set_boosters_enabled(on: bool) -> void:
	booster_bar.modulate.a = 1.0 if on else 0.5
	for b in booster_buttons.values():
		(b as Button).disabled = not on


func _build_target_hint() -> void:
	target_hint = PanelContainer.new()
	target_hint.size_flags_vertical = Control.SIZE_SHRINK_END
	target_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := UiKit.card_style(Palette.INK, 30)
	sb.content_margin_left = 24
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	target_hint.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	target_hint.add_child(row)
	target_label = UiKit.label("Tap a pebble", 26, Color.WHITE)
	row.add_child(target_label)
	var cancel := UiKit.icon_button("close", Color("#5a5078"), Color("#2c2540"), 60)
	(cancel.get_child(0) as UiKit.IconGlyph).color = Color.WHITE
	cancel.pressed.connect(func() -> void: targeting_cancelled.emit())
	row.add_child(cancel)
	root.add_child(target_hint)
	target_hint.visible = false


func show_targeting(kind: String) -> void:
	target_label.text = "Tap a pebble to smash" if kind == "hammer" else "Tap a pebble to upgrade"
	target_hint.visible = true
	booster_bar.visible = false
	var b: Button = booster_buttons[kind]
	b.modulate = Color(1, 1, 1)


func hide_targeting() -> void:
	target_hint.visible = false
	booster_bar.visible = true


func set_next(level: int) -> void:
	next_art.setup(level)
	next_art.scale = Vector2.ONE * minf(1.0, 30.0 / PebbleDefs.radius(level))
	var target := next_art.scale
	next_art.scale = target * 0.5
	create_tween().tween_property(next_art, "scale", target, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply_safe_area() -> void:
	var m := SafeArea.margins(get_viewport())
	root.add_theme_constant_override("margin_left", int(m.x) + 28)
	root.add_theme_constant_override("margin_top", int(m.y) + 24)
	root.add_theme_constant_override("margin_right", int(m.z) + 28)
	root.add_theme_constant_override("margin_bottom", int(m.w) + 24)
