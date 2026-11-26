extends Node
## Analytics abstraction. No provider is bundled, so events are dropped unless
## a provider is registered AND the player has consented. No personal data is
## ever attached; events carry only gameplay values.
##
## To add a provider later (e.g. Firebase via a native plugin):
##   Analytics.set_provider(func(event: String, params: Dictionary) -> void: ...)

var _provider: Callable
var consent_granted := false
var debug_log := false     ## print events in debug builds when enabled


func set_provider(provider: Callable) -> void:
	_provider = provider


func track(event: String, params: Dictionary = {}) -> void:
	if debug_log and OS.is_debug_build():
		print("[analytics] ", event, " ", params)
	if _provider.is_valid() and consent_granted:
		_provider.call(event, params)
