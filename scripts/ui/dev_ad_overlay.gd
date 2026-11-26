class_name DevAdOverlay
extends CanvasLayer
## Desktop/editor stand-in for a rewarded ad. Clearly labelled as simulated so
## nobody mistakes it for a working ad integration. Never used on iOS/Android.

signal completed   ## reward earned (timer finished)
signal closed

const DURATION := 3.0

var _t := 0.0
var _done := false
var _bar: ProgressBar
var _close: Button
var _status: Label


func _ready() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.12, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(560, 0)
	v.add_theme_constant_override("separation", 22)
	center.add_child(v)
	v.add_child(UiKit.label("SIMULATED AD", 44, Palette.GOLD))
	v.add_child(UiKit.label("Desktop development fallback.\nReal AdMob ads run on iOS / Android.", 24, Color(1, 1, 1, 0.75)))
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.max_value = DURATION
	v.add_child(_bar)
	_status = UiKit.label("Watch to earn the reward…", 26, Color.WHITE)
	v.add_child(_status)
	_close = UiKit.button("Close (skip, no reward)", Palette.CARD, Color("#ead9d6"), 26, Vector2(0, 84), 26)
	_close.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	v.add_child(_close)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_bar.value = _t
	if _t >= DURATION:
		_done = true
		_status.text = "Reward earned!"
		_close.text = "Close"
		completed.emit()
