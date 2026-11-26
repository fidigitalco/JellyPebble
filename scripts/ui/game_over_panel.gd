class_name GameOverPanel
extends OverlayPanel
## Shown when a round is lost. Phase 4 adds the rewarded "Continue" button.

signal restart_pressed
signal home_pressed

var title_label: Label
var goal_label: Label
var score_label: Label
var best_label: Label
var record_label: Label
var restart_button: Button
var coins_row: CoinPill


func _ready() -> void:
	title_label = UiKit.label("Out of room!", 52, Palette.INK)
	content.add_child(title_label)
	goal_label = UiKit.label("", 26, Palette.INK_SOFT)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(goal_label)
	content.add_child(UiKit.label("SCORE", 24, Palette.INK_SOFT))
	score_label = UiKit.label("0", 96, Palette.PRIMARY)
	content.add_child(score_label)
	record_label = UiKit.label("★ New best! ★", 30, Palette.GOLD.darkened(0.15))
	content.add_child(record_label)
	best_label = UiKit.label("BEST 0", 28, Palette.INK_SOFT)
	content.add_child(best_label)
	coins_row = CoinPill.new()
	coins_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coins_row.live = false
	content.add_child(coins_row)
	spacer(10)
	restart_button = UiKit.button("Play again", Palette.MINT, Palette.MINT_DARK, 40, Vector2(0, 104))
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	content.add_child(restart_button)
	var home := UiKit.button("Home", Palette.CARD, Color("#ead9d6"), 32, Vector2(0, 92))
	home.pressed.connect(func() -> void: home_pressed.emit())
	content.add_child(home)


## best < 0 hides the best-score line (level mode).
func show_result(title: String, score: int, best: int, new_record: bool, goal_text: String, coins: int) -> void:
	coins_row.visible = coins > 0
	coins_row.set_text("+%d" % coins)
	title_label.text = title
	goal_label.text = goal_text
	goal_label.visible = goal_text != ""
	score_label.text = str(score)
	best_label.text = "BEST %d" % best
	best_label.visible = best >= 0
	record_label.visible = new_record
	restart_button.text = "Play again" if best >= 0 else "Try again"
	open()
