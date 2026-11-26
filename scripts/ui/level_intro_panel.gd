class_name LevelIntroPanel
extends OverlayPanel
## Goal card at the start of each level. Tap anywhere (or wait) to start.

signal dismissed

var _title: Label
var _goal: Label
var _art_holder: Control
var _art: PebbleArt
var _limit: Label


func _ready() -> void:
	dim.color = Color(0.2, 0.14, 0.28, 0.3)
	_title = UiKit.label("Level 1", 56, Palette.INK)
	content.add_child(_title)
	_art_holder = Control.new()
	_art_holder.custom_minimum_size = Vector2(0, 120)
	_art_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_art_holder)
	_art = PebbleArt.new().setup(5)
	_art_holder.add_child(_art)
	_art_holder.resized.connect(func() -> void: _art.position = _art_holder.size / 2.0)
	_goal = UiKit.label("", 34, Palette.INK)
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_goal)
	_limit = UiKit.label("", 26, Palette.PRIMARY_DARK)
	content.add_child(_limit)
	content.add_child(UiKit.label("Tap to start", 22, Palette.INK_SOFT))
	gui_input.connect(_on_input)


func show_level(id: int, obj: LevelObjective) -> void:
	_title.text = "Level %d" % id
	var lvl := obj.target if obj.type == "reach_level" else 0
	_art_holder.visible = lvl > 0
	if lvl > 0:
		_art.setup(lvl)
		_art.scale = Vector2.ONE * (52.0 / PebbleDefs.radius(lvl))
	var g := obj.describe()
	if obj.has_move_limit():
		g = g.replace(" in %d drops" % obj.max_drops, "")
	_goal.text = g
	_limit.text = "%d drops" % obj.max_drops if obj.has_move_limit() else "No drop limit"
	open()
	await get_tree().create_timer(3.0).timeout
	if visible:
		_dismiss()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		accept_event()
		_dismiss()


func _dismiss() -> void:
	if not visible:
		return
	close()
	dismissed.emit()
