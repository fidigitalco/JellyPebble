class_name Support
extends RefCounted
## Telegram support bot. The bot's username comes from Project Settings →
## support/telegram/bot_username (without "@", e.g. example_support_bot); it
## is never written in code. Empty or not a valid Telegram username = no
## support link, and the "Telegram support" button in Settings is hidden.

const SETTING := "support/telegram/bot_username"
const START := "jellypebble"
const LABEL := "Telegram support"

static var _username := RegEx.create_from_string("^[A-Za-z][A-Za-z0-9_]{3,31}$")


## https://t.me/<bot>?start=jellypebble, or "" when the username is empty or invalid.
static func telegram_url(raw: Variant = null) -> String:
	if raw == null:
		raw = ProjectSettings.get_setting(SETTING, "")
	var username := str(raw).strip_edges().trim_prefix("@")
	if _username.search(username) == null:
		return ""
	return "https://t.me/%s?start=%s" % [username, START]


## Opens the support chat: Telegram (or the browser) on a phone, a new browser
## tab on web exports.
static func open_telegram(url: String = "") -> void:
	if url == "":
		url = telegram_url()
	if url != "":
		OS.shell_open(url)
