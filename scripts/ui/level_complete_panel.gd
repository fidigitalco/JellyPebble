class_name LevelCompletePanel
extends OverlayPanel
## Victory card. Phase 3 adds coins; Phase 4 adds the optional "double coins" ad.

signal next_pressed
signal home_pressed

var title_label: Label
var goal_label: Label
var score_label: Label
var next_button: Button
var coins_row: CoinPill
var booster_label: Label
var double_button: Button
var _coins := 0
var _doubled := false
var _confetti: _Confetti


class _Confetti extends Control:
	var bits: Array = []
	var t := 0.0

	func burst() -> void:
		bits.clear()
		t = 0.0
		for i in 46:
			bits.append({
				"x": randf(), "vy": randf_range(260, 520), "vx": randf_range(-80, 80),
				"rot": randf() * TAU, "spin": randf_range(-6, 6),
				"col": PebbleDefs.color(randi_range(1, 9)), "y0": randf_range(-0.25, 0.0),
				"round": randf() < 0.5,
			})
		set_process(true)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > 2.6:
			set_process(false)
			bits.clear()
			queue_redraw()

	func _draw() -> void:
		var fade := clampf(2.6 - t, 0.0, 1.0)
		for b in bits:
			var p := Vector2(b["x"] * size.x + b["vx"] * t, b["y0"] * size.y + b["vy"] * t)
			var c: Color = b["col"]
			c.a = fade
			if b["round"]:
				draw_circle(p, 7, c, true, -1.0, true)
			else:
				draw_set_transform(p, b["rot"] + b["spin"] * t, Vector2.ONE)
				draw_rect(Rect2(-8, -4, 16, 8), c)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ready() -> void:
	_confetti = _Confetti.new()
	_confetti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_confetti)
	move_child(_confetti, 1)  # above the dim, below the card

	title_label = UiKit.label("Level 1", 34, Palette.INK_SOFT)
	content.add_child(title_label)
	content.add_child(UiKit.label("Complete!", 64, Palette.MINT_DARK))
	goal_label = UiKit.label("", 26, Palette.INK_SOFT)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(goal_label)
	score_label = UiKit.label("", 34, Palette.INK)
	content.add_child(score_label)
	coins_row = CoinPill.new()
	coins_row.live = false
	coins_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(coins_row)
	booster_label = UiKit.label("", 26, Palette.PRIMARY_DARK)
	content.add_child(booster_label)
	double_button = UiKit.button("Double coins  ▶ Watch ad", Palette.GOLD, Palette.GOLD.darkened(0.25), 30, Vector2(0, 92))
	double_button.pressed.connect(_on_double)
	content.add_child(double_button)
	spacer(4)
	next_button = UiKit.button("Next level", Palette.MINT, Palette.MINT_DARK, 40, Vector2(0, 104))
	next_button.pressed.connect(func() -> void: next_pressed.emit())
	content.add_child(next_button)
	var home := UiKit.button("Home", Palette.CARD, Color("#ead9d6"), 32, Vector2(0, 92))
	home.pressed.connect(func() -> void: home_pressed.emit())
	content.add_child(home)


func show_result(level_id: int, goal_text: String, score: int, has_next: bool, coins: int, booster: String) -> void:
	title_label.text = L.f("Level %d", level_id)
	booster_label.text = L.f("+1 %s booster!", L.t(Progress.BOOSTER_NAMES.get(booster, ""))) if booster != "" else ""
	booster_label.visible = booster != ""
	_coins = coins
	_doubled = false
	double_button.visible = coins > 0 and Ads.ads_enabled()
	double_button.disabled = false
	double_button.text = "Double coins  ▶ Watch ad"
	coins_row.set_text("+0")
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float) -> void: coins_row.set_text("+%d" % int(v)), 0.0, float(coins), 0.6)
	goal_label.text = goal_text
	score_label.text = L.f("Score %d", score)
	next_button.visible = has_next
	open()
	_confetti.burst()


func _on_double() -> void:
	if _doubled:
		return
	double_button.disabled = true
	Ads.show_rewarded("double_coins",
		func(_p: String) -> void:
			if _doubled:
				return
			_doubled = true
			Progress.add_coins(_coins, "ad_double")
			coins_row.set_text("+%d" % (_coins * 2))
			double_button.visible = false,
		func(earned: bool) -> void:
			if not earned:
				double_button.disabled = false
				double_button.text = "No ad right now - try again")
