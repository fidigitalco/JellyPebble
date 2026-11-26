extends Node
## Local, offline persistence. Writes JSON atomically (tmp file + rename) and
## keeps a .bak copy so a corrupted write never wipes progress.

signal data_changed
signal setting_changed(key: String, value: Variant)

const SAVE_DIR := "user://"
const SAVE_VERSION := 1

var SAVE_FILE := "jellypebble_save.json"
var TMP_FILE := "jellypebble_save.tmp"
var BAK_FILE := "jellypebble_save.bak"

var data: Dictionary = {}


func _ready() -> void:
	load_data()


func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"best_score": 0,
		"levels": {
			"unlocked": 1,        # highest level the player may start
			"completed": {},      # "id" -> best score in that level
		},
		"classic_save": {},       # in-progress classic round, {} when none
		"coins": 100,             # small welcome gift
		"boosters": {"hammer": 1, "shuffle": 1, "upgrade": 1},
		"daily": {"last_claim": "", "index": 0, "total": 0, "ad_bonus_date": ""},
		"ad_boosters": {"date": "", "count": 0},
		"challenge": {"date": "", "id": "", "progress": 0, "done": false},
		"achievements": {},       # id -> true once unlocked (reward already paid)
		"cosmetics": {
			"owned": ["skin_classic", "jar_glass", "bg_cream", "fx_splash"],
			"selected": {"skin": "skin_classic", "jar": "jar_glass", "bg": "bg_cream", "fx": "fx_splash"},
		},
		"tutorial": {"drop": false, "merge": false, "danger": false, "booster": false},
		"stats": {
			"games_played": 0,
			"total_merges": 0,
			"chains": 0,
			"best_chain": 0,
			"max_level": 1,
		},
		"settings": {
			"music": true,
			"sfx": true,
			"vibration": true,
		},
	}


func load_data() -> void:
	var loaded := _read_json(SAVE_DIR + SAVE_FILE)
	if loaded.is_empty():
		loaded = _read_json(SAVE_DIR + BAK_FILE)
	data = _merge_defaults(default_data(), loaded)


func save_data() -> bool:
	var json := JSON.stringify(data, "\t")
	var tmp := FileAccess.open(SAVE_DIR + TMP_FILE, FileAccess.WRITE)
	if tmp == null:
		push_error("SaveManager: cannot open temp file (%s)" % FileAccess.get_open_error())
		return false
	tmp.store_string(json)
	tmp.close()

	var main := SAVE_DIR + SAVE_FILE
	if FileAccess.file_exists(main):
		DirAccess.copy_absolute(main, SAVE_DIR + BAK_FILE)
		DirAccess.remove_absolute(main)
	var err := DirAccess.rename_absolute(SAVE_DIR + TMP_FILE, main)
	if err != OK:
		push_error("SaveManager: rename failed (%s)" % err)
		return false
	data_changed.emit()
	return true


## Redirects storage to separate files (tests use this so they never touch real progress).
func use_storage_prefix(prefix: String) -> void:
	SAVE_FILE = prefix + "_save.json"
	TMP_FILE = prefix + "_save.tmp"
	BAK_FILE = prefix + "_save.bak"
	load_data()


## Wipes all progress (used by tests and a future "reset progress" setting).
func reset_all() -> void:
	data = default_data()
	save_data()


# ---------------------------------------------------------------- accessors

func get_best_score() -> int:
	return int(data.get("best_score", 0))


## Returns true when the score is a new record.
func submit_classic_score(score: int) -> bool:
	if score > get_best_score():
		data["best_score"] = score
		save_data()
		return true
	return false


# ---- level progression

func get_unlocked_level() -> int:
	return int(data["levels"].get("unlocked", 1))


func is_level_unlocked(id: int) -> bool:
	return id >= 1 and id <= get_unlocked_level()


func is_level_completed(id: int) -> bool:
	return data["levels"]["completed"].has(str(id))


func completed_count() -> int:
	return data["levels"]["completed"].size()


## Marks a level complete and unlocks the next one. Returns true on first clear.
func complete_level(id: int, score: int, total_levels: int) -> bool:
	var completed: Dictionary = data["levels"]["completed"]
	var key := str(id)
	var first := not completed.has(key)
	completed[key] = maxi(int(completed.get(key, 0)), score)
	data["levels"]["unlocked"] = clampi(maxi(get_unlocked_level(), id + 1), 1, total_levels)
	save_data()
	return first


## The level the big Play button should start: first uncompleted unlocked level.
func next_level_to_play(total_levels: int) -> int:
	for id in range(1, get_unlocked_level() + 1):
		if not is_level_completed(id):
			return id
	return mini(get_unlocked_level(), total_levels)


# ---- classic in-progress round

func has_classic_save() -> bool:
	var cs: Dictionary = data.get("classic_save", {})
	return cs.has("board")


func get_classic_save() -> Dictionary:
	return data.get("classic_save", {})


func set_classic_save(state: Dictionary) -> void:
	data["classic_save"] = state
	save_data()


func clear_classic_save() -> void:
	if has_classic_save():
		data["classic_save"] = {}
		save_data()


func add_stat(key: String, amount: int = 1) -> void:
	data["stats"][key] = int(data["stats"].get(key, 0)) + amount


func tutorial_seen(key: String) -> bool:
	return bool(data["tutorial"].get(key, false))


func mark_tutorial(key: String) -> void:
	if not tutorial_seen(key):
		data["tutorial"][key] = true
		save_data()


func get_setting(key: String, fallback: Variant = null) -> Variant:
	return data["settings"].get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save_data()
	setting_changed.emit(key, value)


# ---------------------------------------------------------------- internals

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed
	push_warning("SaveManager: %s is corrupted, ignoring" % path)
	return {}


## Recursively fills missing keys from defaults; keeps saved values otherwise.
func _merge_defaults(defaults: Dictionary, saved: Dictionary) -> Dictionary:
	var out := defaults.duplicate(true)
	for key in saved.keys():
		if out.has(key) and out[key] is Dictionary and saved[key] is Dictionary:
			out[key] = _merge_defaults(out[key], saved[key])
		else:
			out[key] = saved[key]
	return out
