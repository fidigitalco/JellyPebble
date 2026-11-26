class_name BoosterOfferPanel
extends OverlayPanel
## Shown when the player taps a booster they have none of.

signal closed

const DESCRIPTIONS := {
	"hammer": "Smash any one pebble.",
	"shuffle": "Rearrange every pebble in the jar.",
	"upgrade": "Grow one pebble by a level.",
}

var kind := ""
var _icon: UiKit.IconGlyph
var _title: Label
var _desc: Label
var _buy: Button
var _wallet: CoinPill
var _ad: Button


func _ready() -> void:
	_icon = UiKit.IconGlyph.new()
	_icon.custom_minimum_size = Vector2(110, 110)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.color = Palette.PRIMARY
	content.add_child(_icon)
	_title = UiKit.label("", 50, Palette.INK)
	content.add_child(_title)
	_desc = UiKit.label("", 28, Palette.INK_SOFT)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_desc)
	_wallet = CoinPill.new()
	_wallet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_wallet)
	spacer(6)
	_buy = UiKit.button("", Palette.MINT, Palette.MINT_DARK, 34, Vector2(0, 100))
	_buy.pressed.connect(_on_buy)
	content.add_child(_buy)
	_ad = UiKit.button("", Palette.ACCENT, Palette.ACCENT_DARK, 30, Vector2(0, 92))
	_ad.pressed.connect(_on_ad)
	content.add_child(_ad)
	var cancel := UiKit.button("Not now", Palette.CARD, Color("#ead9d6"), 30, Vector2(0, 88))
	cancel.pressed.connect(_finish)
	content.add_child(cancel)


func show_offer(p_kind: String) -> void:
	kind = p_kind
	_icon.icon = kind
	_icon.queue_redraw()
	_title.text = L.t(Progress.BOOSTER_NAMES[kind])
	_desc.text = L.t(DESCRIPTIONS[kind])
	var price: int = Progress.BOOSTER_PRICES[kind]
	var affordable := Progress.coins() >= price
	_buy.text = L.f("Buy for %d coins", price) if affordable else L.f("Need %d coins", price)
	_buy.disabled = not affordable
	var left := Progress.booster_ads_left_today()
	_ad.visible = left > 0 and Ads.ads_enabled()
	_ad.disabled = false
	_ad.text = L.f("Free  ▶ Watch ad  (%d left today)", left)
	open()


func _on_buy() -> void:
	if Progress.buy_booster(kind):
		Toasts.show_toast(kind, L.f("+1 %s", L.t(Progress.BOOSTER_NAMES[kind])))
		_finish()


func _finish() -> void:
	close()
	closed.emit()


func _on_ad() -> void:
	_ad.disabled = true
	var k := kind
	Ads.show_rewarded("booster",
		func(_p: String) -> void:
			if Progress.grant_booster_from_ad(k):
				Toasts.show_toast(k, L.f("+1 %s", L.t(Progress.BOOSTER_NAMES[k]))),
		func(earned: bool) -> void:
			if earned:
				_finish()
			else:
				_ad.disabled = false
				_ad.text = "No ad right now - try again")
