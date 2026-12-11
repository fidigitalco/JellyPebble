class_name SettingsPanel
extends OverlayPanel
## Settings: music, sound effects, vibration, progress reset.
## "Privacy & ad choices" appears when Google's UMP says the user must be able
## to change consent (e.g. EEA/UK). "Telegram support" appears only when a bot
## username is set (see Support).


func _ready() -> void:
	content.add_child(UiKit.label("Settings", 52, Palette.INK))
	spacer(6)
	_row("Music", "music")
	_row("Sound effects", "sfx")
	_row("Vibration", "vibration")
	_language_row()
	if Ads.privacy_options_required():
		var privacy := UiKit.button("Privacy & ad choices", Palette.CARD, Color("#ead9d6"), 26, Vector2(0, 76), 26)
		privacy.pressed.connect(func() -> void: Ads.show_privacy_options())
		content.add_child(privacy)
	var support_url := Support.telegram_url()
	if support_url != "":
		var support := UiKit.button(Support.LABEL, Palette.CARD, Color("#ead9d6"), 26, Vector2(0, 76), 26)
		support.pressed.connect(func() -> void: Support.open_telegram(support_url))
		content.add_child(support)
	spacer(6)
	var reset := UiKit.button("Reset progress", Palette.CARD, Color("#ead9d6"), 26, Vector2(0, 76), 26)
	reset.add_theme_color_override("font_color", Palette.DANGER)
	var armed := [false]
	reset.pressed.connect(func() -> void:
		if not armed[0]:
			armed[0] = true
			reset.text = "Tap again to erase everything"
			return
		SaveManager.reset_all()
		Cosmetics.apply()
		Progress.coins_changed.emit(Progress.coins())
		Progress.cosmetics_changed.emit()
		close()
		var root := get_tree().current_scene
		if root and root.has_method("show_home"):
			root.show_home())
	content.add_child(reset)
	spacer(4)
	var close_btn := UiKit.button("Done", Palette.MINT, Palette.MINT_DARK, 36, Vector2(0, 96))
	close_btn.pressed.connect(close)
	content.add_child(close_btn)
	content.add_child(UiKit.label("JellyPebble v%s" % ProjectSettings.get_setting("application/config/version", "0.1"), 18, Palette.INK_SOFT))


func _language_row() -> void:
	content.add_child(UiKit.label("Language", 28, Palette.INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	var cur := L.current()
	for code in L.LANGUAGES:
		var active: bool = code == cur
		var b := UiKit.button(L.LANGUAGE_NAMES[code],
			Palette.ACCENT if active else Palette.CARD,
			Palette.ACCENT_DARK if active else Color("#ead9d6"), 26, Vector2(0, 72), 24)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # names stay native
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			if code == L.current():
				return
			L.set_language(code)
			close()
			var root := get_tree().current_scene
			if root and root.has_method("show_home"):
				root.show_home())
		grid.add_child(b)


func _row(title: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	var l := UiKit.label(title, 32, Palette.INK, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UiKit.toggle(bool(SaveManager.get_setting(key, true)),
		func(on: bool) -> void: SaveManager.set_setting(key, on)))
