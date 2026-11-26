class_name LevelDB
extends RefCounted
## Loads handcrafted levels from res://data/levels.json.
## Add levels by editing the JSON only; no engine changes needed.

const PATH := "res://data/levels.json"

static var _levels: Array = []


static func all() -> Array:
	if _levels.is_empty():
		_load()
	return _levels


static func count() -> int:
	return all().size()


static func get_level(id: int) -> Dictionary:
	var levels := all()
	if id < 1 or id > levels.size():
		return {}
	return levels[id - 1]


static func _load() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("LevelDB: cannot open %s" % PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary and parsed.get("levels") is Array):
		push_error("LevelDB: invalid levels file")
		return
	var out: Array = []
	for d in parsed["levels"]:
		var errors := validate(d)
		if not errors.is_empty():
			push_error("LevelDB: level %s invalid: %s" % [d.get("id", "?"), errors])
			continue
		out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	_levels = out


## Returns a list of problems (empty = valid).
static func validate(d: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	if int(d.get("id", 0)) < 1:
		errs.append("missing id")
	var goal: Variant = d.get("goal")
	if not goal is Dictionary:
		errs.append("missing goal")
		return errs
	var type := str(goal.get("type", ""))
	if not type in LevelObjective.TYPES:
		errs.append("unknown goal type '%s'" % type)
	var target := int(goal.get("target", 0))
	if target < 1:
		errs.append("bad target")
	if type == "reach_level" and not PebbleDefs.is_valid(target):
		errs.append("reach_level target out of range")
	var spawn_max := int(d.get("spawn_max", 5))
	if spawn_max < 1 or spawn_max > 5:
		errs.append("spawn_max must be 1..5")
	for p in d.get("board", []):
		if not PebbleDefs.is_valid(int(p.get("level", 0))):
			errs.append("board pebble has invalid level")
	return errs
