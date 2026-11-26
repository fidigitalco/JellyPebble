extends Node
## Central AdManager. Gameplay never talks to the AdMob plugin directly; it
## calls Ads.show_rewarded(placement, on_reward, on_closed).
##
## Guarantees for callers:
##  - on_reward(placement) is called only when the SDK reports the user EARNED
##    the reward, and at most once per show.
##  - on_closed(earned: bool) is always called exactly once, including when no
##    ad is available, loading failed, or the ad failed to show. The game can
##    never get stuck waiting on an ad.
##
## Providers:
##  - "admob": real Google Mobile Ads via the Poing Studios plugin (iOS/Android)
##  - "dev":   desktop/editor fallback that shows a clearly labelled SIMULATED
##             ad so every reward flow can be tested without a phone
##  - "none":  ads unavailable (e.g. store build without an ad unit id)

signal rewarded_availability_changed(available: bool)

const RETRY_DELAYS := [5.0, 15.0, 30.0, 60.0]

var provider := "none"
var consent_ready := false
var _rewarded: Object = null          # RewardedAd (plugin) when loaded
var _current_ad: Object = null        # RewardedAd currently on screen
var _selftest_done := false
var _loading := false
var _retry_index := 0
var _showing := false
var _last_closed_ms := -100000
var _pending_reward: Callable
var _pending_closed: Callable
var _earned := false
var _placement := ""
var _dev_overlay: CanvasLayer

## Tests: "complete" | "skip" | "fail" makes the dev provider answer instantly.
var dev_auto_result := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var os_name := OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		provider = "admob" if AdConfig.rewarded_unit_id() != "" else "none"
		if provider == "admob":
			_start_consent_then_init.call_deferred()
		else:
			push_warning("Ads: no rewarded ad unit id for %s in this build" % os_name)
	else:
		provider = "dev"
		consent_ready = true


## Dev builds only: console + user://ads_debug.log (pull it from a device with
## `xcrun devicectl device copy from --domain-type appDataContainer ...`).
func _log(msg: String) -> void:
	if AdConfig.is_store_build():
		return
	print("[Ads] ", msg)
	var f := FileAccess.open("user://ads_debug.log", FileAccess.READ_WRITE if FileAccess.file_exists("user://ads_debug.log") else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line("%s %s" % [Time.get_time_string_from_system(), msg])
		f.close()


# ------------------------------------------------------------------ public API

## False when this build has no rewarded ad unit (e.g. a store build before the
## production id is set). UI hides every "Watch ad" button in that case.
func ads_enabled() -> bool:
	return provider != "none"


func is_rewarded_available() -> bool:
	match provider:
		"dev": return true
		"admob": return _rewarded != null and not _showing
	return false


## Shows a rewarded ad. See the class docs for the callback guarantees.
func show_rewarded(placement: String, on_reward: Callable, on_closed: Callable = Callable()) -> void:
	Analytics.track("rewarded_ad_offered", {"placement": placement})
	if _showing or Time.get_ticks_msec() - _last_closed_ms < int(AdConfig.MIN_SECONDS_BETWEEN_ADS * 1000.0):
		_call_closed(on_closed, false)
		return
	if not is_rewarded_available():
		Analytics.track("rewarded_ad_failed", {"placement": placement, "reason": "unavailable"})
		_call_closed(on_closed, false)
		_load_rewarded()
		return
	_showing = true
	_earned = false
	_placement = placement
	_pending_reward = on_reward
	_pending_closed = on_closed
	Audio.set_ad_muted(true)
	match provider:
		"dev": _show_dev()
		"admob": _show_admob()


func privacy_options_required() -> bool:
	if provider != "admob":
		return false
	var status = UserMessagingPlatform.consent_information.get_privacy_options_requirement_status()
	return status == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options() -> void:
	if provider != "admob":
		return
	UserMessagingPlatform.show_privacy_options_form(_on_privacy_form_dismissed)


# ------------------------------------------------------------------ completion

func _reward_earned() -> void:
	if _earned or not _showing:
		return
	_earned = true
	Analytics.track("rewarded_ad_completed", {"placement": _placement})
	if _pending_reward.is_valid():
		_pending_reward.call(_placement)


func _finish(reason: String = "") -> void:
	if not _showing:
		return
	_showing = false
	_last_closed_ms = Time.get_ticks_msec()
	Audio.set_ad_muted(false)
	if not _earned:
		Analytics.track("rewarded_ad_failed", {"placement": _placement, "reason": reason if reason != "" else "skipped"})
	var cb := _pending_closed
	_pending_reward = Callable()
	_pending_closed = Callable()
	_call_closed(cb, _earned)
	if provider == "admob":
		_load_rewarded()
	rewarded_availability_changed.emit(is_rewarded_available())


func _call_closed(cb: Callable, earned: bool) -> void:
	if cb.is_valid():
		cb.call_deferred(earned)


# ------------------------------------------------------------------ AdMob provider

## NOTE: the plugin keeps consent / init callbacks in STATIC variables. GDScript
## lambdas stored there crash Godot while the app terminates (lambda destructor
## runs after the script mutex is gone). So only bound methods are passed to
## those APIs, and the references are cleared in _exit_tree().
func _start_consent_then_init() -> void:
	var params := ConsentRequestParameters.new()
	params.tag_for_under_age_of_consent = false
	UserMessagingPlatform.consent_information.update(params, _on_consent_updated, _on_consent_update_failed)


func _on_consent_updated() -> void:
	var info := UserMessagingPlatform.consent_information
	if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_consent_form_loaded, _on_consent_form_failed)
	else:
		_init_sdk()


func _on_consent_update_failed(e: FormError) -> void:
	# no message configured / offline: initialise anyway (non-personalised outside EEA)
	_log("consent update failed: %s" % (e.message if e else "?"))
	_init_sdk()


func _on_consent_form_loaded(form: ConsentForm) -> void:
	form.show(_on_consent_form_dismissed)


func _on_consent_form_failed(e: FormError) -> void:
	_log("consent form failed: %s" % (e.message if e else "?"))
	_init_sdk()


func _on_consent_form_dismissed(_e: FormError) -> void:
	_init_sdk()


func _on_privacy_form_dismissed(_e: FormError) -> void:
	pass


func _init_sdk() -> void:
	if consent_ready:
		return
	consent_ready = true
	_log("consent done (status %s), initializing SDK" % UserMessagingPlatform.consent_information.get_consent_status())
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = _on_sdk_initialized
	MobileAds.initialize(listener)


func _on_sdk_initialized(_status: InitializationStatus) -> void:
	_log("SDK initialized")
	_load_rewarded()


func _exit_tree() -> void:
	if provider != "admob":
		return
	# drop every callable the plugin holds statically (see note above)
	MobileAds._current_on_initialization_complete_listener = null
	UserMessagingPlatform._on_consent_form_load_success_listener_callback = null
	UserMessagingPlatform._on_consent_form_load_failure_listener_callback = null
	UserMessagingPlatform._on_privacy_options_form_dismissed_callback = null
	UserMessagingPlatform.active_consent_form = null
	var info := UserMessagingPlatform.consent_information
	info._on_consent_info_updated_success_callback = null
	info._on_consent_info_updated_failure_callback = null
	if _rewarded:
		_rewarded.destroy()
		_rewarded = null
	_release_current_ad()


func _load_rewarded() -> void:
	if provider != "admob" or not consent_ready or _loading or _rewarded != null:
		return
	_loading = true
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = _on_rewarded_loaded
	cb.on_ad_failed_to_load = _on_rewarded_failed
	RewardedAdLoader.new().load(AdConfig.rewarded_unit_id(), AdRequest.new(), cb)


func _on_rewarded_loaded(ad: RewardedAd) -> void:
	_loading = false
	_retry_index = 0
	_rewarded = ad
	_log("rewarded loaded (%s)" % AdConfig.rewarded_unit_id())
	rewarded_availability_changed.emit(true)
	# Dev-only device self test: launch with env JP_AD_SELFTEST=1 to show the
	# first loaded ad automatically and log the reward / close callbacks.
	if not AdConfig.is_store_build() and OS.get_environment("JP_AD_SELFTEST") == "1" and not _selftest_done:
		_selftest_done = true
		show_rewarded("selftest",
			func(p: String) -> void: _log("SELFTEST reward earned (%s)" % p),
			func(earned: bool) -> void: _log("SELFTEST closed, earned=%s" % earned))


func _on_rewarded_failed(err: LoadAdError) -> void:
	_loading = false
	_log("rewarded failed to load: %s" % (err.message if err else "?"))
	var delay: float = RETRY_DELAYS[mini(_retry_index, RETRY_DELAYS.size() - 1)]
	_retry_index += 1
	get_tree().create_timer(delay, true, false, true).timeout.connect(_load_rewarded)


func _show_admob() -> void:
	_current_ad = _rewarded
	_rewarded = null
	var fs := FullScreenContentCallback.new()
	fs.on_ad_dismissed_full_screen_content = _on_ad_dismissed
	fs.on_ad_failed_to_show_full_screen_content = _on_ad_failed_to_show
	_current_ad.full_screen_content_callback = fs
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = _on_user_earned_reward
	_current_ad.show(listener)


func _on_user_earned_reward(item: RewardedItem) -> void:
	_log("SDK user earned reward: %s x%s" % [item.type if item else "?", item.amount if item else "?"])
	_reward_earned.call_deferred()


func _on_ad_dismissed() -> void:
	_log("ad dismissed")
	_release_current_ad()
	_finish.call_deferred()


func _on_ad_failed_to_show(err: AdError) -> void:
	_log("ad failed to show: %s" % (err.message if err else "?"))
	_release_current_ad()
	_finish.call_deferred("show_failed")


func _release_current_ad() -> void:
	if _current_ad:
		_current_ad.destroy()
		_current_ad = null


# ------------------------------------------------------------------ dev provider

func _show_dev() -> void:
	match dev_auto_result:
		"complete":
			_reward_earned()
			_finish.call_deferred()
			return
		"skip":
			_finish.call_deferred("skipped")
			return
		"fail":
			_finish.call_deferred("show_failed")
			return
	_dev_overlay = DevAdOverlay.new()
	_dev_overlay.completed.connect(func() -> void: _reward_earned())
	_dev_overlay.closed.connect(func() -> void:
		_dev_overlay = null
		_finish())
	add_child(_dev_overlay)
