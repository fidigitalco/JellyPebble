extends Node
## Plays every level with a simple greedy bot to sanity-check difficulty.
##   godot --headless --fixed-fps 60 res://tests/level_bot.tscn [-- from=1 to=60 jitter=<seed>]
## For a stable difficulty estimate run each level in its own process with a few
## jitter seeds: tools/level_report.sh
## A human plans better than this bot; a level the bot clears is comfortably
## winnable, a level it fails is flagged for a closer look (not necessarily broken).

const GameScene := preload("res://scenes/game/game.tscn")
const MAX_DROPS_UNLIMITED := 220

var _jitter := RandomNumberGenerator.new()
var _jitter_px := 0.0


func _ready() -> void:
	SaveManager.use_storage_prefix("bot")
	SaveManager.reset_all()
	var from := 1
	var to := LevelDB.count()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from="): from = int(a.substr(5))
		if a.begins_with("to="): to = int(a.substr(3))
		if a.begins_with("jitter="):
			_jitter.seed = int(a.substr(7))
			_jitter_px = 8.0
	var wins := 0
	for id in range(from, to + 1):
		var res: Dictionary = await _play(LevelDB.get_level(id))
		if res["won"]:
			wins += 1
		print("L%02d %-11s target=%-5d limit=%-3d -> %s drops=%d score=%d best_lvl=%d chain=%d" % [
			id, res["type"], res["target"], res["limit"], "WIN " if res["won"] else "FAIL(%s)" % res["why"],
			res["drops"], res["score"], res["lvl"], res["chain"]])
	print("bot cleared %d / %d" % [wins, to - from + 1])
	SaveManager.reset_all()
	get_tree().quit()


func _play(def: Dictionary) -> Dictionary:
	SaveManager.data["levels"]["unlocked"] = 60
	var g: Game = GameScene.instantiate()
	g.configure_level(def)
	add_child(g)
	await get_tree().physics_frame
	var why := ""
	while g.state == Game.State.PLAYING:
		if g.objective.out_of_drops():
			await get_tree().physics_frame
			continue
		if g.drops >= MAX_DROPS_UNLIMITED:
			why = "bot cap"
			break
		g.drop_at(_choose_x(g) + _jitter.randf_range(-_jitter_px, _jitter_px))
		for f in 28:
			await get_tree().physics_frame
			if g.state != Game.State.PLAYING:
				break
	if why == "" and g.state != Game.State.WON:
		why = "drops" if g.objective.out_of_drops() else "overflow"
	var res := {
		"won": g.state == Game.State.WON, "why": why, "drops": g.drops, "score": g.score,
		"lvl": g.objective.highest_level, "chain": g.objective.best_chain,
		"type": g.objective.type, "target": g.objective.target, "limit": g.objective.max_drops,
	}
	get_tree().paused = false
	remove_child(g)
	g.queue_free()
	await get_tree().physics_frame
	return res


func _surface(g: Game, x: float) -> float:
	var top := Game.INNER.end.y
	for p in g.pebbles:
		var dx := absf(p.position.x - x)
		if dx < p.radius:
			top = minf(top, p.position.y - sqrt(p.radius * p.radius - dx * dx))
	return top


func _choose_x(g: Game) -> float:
	var lvl := g.current_level
	var r := PebbleDefs.radius(lvl)
	# 1) land on an exposed pebble of the same level
	var best_x := -1.0
	var best_score := INF
	for p in g.pebbles:
		if p.level != lvl:
			continue
		var s := _surface(g, p.position.x)
		if absf(s - (p.position.y - p.radius)) < 6.0 and p.position.y < best_score + 9999.0:
			var sc := p.position.y
			if sc < best_score:
				best_score = sc
				best_x = p.position.x
	if best_x >= 0.0:
		return best_x
	# 2) otherwise the deepest column (keeps the stack flat)
	var deepest := Game.INNER.get_center().x
	var deepest_y := -INF
	var x := Game.INNER.position.x + r
	while x <= Game.INNER.end.x - r:
		var s := _surface(g, x)
		if s > deepest_y + 1.0:
			deepest_y = s
			deepest = x
		x += 12.0
	return deepest
