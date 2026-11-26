class_name LevelObjective
extends RefCounted
## Pure objective tracking for Level Mode (no scene dependencies; unit tested).
##
## Supported "goal.type" values (see data/levels.json):
##   score        reach goal.target points
##   reach_level  create a pebble of level goal.target
##   merges       complete goal.target merges
##   chain        perform a chain of depth goal.target

const TYPES := ["score", "reach_level", "merges", "chain"]

var type := "score"
var target := 1
var max_drops := 0          ## 0 = unlimited
var score := 0
var merges := 0
var best_chain := 0
var highest_level := 1
var drops := 0


func _init(def: Dictionary = {}) -> void:
	var goal: Dictionary = def.get("goal", {})
	type = str(goal.get("type", "score"))
	target = int(goal.get("target", 1))
	max_drops = int(def.get("max_drops", 0))


func on_drop(level: int) -> void:
	drops += 1
	highest_level = maxi(highest_level, level)


func on_merge(new_level: int, chain_depth: int) -> void:
	merges += 1
	best_chain = maxi(best_chain, chain_depth)
	highest_level = maxi(highest_level, new_level)


func on_score(value: int) -> void:
	score = value


## Pebbles already on the board at level start count toward reach_level.
func on_board_level(level: int) -> void:
	highest_level = maxi(highest_level, level)


func current() -> int:
	match type:
		"score": return score
		"reach_level": return highest_level
		"merges": return merges
		"chain": return best_chain
	return 0


func is_complete() -> bool:
	return current() >= target


func has_move_limit() -> bool:
	return max_drops > 0


func drops_left() -> int:
	return maxi(max_drops - drops, 0) if has_move_limit() else -1


func out_of_drops() -> bool:
	return has_move_limit() and drops >= max_drops


func progress_ratio() -> float:
	if type == "reach_level":
		return 1.0 if is_complete() else 0.0
	return clampf(float(current()) / float(maxi(target, 1)), 0.0, 1.0)


## Short text for the HUD chip.
func short_text() -> String:
	match type:
		"score": return "%d / %d" % [mini(score, target), target]
		"reach_level": return L.t("Make it!") if not is_complete() else L.t("Done!")
		"merges": return L.f("%d / %d merges", [mini(merges, target), target])
		"chain": return L.f("Chain ×%d", target)
	return ""


## Sentence used on level intro / result cards.
func describe(include_limit: bool = true) -> String:
	var s := ""
	match type:
		"score": s = L.f("Score %d points", target)
		"reach_level": s = L.f("Create a %s", PebbleDefs.display_name(target))
		"merges": s = L.f("Make %d merges", target)
		"chain": s = L.f("Make a chain of %d merges", target)
	if include_limit and has_move_limit():
		s = L.f("%s in %d drops", [s, max_drops])
	return s
