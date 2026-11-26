class_name GameOverPanel
extends OverlayPanel
## Lost round. Offers ONE rewarded continue per round (never forced) next to a
## free restart. If no ad is available a friendly note appears and restart
## stays available.

signal restart_pressed
signal home_pressed
signal continue_pressed

var title_label: Label
var goal_label: Label
var score_label: Label
var best_label: Label
var record_label: Label
var restart_button: Button
var continue_button: Button
var continue_note: Label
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
	spacer(6)
	continue_button = UiKit.button("Continue  ▶ Watch ad", Palette.PRIMARY, Palette.PRIMARY_DARK, 34, Vector2(0, 104))
	continue_button.pressed.connect(func() -> void: continue_pressed.emit())
	content.add_child(continue_button)
	continue_note = UiKit.label("", 22, Palette.INK_SOFT)
	continue_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(continue_note)
	restart_button = UiKit.button("Play again", Palette.MINT, Palette.MINT_DARK, 36, Vector2(0, 96))
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	content.add_child(restart_button)
	var home := UiKit.button("Home", Palette.CARD, Color("#ead9d6"), 30, Vector2(0, 86))
	home.pressed.connect(func() -> void: home_pressed.emit())
	content.add_child(home)


## best < 0 hides the best-score line (level mode).
## offer: "" (no continue), "rescue" (clear space) or "drops" (+5 drops).
func show_result(title: String, score: int, best: int, new_record: bool, goal_text: String, coins: int, offer: String = "") -> void:
	coins_row.visible = coins > 0
	coins_row.set_text("+%d" % coins)
	title_label.text = title
	goal_label.text = goal_text
	goal_label.visible = goal_text != ""
	score_label.text = str(score)
	best_label.text = L.f("BEST %d", best)
	best_label.visible = best >= 0
	record_label.visible = new_record
	restart_button.text = "Play again" if best >= 0 else "Try again"
	continue_button.visible = offer != ""
	continue_button.disabled = false
	continue_button.text = "+5 drops  ▶ Watch ad" if offer == "drops" else "Continue  ▶ Watch ad"
	continue_note.visible = false
	open()


func set_continue_busy(busy: bool) -> void:
	continue_button.disabled = busy


## No reward was granted: the ad was unavailable, failed, or was closed early.
func show_ad_unavailable(had_ad: bool) -> void:
	continue_button.disabled = false
	continue_button.text = "Try again  ▶ Watch ad"
	continue_note.text = ("The ad was closed before the end, so no reward was given." if had_ad
		else "No ad is available right now. Check your connection, or start a new round.")
	continue_note.visible = true
