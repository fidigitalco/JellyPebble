class_name DailyRewardPanel
extends OverlayPanel
## 7-day reward cycle plus today's challenge.

signal claimed

var _grid: GridContainer
var _claim: Button
var _bonus: Button
var _challenge_text: Label
var _challenge_state: Label


func _ready() -> void:
	content.add_child(UiKit.label("Daily Reward", 50, Palette.INK))
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_grid)
	_claim = UiKit.button("Claim", Palette.PRIMARY, Palette.PRIMARY_DARK, 38, Vector2(0, 100))
	_claim.pressed.connect(_on_claim)
	content.add_child(_claim)
	_bonus = UiKit.button(L.f("+%d bonus  ▶ Watch ad", AdConfig.DAILY_AD_BONUS_COINS), Palette.GOLD, Palette.GOLD.darkened(0.25), 30, Vector2(0, 88))
	_bonus.pressed.connect(_on_bonus)
	content.add_child(_bonus)

	var ch := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fff3ec")
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(16)
	ch.add_theme_stylebox_override("panel", sb)
	content.add_child(ch)
	var chv := VBoxContainer.new()
	chv.add_theme_constant_override("separation", 2)
	ch.add_child(chv)
	chv.add_child(UiKit.label("TODAY'S CHALLENGE", 20, Palette.INK_SOFT))
	_challenge_text = UiKit.label("", 28, Palette.INK)
	_challenge_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chv.add_child(_challenge_text)
	_challenge_state = UiKit.label("", 24, Palette.MINT_DARK)
	chv.add_child(_challenge_state)

	var close_btn := UiKit.button("Close", Palette.CARD, Color("#ead9d6"), 30, Vector2(0, 84))
	close_btn.pressed.connect(close)
	content.add_child(close_btn)


func open() -> void:
	_refresh()
	super.open()


func _refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var idx := Progress.daily_index()
	var available := Progress.daily_available()
	var pos := posmod(idx, 7)
	for i in 7:
		var claimed := i < pos
		var today := i == pos and available
		_grid.add_child(_tile(i, claimed, today))
	_claim.disabled = not available
	_claim.text = L.f("Claim day %d", pos + 1) if available else L.t("Come back tomorrow")
	_bonus.visible = Progress.daily_ad_bonus_available() and Ads.ads_enabled()
	_bonus.disabled = false

	var c := Progress.challenge()
	var def := Progress.challenge_def()
	_challenge_text.text = def["text"]
	if c["done"]:
		_challenge_state.text = L.f("Done! +%d coins earned", Daily.CHALLENGE_COINS)
	else:
		var goal := int(def["goal"])
		var prog := int(c["progress"])
		if def["stat"] in ["make_level", "chain", "classic_score"]:
			_challenge_state.text = L.f("Reward: %d coins", Daily.CHALLENGE_COINS)
		else:
			_challenge_state.text = L.f("%d / %d  ·  Reward: %d coins", [mini(prog, goal), goal, Daily.CHALLENGE_COINS])


func _tile(i: int, claimed: bool, today: bool) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(112, 128) if i < 6 else Vector2(112, 128)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(22)
	sb.anti_aliasing = true
	sb.set_content_margin_all(6)
	if claimed:
		sb.bg_color = Color("#d9f4ef")
	elif today:
		sb.bg_color = Palette.PRIMARY
		sb.border_color = Palette.PRIMARY_DARK
		sb.border_width_bottom = 6
	else:
		sb.bg_color = Color("#f6ecea")
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var fg := Color.WHITE if today else Palette.INK
	v.add_child(UiKit.label(L.f("Day %d", i + 1), 20, Color(fg, 0.8)))
	var icon := UiKit.IconGlyph.new()
	icon.icon = "check" if claimed else ("gift" if i == 6 else "coin")
	icon.color = Palette.MINT_DARK if claimed else (Color.WHITE if today else Palette.PRIMARY)
	icon.custom_minimum_size = Vector2(56, 52)
	v.add_child(icon)
	var txt := str(Daily.REWARDS[i])
	if i == 6 and not Progress.owns(Daily.DAY7_SKIN):
		txt = L.f("Skin+%d", Daily.REWARDS[i])
	v.add_child(UiKit.label(txt, 20, fg))
	return p


func _on_claim() -> void:
	var r := Progress.claim_daily()
	if r.is_empty():
		return
	var sub := L.f("+%d coins", int(r["coins"]))
	if r["skin"] != "":
		sub += L.t(" · Aurora skin unlocked!")
	Toasts.show_toast("gift", L.t("Reward claimed"), sub)
	_refresh()
	claimed.emit()


func _on_bonus() -> void:
	_bonus.disabled = true
	Ads.show_rewarded("daily_bonus",
		func(_p: String) -> void:
			if Progress.claim_daily_ad_bonus():
				Toasts.show_toast("gift", L.t("Bonus claimed"), L.f("+%d coins", AdConfig.DAILY_AD_BONUS_COINS)),
		func(earned: bool) -> void:
			if earned:
				_refresh()
			else:
				_bonus.disabled = false
				_bonus.text = "No ad right now - try again")
