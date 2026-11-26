class_name TutorialOverlay
extends Control
## First-time hints. Never blocks input: the player plays through it.

var _hand: UiKit.IconGlyph
var _card: PanelContainer
var _label: Label
var _hand_tween: Tween
var _hide_timer: SceneTreeTimer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hand = UiKit.IconGlyph.new()
	_hand.icon = "hand"
	_hand.color = Palette.INK
	_hand.size = Vector2(110, 110)
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.visible = false
	add_child(_hand)

	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.card_style(Palette.INK, 30)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_card.add_theme_stylebox_override("panel", sb)
	_label = UiKit.label("", 28, Color.WHITE)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(520, 0)
	_card.add_child(_label)
	_card.visible = false
	add_child(_card)


## Hand sweeps between two screen points to demonstrate drag-and-release.
func show_drag(from: Vector2, to: Vector2, text: String, card_y: float) -> void:
	_hand.visible = true
	_hand.position = from - Vector2(30, 10)
	if _hand_tween:
		_hand_tween.kill()
	_hand_tween = create_tween().set_loops()
	_hand_tween.tween_property(_hand, "position", to - Vector2(30, 10), 1.1).set_trans(Tween.TRANS_SINE)
	_hand_tween.tween_property(_hand, "scale", Vector2(0.85, 0.85), 0.15)
	_hand_tween.tween_property(_hand, "scale", Vector2.ONE, 0.2)
	_hand_tween.tween_property(_hand, "position", from - Vector2(30, 10), 1.1).set_trans(Tween.TRANS_SINE)
	_show_card(text, card_y, 0.0)


## Text-only hint; seconds <= 0 keeps it until hide_all().
func show_hint(text: String, card_y: float, seconds: float = 4.0) -> void:
	_hand.visible = false
	if _hand_tween:
		_hand_tween.kill()
	_show_card(text, card_y, seconds)


func hide_all() -> void:
	_hand.visible = false
	if _hand_tween:
		_hand_tween.kill()
	_card.visible = false


func is_showing() -> bool:
	return _card.visible


func _show_card(text: String, card_y: float, seconds: float) -> void:
	_label.text = text
	_card.visible = true
	_card.modulate.a = 0.0
	await get_tree().process_frame
	_card.reset_size()
	_card.position = Vector2((size.x - _card.size.x) / 2.0, card_y)
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.25)
	if seconds > 0.0:
		var my_text := text
		await get_tree().create_timer(seconds).timeout
		if is_instance_valid(self) and _label.text == my_text:
			_card.visible = false
