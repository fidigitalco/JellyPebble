class_name PausePanel
extends OverlayPanel

signal resume_pressed
signal restart_pressed
signal home_pressed

var goal_label: Label


func _ready() -> void:
	content.add_child(UiKit.label("Paused", 56, Palette.INK))
	goal_label = UiKit.label("", 28, Palette.INK_SOFT)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(goal_label)
	spacer(8)
	var resume := UiKit.button("Resume", Palette.MINT, Palette.MINT_DARK, 40, Vector2(0, 104))
	resume.pressed.connect(func() -> void: resume_pressed.emit())
	content.add_child(resume)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	var restart := UiKit.button("Restart", Palette.CARD, Color("#ead9d6"), 32, Vector2(0, 92))
	restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart.pressed.connect(func() -> void: restart_pressed.emit())
	row.add_child(restart)
	var home := UiKit.button("Home", Palette.CARD, Color("#ead9d6"), 32, Vector2(0, 92))
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.pressed.connect(func() -> void: home_pressed.emit())
	row.add_child(home)


func show_pause(goal_text: String) -> void:
	goal_label.text = goal_text
	goal_label.visible = goal_text != ""
	open()
