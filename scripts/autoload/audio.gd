extends Node
## Sound effects and music. Uses separate Music / SFX buses so the Settings
## toggles mute them independently. Sounds are preloaded once; playback uses a
## small round-robin pool so overlapping merges never cut each other off.

const SFX_NAMES := [
	"drop", "chain", "levelup", "click", "coin", "gameover", "victory", "smash", "booster",
	"merge_1", "merge_2", "merge_3", "merge_4", "merge_5",
	"merge_6", "merge_7", "merge_8", "merge_9", "merge_10",
]
const POOL_SIZE := 10
const MUSIC_DB := -9.0

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for n in SFX_NAMES:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
		else:
			push_warning("Audio: missing %s" % path)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = MUSIC_DB
	_music.stream = load("res://assets/audio/music_loop.wav")
	add_child(_music)

	_apply_settings()
	SaveManager.setting_changed.connect(func(_k: String, _v: Variant) -> void: _apply_settings())
	Progress.coins_changed.connect(func(_t: int) -> void: play("coin", 0.0, 0.12))
	if not DisplayServer.get_name() == "headless":
		_music.play()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


var _ad_muted := false


func _apply_settings() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), _ad_muted or not bool(SaveManager.get_setting("music", true)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), _ad_muted or not bool(SaveManager.get_setting("sfx", true)))


## Silences game audio while a full-screen ad plays.
func set_ad_muted(muted: bool) -> void:
	_ad_muted = muted
	_apply_settings()


## Plays a sound. pitch_jitter adds small random variation so repeats feel
## natural; min_gap (s) throttles rapid repeats of the same sound.
func play(sound: String, pitch_jitter: float = 0.0, min_gap: float = 0.0, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _streams.has(sound):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if min_gap > 0.0 and now - float(_last_played.get(sound, -100.0)) < min_gap:
		return
	_last_played[sound] = now
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = _streams[sound]
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	p.volume_db = volume_db
	p.play()


func play_merge(level: int) -> void:
	play("merge_%d" % clampi(level, 1, PebbleDefs.MAX_LEVEL), 0.02)


func is_music_playing() -> bool:
	return _music.playing
