extends Node
## Headless test suite. Run with:
##   godot --headless --fixed-fps 60 res://tests/test_runner.tscn
## Exit code 0 = all passed.

const GameScene := preload("res://scenes/game/game.tscn")

var _passed := 0
var _failed := 0
var _current := ""


func _ready() -> void:
	SaveManager.use_storage_prefix("test")
	SaveManager.reset_all()
	Progress.date_override = "2026-03-10"
	await _run_all()
	print("\n==== %d passed, %d failed ====" % [_passed, _failed])
	SaveManager.reset_all()
	get_tree().quit(1 if _failed > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("  FAIL [%s] %s" % [_current, msg])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run_all() -> void:
	for t in [
		"test_resolver_same_level",
		"test_resolver_different_levels",
		"test_resolver_one_merge_per_pebble",
		"test_resolver_order_independent",
		"test_spawn_roll_range",
		"test_two_identical_merge",
		"test_different_do_not_merge",
		"test_chain_merge",
		"test_max_level_merge",
		"test_drop_and_cooldown",
		"test_danger_triggers_game_over",
		"test_danger_grace_for_new_pebbles",
		"test_restart_resets",
		"test_best_score_saved",
		"test_snapshot_roundtrip",
		"test_pebbles_stay_in_jar",
		"test_objective_logic",
		"test_level_db_valid",
		"test_level_progression_saved",
		"test_level_win_flow",
		"test_level_out_of_drops",
		"test_level_board_and_seed",
		"test_classic_resume",
		"test_corrupt_save_recovers",
		"test_router_smoke",
		"test_coins_wallet",
		"test_daily_rules",
		"test_daily_claim_flow",
		"test_daily_challenge",
		"test_achievements_once",
		"test_cosmetics_shop",
		"test_level_and_classic_coins",
		"test_booster_hammer",
		"test_booster_upgrade",
		"test_booster_shuffle",
		"test_booster_offer_when_empty",
		"test_shop_and_home_screens",
		"test_audio_assets_and_mute",
		"test_tutorial_flow",
		"test_level_intro",
		"test_ads_reward_contract",
		"test_continue_rescues_board",
		"test_continue_not_granted_on_skip",
		"test_continue_out_of_drops",
		"test_continue_no_double_coins",
		"test_ad_placement_limits",
		"test_ads_disabled_hides_buttons",
		"test_i18n_basics",
		"test_i18n_coverage",
		"test_telegram_support",
	]:
		_current = t
		print("- ", t)
		await call(t)


func _new_game() -> Game:
	var g: Game = GameScene.instantiate()
	add_child(g)
	await frames(2)
	g.start_round(1234)
	await frames(1)
	return g


func _free_game(g: Game) -> void:
	get_tree().paused = false
	g.queue_free()
	await frames(2)


# ------------------------------------------------------------- pure logic

func test_resolver_same_level() -> void:
	var r := MergeResolver.resolve([{"a": 1, "b": 2, "level_a": 3, "level_b": 3}])
	check(r.size() == 1 and r[0] == Vector2i(1, 2), "equal levels merge")


func test_resolver_different_levels() -> void:
	var r := MergeResolver.resolve([{"a": 1, "b": 2, "level_a": 3, "level_b": 4}])
	check(r.is_empty(), "different levels never merge")


func test_resolver_one_merge_per_pebble() -> void:
	# pebble 2 touches both 1 and 3: only one merge allowed, lowest pair wins
	var r := MergeResolver.resolve([
		{"a": 2, "b": 3, "level_a": 1, "level_b": 1},
		{"a": 2, "b": 1, "level_a": 1, "level_b": 1},
	])
	check(r.size() == 1, "one merge per pebble")
	check(r.size() == 1 and r[0] == Vector2i(1, 2), "deterministic winner is lowest uid pair")


func test_resolver_order_independent() -> void:
	var c := [
		{"a": 5, "b": 6, "level_a": 2, "level_b": 2},
		{"a": 4, "b": 5, "level_a": 2, "level_b": 2},
		{"a": 7, "b": 8, "level_a": 1, "level_b": 1},
		{"a": 6, "b": 7, "level_a": 3, "level_b": 1},
	]
	var r1 := MergeResolver.resolve(c)
	c.reverse()
	var r2 := MergeResolver.resolve(c)
	check(r1 == r2, "result independent of contact order")
	check(r1 == [Vector2i(4, 5), Vector2i(7, 8)], "expected pairs %s" % [r1])


func test_spawn_roll_range() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ok := true
	for i in 2000:
		var l := PebbleDefs.roll_spawn_level(rng)
		ok = ok and l >= 1 and l <= 5
	check(ok, "spawned levels within 1..5")


# ------------------------------------------------------------- physics board

func test_two_identical_merge() -> void:
	var g := await _new_game()
	var r := PebbleDefs.radius(3)
	g.spawn_pebble(3, Vector2(300, Game.INNER.end.y - r))
	g.spawn_pebble(3, Vector2(300 + r * 2.0 - 2.0, Game.INNER.end.y - r))
	var before := g.score
	await frames(30)
	check(g.pebbles.size() == 1, "two L3 became one (got %d)" % g.pebbles.size())
	check(g.pebbles.size() == 1 and g.pebbles[0].level == 4, "result is level 4")
	check(g.score == before + PebbleDefs.merge_score(4), "score +%d (got %d)" % [PebbleDefs.merge_score(4), g.score - before])
	check(g.merges == 1, "merge counted once")
	await _free_game(g)


func test_different_do_not_merge() -> void:
	var g := await _new_game()
	g.spawn_pebble(2, Vector2(250, Game.INNER.end.y - PebbleDefs.radius(2)))
	g.spawn_pebble(3, Vector2(250 + PebbleDefs.radius(2) + PebbleDefs.radius(3) - 2.0, Game.INNER.end.y - PebbleDefs.radius(3)))
	await frames(60)
	check(g.pebbles.size() == 2, "different levels stay separate")
	check(g.score == 0, "no score")
	await _free_game(g)


func test_chain_merge() -> void:
	var g := await _new_game()
	# an L2 rests on the floor; two L1 merge right next to it -> L2 -> merges into L3
	var r1 := PebbleDefs.radius(1)
	var r2 := PebbleDefs.radius(2)
	g.spawn_pebble(2, Vector2(200, Game.INNER.end.y - r2))
	g.spawn_pebble(1, Vector2(200 - r1 + 1.0, Game.INNER.end.y - r2 * 2.0 - r1 - 30.0))
	g.spawn_pebble(1, Vector2(200 + r1 - 1.0, Game.INNER.end.y - r2 * 2.0 - r1 - 30.0))
	var chains := []
	g.merged.connect(func(l: int, d: int) -> void: chains.append([l, d]))
	await frames(60)
	check(g.pebbles.size() == 1 and g.pebbles[0].level == 3, "chain produced one L3 (got %s)" % [g.get_board_snapshot()])
	check(chains.size() == 2 and chains[1][1] == 2, "second merge is chain x2 (%s)" % [chains])
	await _free_game(g)


func test_max_level_merge() -> void:
	var g := await _new_game()
	var r := PebbleDefs.radius(10)
	g.spawn_pebble(10, Vector2(60 + r, Game.INNER.end.y - r))
	g.spawn_pebble(10, Vector2(60 + r * 3.0 - 2.0, Game.INNER.end.y - r))
	await frames(30)
	check(g.pebbles.is_empty(), "two max pebbles vanish")
	check(g.score >= PebbleDefs.MAX_MERGE_BONUS, "max bonus awarded")
	await _free_game(g)


func test_drop_and_cooldown() -> void:
	var g := await _new_game()
	var lvl := g.current_level
	var nxt := g.next_level
	check(g.drop_at(360), "first drop accepted")
	check(not g.drop_at(360), "second drop blocked by cooldown")
	check(g.pebbles.size() == 1 and g.pebbles[0].level == lvl, "dropped the held level")
	check(g.current_level == nxt, "next becomes current")
	g.request_drop()  # queued during cooldown
	await frames(40)
	check(g.drops == 2, "queued drop executed after cooldown (drops=%d)" % g.drops)
	await _free_game(g)


func test_danger_triggers_game_over() -> void:
	var g := await _new_game()
	var ended := [false]
	g.round_over.connect(func(_s: int) -> void: ended[0] = true)
	# freeze a pebble above the danger line
	var p := g.spawn_pebble(4, Vector2(360, Game.DANGER_Y - 80))
	p.freeze = true
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 10)
	check(ended[0] and g.state == Game.State.OVER, "game over after pebble stays above line")
	check(not g.drop_at(360), "cannot drop after game over")
	await _free_game(g)


func test_danger_grace_for_new_pebbles() -> void:
	var g := await _new_game()
	g.drop_at(360)  # falls through the line normally
	await frames(int(Game.DANGER_LIMIT * 60))
	check(g.state == Game.State.PLAYING, "a falling pebble does not end the round")
	check(g.danger_time == 0.0, "danger timer idle (%.2f, y=%.0f)" % [g.danger_time, g.pebbles[0].position.y])
	await _free_game(g)


func test_restart_resets() -> void:
	var g := await _new_game()
	var p := g.spawn_pebble(4, Vector2(360, Game.DANGER_Y - 80))
	p.freeze = true
	g.score = 500
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 10)
	check(g.state == Game.State.OVER, "precondition: round over")
	g.start_round()
	await frames(2)
	check(g.state == Game.State.PLAYING, "playing again")
	check(g.pebbles.is_empty() and g.pebble_layer.get_child_count() == 0, "board cleared")
	check(g.score == 0 and g.danger_time == 0.0, "score and danger reset")
	check(g.drop_at(360), "can drop after restart")
	await _free_game(g)


func test_best_score_saved() -> void:
	SaveManager.reset_all()
	check(SaveManager.submit_classic_score(321), "first score is a record")
	check(not SaveManager.submit_classic_score(100), "lower score is not")
	SaveManager.load_data()  # simulate app restart
	check(SaveManager.get_best_score() == 321, "best score persisted (got %d)" % SaveManager.get_best_score())


func test_snapshot_roundtrip() -> void:
	var g := await _new_game()
	g.spawn_pebble(5, Vector2(150, 1085))
	g.spawn_pebble(2, Vector2(500, 1115))
	await frames(40)
	var snap := g.get_board_snapshot()
	g.load_board_snapshot(snap)
	await frames(2)
	var levels := []
	for p in g.pebbles:
		levels.append(p.level)
	levels.sort()
	check(levels == [2, 5], "snapshot restores levels (%s)" % [levels])
	g.load_board_snapshot([{"level": 99, "x": 0, "y": 0}, {"level": 3, "x": -500, "y": 5000}])
	await frames(2)
	check(g.pebbles.size() == 1, "invalid snapshot entries are rejected")
	check(g.pebbles.size() == 1 and g.pebbles[0].position.x >= Game.INNER.position.x, "positions clamped inside jar")
	await _free_game(g)


func test_pebbles_stay_in_jar() -> void:
	# stress: many random drops; nothing escapes, nothing vanishes without a merge
	var g := await _new_game()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 40:
		if g.state != Game.State.PLAYING:
			break
		g.drop_at(rng.randf_range(60, 660))
		await frames(32)
	await frames(90)
	var inside := true
	for p in g.pebbles:
		var pos := p.position
		if pos.x < Game.INNER.position.x - 2 or pos.x > Game.INNER.end.x + 2 or pos.y > Game.INNER.end.y + 2:
			inside = false
	check(inside, "all pebbles inside jar")
	# conservation: every drop is either still on board or consumed by merges
	# each merge removes 2 and adds 1 (or removes 2 at max level)
	check(g.pebbles.size() <= g.drops, "no phantom pebbles")
	check(g.pebbles.size() == g.drops - g.merges, "no pebbles vanished unexpectedly (drops=%d merges=%d board=%d)" % [g.drops, g.merges, g.pebbles.size()])
	print("    stress: drops=%d merges=%d board=%d score=%d best_chain=%d state=%d" % [g.drops, g.merges, g.pebbles.size(), g.score, g.best_chain, g.state])
	await _free_game(g)


# ------------------------------------------------------------- phase 2

func test_objective_logic() -> void:
	var o := LevelObjective.new({"goal": {"type": "merges", "target": 2}, "max_drops": 3})
	check(not o.is_complete() and o.drops_left() == 3, "fresh objective")
	o.on_merge(2, 1)
	o.on_merge(3, 2)
	check(o.is_complete(), "merges objective completes")
	for i in 3:
		o.on_drop(1)
	check(o.out_of_drops() and o.drops_left() == 0, "drop limit reached")
	var r := LevelObjective.new({"goal": {"type": "reach_level", "target": 5}})
	r.on_merge(4, 1)
	check(not r.is_complete(), "L4 not enough")
	r.on_merge(5, 1)
	check(r.is_complete(), "reach L5 completes")
	check(not r.has_move_limit() and not r.out_of_drops(), "no limit -> never out of drops")
	var c := LevelObjective.new({"goal": {"type": "chain", "target": 3}})
	c.on_merge(2, 2)
	check(not c.is_complete(), "chain 2 < 3")
	c.on_merge(3, 3)
	check(c.is_complete(), "chain 3 completes")
	var sc := LevelObjective.new({"goal": {"type": "score", "target": 100}})
	sc.on_score(99)
	check(not sc.is_complete(), "99 < 100")
	sc.on_score(100)
	check(sc.is_complete(), "score reached")


func test_level_db_valid() -> void:
	check(LevelDB.count() == 100, "100 levels loaded (got %d)" % LevelDB.count())
	var ids_ok := true
	for i in LevelDB.count():
		var d := LevelDB.get_level(i + 1)
		ids_ok = ids_ok and int(d["id"]) == i + 1 and LevelDB.validate(d).is_empty()
	check(ids_ok, "ids sequential and all valid")
	check(not LevelDB.validate({"id": 1, "goal": {"type": "nope", "target": 1}}).is_empty(), "validator rejects bad type")
	check(not LevelDB.validate({"id": 1, "goal": {"type": "reach_level", "target": 11}}).is_empty(), "validator rejects level 11")
	check(LevelDB.get_level(0).is_empty() and LevelDB.get_level(101).is_empty(), "out of range ids -> empty")


func test_level_progression_saved() -> void:
	SaveManager.reset_all()
	check(SaveManager.is_level_unlocked(1) and not SaveManager.is_level_unlocked(2), "only level 1 unlocked")
	check(SaveManager.complete_level(1, 100, 60), "first clear reported")
	check(not SaveManager.complete_level(1, 50, 60), "replay not first clear")
	check(SaveManager.is_level_unlocked(2), "level 2 unlocked")
	SaveManager.complete_level(60, 1, 60)
	check(SaveManager.get_unlocked_level() == 60, "unlock capped at level count")
	SaveManager.load_data()  # simulate restart
	check(SaveManager.is_level_completed(1) and SaveManager.completed_count() == 2, "completion persisted")
	check(int(SaveManager.data["levels"]["completed"]["1"]) == 100, "best level score kept")
	SaveManager.reset_all()
	SaveManager.complete_level(1, 10, 60)
	check(SaveManager.next_level_to_play(60) == 2, "play button goes to level 2")


func _level_game(def: Dictionary) -> Game:
	var g: Game = GameScene.instantiate()
	g.configure_level(def)
	add_child(g)
	await frames(2)
	return g


func test_level_win_flow() -> void:
	SaveManager.reset_all()
	var g := await _level_game({"id": 1, "goal": {"type": "merges", "target": 2}, "spawn_max": 3, "seed": 1})
	var won := [false]
	g.level_won.connect(func(_id: int) -> void: won[0] = true)
	var r := PebbleDefs.radius(2)
	for x in [100.0, 100.0 + r * 2.0 - 2.0, 400.0, 400.0 + r * 2.0 - 2.0]:
		g.spawn_pebble(2, Vector2(x, Game.INNER.end.y - r))
	await frames(30)
	check(won[0] and g.state == Game.State.WON, "level won after 2 merges")
	check(SaveManager.is_level_completed(1) and SaveManager.is_level_unlocked(2), "win saved and next unlocked")
	check(not g.drop_at(360), "no drops after win")
	await frames(70)
	check(g.level_complete_panel.visible, "level complete panel shown")
	await _free_game(g)


func test_level_out_of_drops() -> void:
	SaveManager.reset_all()
	var g := await _level_game({"id": 1, "goal": {"type": "score", "target": 99999}, "max_drops": 2, "spawn_max": 1, "seed": 1})
	var over := [false]
	g.round_over.connect(func(_s: int) -> void: over[0] = true)
	check(g.drop_at(150), "drop 1")
	await frames(30)
	check(g.drop_at(500), "drop 2")
	await frames(30)
	check(not g.drop_at(360), "third drop refused")
	check(not g.held_art.visible, "no held pebble when out of drops")
	await frames(int(Game.SETTLE_TIME * 60) + 20)
	check(over[0] and g.state == Game.State.OVER, "fails after settle when out of drops")
	check(not SaveManager.is_level_completed(1), "failed level not completed")
	await _free_game(g)


func test_level_board_and_seed() -> void:
	var def := LevelDB.get_level(12)
	var g := await _level_game(def)
	check(g.pebbles.size() == def["board"].size(), "starting board placed (%d)" % g.pebbles.size())
	var seq1 := [g.current_level, g.next_level]
	for i in 5:
		seq1.append(PebbleDefs.roll_spawn_level(g.rng, g._spawn_cap()))
	g.start_round()
	var seq2 := [g.current_level, g.next_level]
	for i in 5:
		seq2.append(PebbleDefs.roll_spawn_level(g.rng, g._spawn_cap()))
	check(seq1 == seq2, "level drop sequence identical on retry")
	var cap_ok := true
	for v in seq1:
		cap_ok = cap_ok and v <= int(def["spawn_max"])
	check(cap_ok, "spawn cap respected")
	await _free_game(g)


func test_classic_resume() -> void:
	SaveManager.reset_all()
	var g: Game = GameScene.instantiate()
	g.configure_classic(false)
	add_child(g)
	await frames(2)
	g.spawn_pebble(4, Vector2(200, 1095))
	g.spawn_pebble(6, Vector2(450, 1070))
	g.score = 777
	await frames(30)
	g.save_classic_progress()
	g.queue_free()
	await frames(2)
	SaveManager.load_data()  # simulate app restart
	check(SaveManager.has_classic_save(), "classic save exists")
	var g2: Game = GameScene.instantiate()
	g2.configure_classic(true)
	add_child(g2)
	await frames(10)
	var levels := []
	for p in g2.pebbles:
		levels.append(p.level)
	levels.sort()
	check(levels == [4, 6], "board restored (%s)" % [levels])
	check(g2.score == 777, "score restored (%d)" % g2.score)
	var p := g2.spawn_pebble(4, Vector2(360, Game.DANGER_Y - 80))
	p.freeze = true
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 10)
	check(not SaveManager.has_classic_save(), "save cleared on game over")
	await _free_game(g2)


func test_corrupt_save_recovers() -> void:
	SaveManager.reset_all()
	SaveManager.submit_classic_score(42)
	SaveManager.submit_classic_score(43)  # leaves a .bak with 42
	var f := FileAccess.open("user://" + SaveManager.SAVE_FILE, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	SaveManager.load_data()
	check(SaveManager.get_best_score() >= 42, "falls back to backup (best=%d)" % SaveManager.get_best_score())


func test_router_smoke() -> void:
	SaveManager.reset_all()
	var main: Main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	check(main.current is HomeScreen, "starts on home")
	main.show_levels()
	await frames(40)
	check(main.current is LevelSelectScreen, "level select opens")
	main.start_level(1)
	await frames(40)
	check(main.current is Game and (main.current as Game).mode == "level", "level 1 starts")
	main.start_level(5)  # locked
	await frames(40)
	check(main.current is LevelSelectScreen, "locked level redirects to select")
	main.start_classic(false)
	await frames(40)
	check(main.current is Game and (main.current as Game).mode == "classic", "classic starts")
	(main.current as Game).pause_game()
	(main.current as Game)._go_home()
	await frames(40)
	check(main.current is HomeScreen and not get_tree().paused, "home from pause, unpaused")
	check(get_viewport().canvas_transform == Transform2D.IDENTITY, "canvas transform reset off-game")
	main.queue_free()
	await frames(2)


# ------------------------------------------------------------- phase 3

func test_coins_wallet() -> void:
	SaveManager.reset_all()
	check(Progress.coins() == 100, "welcome gift 100")
	Progress.add_coins(50, "test")
	check(Progress.coins() == 150, "add")
	check(not Progress.spend_coins(1000, "test"), "cannot overspend")
	check(Progress.coins() == 150, "balance untouched after refused spend")
	check(Progress.spend_coins(40, "test") and Progress.coins() == 110, "spend")
	SaveManager.load_data()
	check(Progress.coins() == 110, "coins persisted")


func test_daily_rules() -> void:
	check(Daily.can_claim("2026-03-10", ""), "first ever claim")
	check(not Daily.can_claim("2026-03-10", "2026-03-10"), "same day refused")
	check(Daily.can_claim("2026-03-11", "2026-03-10"), "next day ok")
	check(not Daily.can_claim("2026-03-09", "2026-03-10"), "clock moved back refused")
	check(Daily.reward_for_index(0) == 50 and Daily.reward_for_index(6) == 300 and Daily.reward_for_index(7) == 50, "cycle amounts")
	check(Daily.is_day7(6) and Daily.is_day7(13) and not Daily.is_day7(7), "day 7 detection")


func test_daily_claim_flow() -> void:
	SaveManager.reset_all()
	Progress.date_override = "2026-03-10"
	var c0 := Progress.coins()
	var r := Progress.claim_daily()
	check(int(r.get("coins", 0)) == 50 and Progress.coins() == c0 + 50, "day 1 pays 50")
	check(Progress.claim_daily().is_empty(), "second claim same day refused")
	Progress.date_override = "2026-03-15"  # missed 4 days
	r = Progress.claim_daily()
	check(int(r["coins"]) == 75, "missed days do not reset the cycle (got %d)" % int(r["coins"]))
	for i in 4:
		Progress.date_override = "2026-03-%d" % (16 + i)
		Progress.claim_daily()
	Progress.date_override = "2026-03-20"
	r = Progress.claim_daily()
	check(r["skin"] == Daily.DAY7_SKIN and Progress.owns(Daily.DAY7_SKIN), "day 7 grants Aurora skin")
	check(Progress.is_unlocked("daily_7"), "7 claims achievement")
	for i in 7:
		Progress.date_override = "2026-03-%d" % (21 + i)
		r = Progress.claim_daily()
	check(int(r["coins"]) == 300 + Daily.DAY7_DUPLICATE_BONUS and r["skin"] == "", "second day 7 pays bonus instead of skin")
	SaveManager.load_data()
	Progress.date_override = "2026-03-27"
	check(not Progress.daily_available(), "claimed state survives restart")
	Progress.date_override = "2026-03-10"


func test_daily_challenge() -> void:
	SaveManager.reset_all()
	# find a date whose challenge is "merges"
	var date := ""
	for d in range(1, 29):
		var ds := "2026-04-%02d" % d
		if Daily.challenge_for(ds)["id"] == "merges":
			date = ds
			break
	Progress.date_override = date
	var start := Progress.coins()
	for i in 39:
		Progress.record_merge(2, 1)
	check(not Progress.challenge()["done"], "39/40 not done")
	Progress.record_merge(2, 1)
	check(Progress.challenge()["done"], "40 merges completes challenge")
	var after := Progress.coins()
	for i in 10:
		Progress.record_merge(2, 1)
	check(Progress.coins() == after, "challenge pays once")
	check(after - start >= Daily.CHALLENGE_COINS, "challenge coins paid")
	Progress.date_override = "2026-03-10"


func test_achievements_once() -> void:
	SaveManager.reset_all()
	var c0 := Progress.coins()
	var got := []
	var cb := func(d: Dictionary) -> void: got.append(d["id"])
	Progress.achievement_unlocked.connect(cb)
	Progress.record_merge(2, 1)
	Progress.record_merge(2, 1)
	check(got.count("first_merge") == 1, "first merge unlocked once")
	check(Progress.coins() == c0 + 20, "paid 20 once (got %d)" % (Progress.coins() - c0))
	Progress.record_merge(5, 2)
	check("first_chain" in got and "lagoon" in got, "chain + lagoon unlocked")
	for i in 10:
		SaveManager.complete_level(i + 1, 10, 60)
	Progress.check_achievements()
	check("levels_10" in got, "10 levels achievement")
	Progress.achievement_unlocked.disconnect(cb)
	SaveManager.load_data()
	check(Progress.is_unlocked("first_merge"), "achievement persisted")


func test_cosmetics_shop() -> void:
	SaveManager.reset_all()
	var r5 := PebbleDefs.radius(5)
	check(not Progress.buy_cosmetic("skin_gem"), "cannot afford 900 with 100")
	Progress.add_coins(2000, "test")
	check(not Progress.buy_cosmetic("skin_aurora"), "reward-only skin not purchasable")
	check(not Progress.select_cosmetic("skin_gem"), "cannot select unowned")
	check(Progress.buy_cosmetic("skin_gem") and Progress.coins() == 1200, "buy deducts price")
	check(not Progress.buy_cosmetic("skin_gem"), "cannot buy twice")
	check(Progress.select_cosmetic("skin_gem"), "select owned")
	check(PebbleDefs.color(1) == Color("#e63950"), "skin palette applied")
	check(PebbleDefs.radius(5) == r5, "skin does not change sizes")
	Progress.buy_cosmetic("jar_night")
	Progress.select_cosmetic("jar_night")
	check(Cosmetics.selected("jar") == "jar_night", "jar selected")
	SaveManager.load_data()
	Cosmetics.apply()
	check(Cosmetics.selected("skin") == "skin_gem" and PebbleDefs.color(1) == Color("#e63950"), "selection persisted")
	SaveManager.reset_all()
	Cosmetics.apply()
	check(PebbleDefs.color(1) == PebbleDefs.COLORS[0], "reset restores classic")


func test_level_and_classic_coins() -> void:
	SaveManager.reset_all()
	var c0 := Progress.coins()
	var r := Progress.record_level_complete(5, true, 40)
	check(int(r["coins"]) == 40 and r["booster"] == "hammer", "first clear of level 5: 40 coins + hammer")
	check(Progress.booster_count("hammer") == 2, "hammer added")
	r = Progress.record_level_complete(5, false, 40)
	check(int(r["coins"]) == 10 and r["booster"] == "", "replay pays a quarter, no booster")
	var c1 := Progress.coins()
	check(Progress.record_classic_end(1000) == 25 and Progress.coins() >= c1 + 25, "classic 1000 pts -> 25 coins (plus any challenge reward)")
	check(Progress.coins() >= c0 + 75, "all paid")


func _board_game() -> Game:
	SaveManager.reset_all()
	var g: Game = GameScene.instantiate()
	g.configure_classic(false)
	add_child(g)
	await frames(2)
	return g


func test_booster_hammer() -> void:
	var g := await _board_game()
	var a := g.spawn_pebble(3, Vector2(200, Game.INNER.end.y - 40))
	g.spawn_pebble(5, Vector2(450, Game.INNER.end.y - 62))
	await frames(20)
	check(not g.use_booster("hammer", null), "no target -> nothing happens")
	check(Progress.booster_count("hammer") == 1, "not consumed without effect")
	g.on_booster_pressed("hammer")
	check(g.targeting == "hammer", "targeting mode on")
	g._try_target(Vector2(10, 10))
	check(g.targeting == "hammer" and g.pebbles.size() == 2, "tap on empty space keeps targeting")
	g._try_target(a.position)
	check(g.pebbles.size() == 1 and g.pebbles[0].level == 5, "selected pebble removed")
	check(Progress.booster_count("hammer") == 0 and g.targeting == "", "consumed and targeting ended")
	await frames(10)
	await _free_game(g)


func test_booster_upgrade() -> void:
	var g := await _board_game()
	var p := g.spawn_pebble(4, Vector2(300, Game.INNER.end.y - 50))
	var top := g.spawn_pebble(10, Vector2(150, Game.INNER.end.y - 146))
	await frames(20)
	check(not g.use_booster("upgrade", top), "max level cannot upgrade")
	check(Progress.booster_count("upgrade") == 1, "not consumed on refusal")
	check(g.use_booster("upgrade", p), "upgrade applied")
	var levels := []
	for q in g.pebbles:
		levels.append(q.level)
	levels.sort()
	check(levels == [5, 10], "L4 became L5 (%s)" % [levels])
	check(Progress.booster_count("upgrade") == 0, "consumed")
	await frames(30)
	var inside := true
	for q in g.pebbles:
		inside = inside and q.position.x >= Game.INNER.position.x and q.position.x <= Game.INNER.end.x
	check(inside, "upgraded pebble stays in jar")
	await _free_game(g)


func test_booster_shuffle() -> void:
	var g := await _board_game()
	check(not g.use_booster("shuffle", null), "shuffle needs 2+ pebbles")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 18:
		g.spawn_pebble(rng.randi_range(1, 6), Vector2(rng.randf_range(100, 620), 1000 - i * 30))
		await frames(4)
	await frames(90)
	var before := g.pebbles.size() + g.merges
	check(g.use_booster("shuffle", null), "shuffle applied")
	await frames(120)
	check(g.pebbles.size() + g.merges == before, "no pebbles lost by shuffle")
	var inside := true
	for q in g.pebbles:
		inside = inside and q.position.x > Game.INNER.position.x - 2 and q.position.x < Game.INNER.end.x + 2 and q.position.y < Game.INNER.end.y + 2
	check(inside, "all inside after shuffle")
	check(g.state == Game.State.PLAYING, "still playing")
	check(Progress.booster_count("shuffle") == 0, "consumed")
	await _free_game(g)


func test_booster_offer_when_empty() -> void:
	var g := await _board_game()
	SaveManager.data["boosters"]["upgrade"] = 0
	g.on_booster_pressed("upgrade")
	check(g.booster_panel.visible and get_tree().paused and g.state == Game.State.PAUSED, "offer opens and pauses")
	check(g.booster_panel._buy.disabled, "cannot buy with 100 coins (price 200)")
	g.booster_panel._finish()
	check(not get_tree().paused and g.state == Game.State.PLAYING, "closing resumes play")
	Progress.add_coins(500, "test")
	g.on_booster_pressed("upgrade")
	g.booster_panel._on_buy()
	check(Progress.booster_count("upgrade") == 1 and Progress.coins() == 400, "bought for 200")
	check(g.state == Game.State.PLAYING, "resumed after purchase")
	await _free_game(g)


func test_shop_and_home_screens() -> void:
	SaveManager.reset_all()
	var main: Main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await frames(10)
	check(main.current is HomeScreen, "home")
	main.show_shop()
	await frames(40)
	check(main.current is ShopScreen, "shop opens")
	var shop := main.current as ShopScreen
	for t in ShopScreen.TABS:
		shop._select_tab(t)
		await frames(2)
	check(shop._grid.get_child_count() == 3, "booster tab has 3 cards")
	main.show_home()
	await frames(40)
	check(main.current is HomeScreen, "back home")
	main.queue_free()
	await frames(2)


# ------------------------------------------------------------- phase 5 (game gaps)

func test_audio_assets_and_mute() -> void:
	SaveManager.reset_all()
	var missing := []
	for n in Audio.SFX_NAMES:
		if not Audio._streams.has(n):
			missing.append(n)
	check(missing.is_empty(), "all sfx loaded (missing %s)" % [missing])
	var music: AudioStreamWAV = Audio._music.stream
	check(music != null and music.loop_mode == AudioStreamWAV.LOOP_FORWARD, "music loops")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	var music_bus := AudioServer.get_bus_index("Music")
	check(sfx_bus > 0 and music_bus > 0, "buses exist")
	SaveManager.set_setting("sfx", false)
	check(AudioServer.is_bus_mute(sfx_bus) and not AudioServer.is_bus_mute(music_bus), "sfx toggle mutes only sfx")
	SaveManager.set_setting("music", false)
	check(AudioServer.is_bus_mute(music_bus), "music toggle mutes music")
	SaveManager.set_setting("sfx", true)
	SaveManager.set_setting("music", true)
	check(not AudioServer.is_bus_mute(sfx_bus) and not AudioServer.is_bus_mute(music_bus), "unmuted")
	Audio.play("merge_10")
	Audio.play("nonexistent")  # must not crash
	check(true, "play calls safe")


func test_tutorial_flow() -> void:
	var g := await _board_game()
	await frames(3)
	check(g.tutorial._hand.visible, "drag hint shown on first game")
	g.drop_at(200)
	check(SaveManager.tutorial_seen("drop") and not g.tutorial._hand.visible, "first drop dismisses hand")
	check(g.tutorial._card.visible, "merge hint shown next")
	var r := PebbleDefs.radius(2)
	g.spawn_pebble(2, Vector2(450, Game.INNER.end.y - r))
	g.spawn_pebble(2, Vector2(450 + r * 2.0 - 2.0, Game.INNER.end.y - r))
	await frames(30)
	check(SaveManager.tutorial_seen("merge"), "first merge marks merge tip")
	await _free_game(g)
	var g2: Game = GameScene.instantiate()
	g2.configure_classic(false)
	add_child(g2)
	await frames(5)
	check(not g2.tutorial._hand.visible, "tutorial not repeated")
	await _free_game(g2)


func test_level_intro() -> void:
	SaveManager.reset_all()
	var g := await _level_game(LevelDB.get_level(3))
	check(g.level_intro.visible, "level intro shown")
	g.level_intro._dismiss()
	check(not g.level_intro.visible, "dismissed")
	await frames(3)
	check(g.tutorial._hand.visible, "tutorial starts after intro on first play")
	await _free_game(g)


# ------------------------------------------------------------- phase 4 (ads)

func _ad_call(result: String, placement: String = "test") -> Array:
	# returns [reward_calls, closed_values]
	Ads.dev_auto_result = result
	Ads._last_closed_ms = -100000
	var rewards := [0]
	var closed := []
	Ads.show_rewarded(placement, func(_p: String) -> void: rewards[0] += 1, func(e: bool) -> void: closed.append(e))
	await frames(3)
	return [rewards[0], closed]


func test_ads_reward_contract() -> void:
	check(Ads.provider == "dev", "desktop uses dev provider (got %s)" % Ads.provider)
	check(not AdConfig.is_store_build() and AdConfig.rewarded_unit_id() == "", "dev build never resolves production ids on desktop")
	check(AdConfig.TEST_REWARDED["iOS"].begins_with("ca-app-pub-3940256099942544/"), "iOS test unit is Google's")
	check(not AdConfig.INTERSTITIALS_ENABLED, "interstitials off (rewarded only)")
	var r := await _ad_call("complete")
	check(r[0] == 1 and r[1] == [true], "completed ad: one reward, closed(true)")
	r = await _ad_call("skip")
	check(r[0] == 0 and r[1] == [false], "skipped ad: no reward, closed(false)")
	r = await _ad_call("fail")
	check(r[0] == 0 and r[1] == [false], "failed ad: no reward, closed(false)")
	# double tap: second request right after a close is refused without reward
	Ads.dev_auto_result = "complete"
	Ads._last_closed_ms = -100000
	var rewards := [0]
	var closed := []
	Ads.show_rewarded("a", func(_p: String) -> void: rewards[0] += 1, func(e: bool) -> void: closed.append(e))
	await frames(2)
	Ads.show_rewarded("b", func(_p: String) -> void: rewards[0] += 1, func(e: bool) -> void: closed.append(e))
	await frames(2)
	check(rewards[0] == 1 and closed == [true, false], "no back-to-back ads (%s)" % [closed])


func _overflow_game() -> Game:
	var g := await _board_game()
	for i in 4:
		var p := g.spawn_pebble(5, Vector2(110 + i * 130, Game.DANGER_Y - 60))
		p.freeze = true
	g.spawn_pebble(3, Vector2(300, Game.INNER.end.y - 40))
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 60)
	return g


func test_continue_rescues_board() -> void:
	var g := await _overflow_game()
	check(g.state == Game.State.OVER and g.game_over_panel.continue_button.visible, "game over offers continue")
	var before := g.pebbles.size()
	Ads.dev_auto_result = "complete"
	Ads._last_closed_ms = -100000
	g.request_continue()
	await frames(5)
	check(g.state == Game.State.PLAYING and g.continue_used, "round continues after earned reward")
	check(g.pebbles.size() < before and g.pebbles.size() >= 1, "obstructive pebbles removed, rest kept (%d -> %d)" % [before, g.pebbles.size()])
	var blocked := false
	for p in g.pebbles:
		blocked = blocked or p.position.y - p.radius < Game.DANGER_Y
		check(not p.freeze, "pebbles unfrozen")
	check(not blocked, "nothing left above the danger line")
	check(not g.apply_continue(), "second continue refused")
	# lose again: no continue offered this round
	for i in 3:
		var q := g.spawn_pebble(4, Vector2(150 + i * 150, Game.DANGER_Y - 70))
		q.freeze = true
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 60)
	check(g.state == Game.State.OVER and not g.game_over_panel.continue_button.visible, "only one continue per round")
	g.start_round()
	check(not g.continue_used, "new round resets continue")
	await _free_game(g)


func test_continue_not_granted_on_skip() -> void:
	var g := await _overflow_game()
	var before := g.pebbles.size()
	for res in ["skip", "fail"]:
		Ads.dev_auto_result = res
		Ads._last_closed_ms = -100000
		g.request_continue()
		await frames(5)
		check(g.state == Game.State.OVER and not g.continue_used and g.pebbles.size() == before, "%s: no revive" % res)
		check(g.game_over_panel.continue_note.visible and not g.game_over_panel.continue_button.disabled, "%s: friendly note, retry allowed" % res)
		check(g.game_over_panel.restart_button.visible, "%s: restart still available" % res)
	await _free_game(g)


func test_continue_out_of_drops() -> void:
	SaveManager.reset_all()
	var g := await _level_game({"id": 1, "goal": {"type": "score", "target": 99999}, "max_drops": 1, "spawn_max": 1, "seed": 1})
	g.level_intro._dismiss()
	g.drop_at(200)
	await frames(int(Game.SETTLE_TIME * 60) + 90)
	check(g.state == Game.State.OVER and g.over_reason == "Out of drops!", "out of drops")
	check(g.game_over_panel.continue_button.text.begins_with("+5 drops"), "offers +5 drops")
	Ads.dev_auto_result = "complete"
	Ads._last_closed_ms = -100000
	g.request_continue()
	await frames(5)
	check(g.state == Game.State.PLAYING and g.objective.drops_left() == 5, "5 more drops granted")
	await frames(40)
	check(g.drop_at(300), "can drop again")
	await _free_game(g)


func test_continue_no_double_coins() -> void:
	var g := await _overflow_game()
	g.score = 0
	await _free_game(g)
	SaveManager.reset_all()
	var g2 := await _board_game()
	g2.score = 400
	var p := g2.spawn_pebble(5, Vector2(360, Game.DANGER_Y - 60))
	p.freeze = true
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 60)
	var after_first := Progress.coins()
	check(g2.last_coins_earned == 10, "first end pays 400/40 = 10")
	Ads.dev_auto_result = "complete"
	Ads._last_closed_ms = -100000
	g2.request_continue()
	await frames(5)
	g2.score = 480
	var q := g2.spawn_pebble(5, Vector2(360, Game.DANGER_Y - 60))
	q.freeze = true
	await frames(int((Game.DANGER_GRACE + Game.DANGER_LIMIT) * 60) + 60)
	check(g2.last_coins_earned == 2, "second end pays only the difference (got %d)" % g2.last_coins_earned)
	check(Progress.coins() >= after_first + 2, "coins added once")
	await _free_game(g2)


func test_ad_placement_limits() -> void:
	SaveManager.reset_all()
	Progress.date_override = "2026-05-01"
	check(Progress.booster_ads_left_today() == 3, "3 booster ads per day")
	for i in 3:
		check(Progress.grant_booster_from_ad("hammer"), "booster ad %d granted" % (i + 1))
	check(not Progress.grant_booster_from_ad("hammer") and Progress.booster_count("hammer") == 4, "4th refused")
	Progress.date_override = "2026-05-02"
	check(Progress.booster_ads_left_today() == 3, "limit resets next day")
	check(not Progress.daily_ad_bonus_available(), "ad bonus locked before claiming daily")
	Progress.claim_daily()
	var c := Progress.coins()
	check(Progress.claim_daily_ad_bonus() and Progress.coins() == c + AdConfig.DAILY_AD_BONUS_COINS, "ad bonus after claim")
	check(not Progress.claim_daily_ad_bonus(), "ad bonus once per day")
	Progress.date_override = "2026-03-10"


# ------------------------------------------------------------- i18n

func test_i18n_basics() -> void:
	SaveManager.reset_all()
	L.set_language("az")
	check(L.t("Play") == "Oyna", "az Play")
	check(L.f("Level %d", 7) == "Səviyyə 7", "az formatted")
	var o := LevelObjective.new({"goal": {"type": "reach_level", "target": 6}, "max_drops": 30})
	check(o.describe() == "64 yarat (30 atışda)", "az goal sentence (%s)" % o.describe())
	L.set_language("ru")
	check(L.t("Settings") == "Настройки", "ru")
	check(PebbleDefs.flavour_name(10) == "Лунный камешек", "ru pebble name")
	check(PebbleDefs.display_name(10) == "1024", "pebble number")
	L.set_language("tr")
	check(L.f("+%d coins", 50) == "+50 altın", "tr coins")
	L.set_language("en")
	check(L.t("Play") == "Play" and L.f("Level %d", 3) == "Level 3", "en passthrough")
	SaveManager.load_data()
	check(L.current() == "en", "language persisted")
	L.set_language("xx")
	check(L.current() == "en", "unknown language ignored")


func _all_ui_keys() -> Array:
	var keys := []
	for d in Achievements.LIST:
		keys.append(d["title"])
		keys.append(d["desc"])
	for id in Cosmetics.ITEMS:
		keys.append(Cosmetics.ITEMS[id]["name"])
	for n in PebbleDefs.NAMES:
		keys.append(n)
	for c in Daily.CHALLENGES:
		keys.append(c["text"])
	for k in Progress.BOOSTER_NAMES.values():
		keys.append(k)
	for k in BoosterOfferPanel.DESCRIPTIONS.values():
		keys.append(k)
	keys.append(Support.LABEL)
	return keys


func test_i18n_coverage() -> void:
	var missing := []
	for lang in ["az", "ru", "tr"]:
		var tr_obj := TranslationServer.get_translation_object(lang)
		check(tr_obj != null, "%s translation loaded" % lang)
		if tr_obj == null:
			continue
		for k in _all_ui_keys():
			if String(tr_obj.get_message(k)) == "":
				missing.append("%s:%s" % [lang, k])
	check(missing.is_empty(), "all data strings translated (missing %s)" % [missing])
	var en := TranslationServer.get_translation_object("en")
	var counts := []
	for lang in ["en", "az", "ru", "tr"]:
		counts.append(TranslationServer.get_translation_object(lang).get_message_count())
	check(counts[0] == counts[1] and counts[1] == counts[2] and counts[2] == counts[3], "same key count in all languages %s" % [counts])
	L.set_language("en")


func test_ads_disabled_hides_buttons() -> void:
	Ads.provider = "none"
	var g := await _overflow_game()
	check(g.state == Game.State.OVER and not g.game_over_panel.continue_button.visible, "no continue button without ads")
	check(g.game_over_panel.restart_button.visible, "restart still there")
	await _free_game(g)
	Ads.provider = "dev"


# ------------------------------------------------------------- telegram support

func _settings_has_support_button() -> bool:
	var panel := SettingsPanel.new()
	add_child(panel)
	await frames(2)
	var found := false
	for c in panel.content.get_children():
		if c is Button and (c as Button).text == Support.LABEL:
			found = true
	panel.queue_free()
	await frames(2)
	return found


func test_telegram_support() -> void:
	check(Support.telegram_url("example_support_bot") == "https://t.me/example_support_bot?start=jellypebble", "url with start param")
	check(Support.telegram_url(" @example_support_bot ") == "https://t.me/example_support_bot?start=jellypebble", "leading @ and spaces stripped")
	for bad in ["", "   ", "@", "abc", "1abcdef", "bad name", "bad-name", "a".repeat(33), "bot/../x"]:
		check(Support.telegram_url(bad) == "", "invalid username rejected: %s" % bad)
	check(Support.telegram_url("a".repeat(32)) != "", "32 chars allowed")
	var saved: Variant = ProjectSettings.get_setting(Support.SETTING, "")
	check(Support.telegram_url(str(saved)) != "", "committed bot username is valid")
	ProjectSettings.set_setting(Support.SETTING, "")
	check(Support.telegram_url() == "", "empty setting = no url")
	check(not await _settings_has_support_button(), "button hidden when username empty")
	ProjectSettings.set_setting(Support.SETTING, "not valid!")
	check(not await _settings_has_support_button(), "button hidden when username invalid")
	ProjectSettings.set_setting(Support.SETTING, "@example_support_bot")
	check(Support.telegram_url() == "https://t.me/example_support_bot?start=jellypebble", "url from project setting")
	check(await _settings_has_support_button(), "button shown when username set")
	ProjectSettings.set_setting(Support.SETTING, saved)
	L.set_language("az")
	check(L.t(Support.LABEL) == "Telegram dəstək", "az label")
	L.set_language("en")
