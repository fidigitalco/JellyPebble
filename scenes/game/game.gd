class_name Game
extends Node2D
## Core merge-puzzle gameplay: dropping, physics board, deterministic merges,
## chain scoring, danger line, game over and restart.
##
## World coordinates are a fixed 720x1280 design space. The view is only
## translated (never scaled) via the canvas transform to stay centred on any
## aspect ratio, so physics is identical on every device.

signal score_changed(score: int)
signal pebble_dropped(level: int)
signal merged(new_level: int, chain_depth: int)
signal round_over(score: int)
signal level_won(level_id: int)
signal home_requested
signal next_level_requested(level_id: int)
signal booster_applied(kind: String)

enum State { PLAYING, PAUSED, OVER, WON }

const BASE_SIZE := Vector2(720, 1280)
const INNER := Rect2(60, 330, 600, 820)
const WALL := 16.0
const DROP_Y := 250.0
const DANGER_Y := 420.0
const DANGER_GRACE := 1.0     ## seconds a new pebble is ignored by the danger check
const DANGER_LIMIT := 2.5     ## seconds above the line before the round ends
const DROP_COOLDOWN := 0.45
const CHAIN_WINDOW := 1.2     ## a merge-born pebble keeps its chain this long
const MERGE_MIN_AGE := 0.05   ## lets a merge-born pebble be seen before it merges again
const SETTLE_TIME := 2.0      ## after the last allowed drop, wait this long for merges
const AUTOSAVE_INTERVAL := 3.0

var mode := "classic"         ## "classic" | "level"
var level_def: Dictionary = {}
var objective: LevelObjective
var resume_classic := false   ## restore the saved classic round on start

var state := State.PLAYING
var score := 0
var game_time := 0.0
var danger_time := 0.0
var max_level_reached := 1
var drops := 0
var merges := 0
var best_chain := 0
var pebbles: Array[Pebble] = []
var rng := RandomNumberGenerator.new()
var current_level := 1
var next_level := 1
var aim_x := 360.0

var world: Node2D
var pebble_layer: Node2D
var fx_layer: Node2D
var held_art: PebbleArt
var danger_line: DangerLine
var hud: GameHud
var game_over_panel: GameOverPanel
var pause_panel: PausePanel
var level_complete_panel: LevelCompletePanel
var booster_panel: BoosterOfferPanel
var tutorial: TutorialOverlay
var level_intro: LevelIntroPanel
var targeting := ""           ## "" | "hammer" | "upgrade"
var last_coins_earned := 0

var _next_uid := 1
var _cooldown := 0.0
var _pending_drop := false
var _aiming := false
var _guide: _Guide
var _world_offset := Vector2.ZERO
var _shake := 0.0
var _held_x := 360.0
var _bob_t := 0.0
var _settle_t := 0.0
var _autosave_t := 0.0
var _dirty := false
var _round_best_level := 1
var continue_used := false     ## one rewarded continue per round
var over_reason := ""
var _paid_score := 0           ## classic score already paid out (continued rounds)
var _reported_merges := 0
const CONTINUE_EXTRA_DROPS := 5
const RESCUE_MAX_REMOVED := 8


class _Guide extends Node2D:
	var top := 0.0
	var bottom := 0.0
	var color := Color.WHITE

	func _draw() -> void:
		if bottom - top > 8.0:
			draw_dashed_line(Vector2(0, top), Vector2(0, bottom), Color(color, 0.45), 4.0, 14.0, true, true)


# ------------------------------------------------------------------ setup

func _ready() -> void:
	rng.randomize()
	_build_scene()
	get_viewport().size_changed.connect(_layout)
	_layout()
	start_round()


func _exit_tree() -> void:
	if mode == "classic" and (state == State.PLAYING or state == State.PAUSED):
		save_classic_progress()
	get_tree().paused = false
	get_viewport().canvas_transform = Transform2D.IDENTITY


## Call before adding to the tree.
func configure_classic(resume: bool = false) -> void:
	mode = "classic"
	level_def = {}
	resume_classic = resume


## Call before adding to the tree.
func configure_level(def: Dictionary) -> void:
	mode = "level"
	level_def = def
	resume_classic = false


func level_id() -> int:
	return int(level_def.get("id", 0))


func _spawn_cap() -> int:
	return int(level_def.get("spawn_max", 5)) if mode == "level" else 5


func _build_scene() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	bg_layer.add_child(Backdrop.new())

	world = Node2D.new()
	world.name = "World"
	add_child(world)

	var back := ContainerView.new()
	back.inner = INNER
	back.wall = WALL
	world.add_child(back)

	_build_walls()

	danger_line = DangerLine.new()
	danger_line.position = Vector2(0, DANGER_Y)
	danger_line.x_from = INNER.position.x
	danger_line.x_to = INNER.end.x
	world.add_child(danger_line)

	_guide = _Guide.new()
	world.add_child(_guide)

	pebble_layer = Node2D.new()
	pebble_layer.name = "Pebbles"
	world.add_child(pebble_layer)

	held_art = PebbleArt.new().setup(1)
	held_art.z_index = 2
	world.add_child(held_art)

	var front := ContainerView.new()
	front.inner = INNER
	front.wall = WALL
	front.front = true
	front.z_index = 3
	world.add_child(front)

	fx_layer = Node2D.new()
	fx_layer.z_index = 5
	world.add_child(fx_layer)

	hud = GameHud.new()
	add_child(hud)
	hud.pause_pressed.connect(pause_game)
	hud.booster_pressed.connect(on_booster_pressed)
	hud.targeting_cancelled.connect(cancel_targeting)

	var ui := CanvasLayer.new()
	ui.layer = 20
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	tutorial = TutorialOverlay.new()
	ui.add_child(tutorial)
	level_intro = LevelIntroPanel.new()
	level_intro.dismissed.connect(_start_tutorial)
	ui.add_child(level_intro)
	game_over_panel = GameOverPanel.new()
	game_over_panel.restart_pressed.connect(func() -> void: start_round())
	game_over_panel.home_pressed.connect(_go_home)
	game_over_panel.continue_pressed.connect(request_continue)
	ui.add_child(game_over_panel)
	pause_panel = PausePanel.new()
	pause_panel.resume_pressed.connect(resume_game)
	pause_panel.restart_pressed.connect(func() -> void: start_round())
	pause_panel.home_pressed.connect(_go_home)
	ui.add_child(pause_panel)
	level_complete_panel = LevelCompletePanel.new()
	level_complete_panel.next_pressed.connect(func() -> void: next_level_requested.emit(level_id() + 1))
	level_complete_panel.home_pressed.connect(_go_home)
	ui.add_child(level_complete_panel)
	booster_panel = BoosterOfferPanel.new()
	booster_panel.closed.connect(_close_modal)
	ui.add_child(booster_panel)


func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	var mat := PhysicsMaterial.new()
	mat.friction = 0.4
	mat.bounce = 0.05
	walls.physics_material_override = mat
	var t := 200.0  # thick walls: nothing can tunnel through
	var top := INNER.position.y - 1200.0
	var h := INNER.end.y - top + t
	_add_box(walls, Rect2(INNER.position.x - t, top, t, h))
	_add_box(walls, Rect2(INNER.end.x, top, t, h))
	_add_box(walls, Rect2(INNER.position.x - t, INNER.end.y, INNER.size.x + t * 2.0, t))
	world.add_child(walls)


func _add_box(body: StaticBody2D, r: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = r.get_center()
	body.add_child(col)


func _layout() -> void:
	var vis := get_viewport().get_visible_rect().size
	_world_offset = ((vis - BASE_SIZE) / 2.0).floor()
	_apply_view()


# ------------------------------------------------------------------ round flow

## Starts a fresh round. Pass a seed >= 0 for a reproducible pebble sequence.
func start_round(seed_value: int = -1) -> void:
	get_tree().paused = false
	if mode == "classic" and not resume_classic:
		SaveManager.clear_classic_save()
	for p in pebbles.duplicate():
		_remove_pebble(p)
	pebbles.clear()
	for c in fx_layer.get_children():
		c.queue_free()
	if seed_value >= 0:
		rng.seed = seed_value
	elif mode == "level":
		rng.seed = int(level_def.get("seed", level_id()))  # same sequence every attempt
	else:
		rng.randomize()
	score = 0
	game_time = 0.0
	danger_time = 0.0
	max_level_reached = 1
	drops = 0
	merges = 0
	best_chain = 0
	_cooldown = 0.0
	_pending_drop = false
	_aiming = false
	_shake = 0.0
	_settle_t = 0.0
	_autosave_t = 0.0
	_dirty = false
	last_coins_earned = 0
	_round_best_level = 1
	continue_used = false
	over_reason = ""
	_paid_score = 0
	_reported_merges = 0
	targeting = ""
	hud.hide_targeting()
	hud.set_boosters_enabled(true)
	booster_panel.close()
	# first pebbles are always small so the opening feels friendly
	current_level = rng.randi_range(1, mini(2, _spawn_cap()))
	next_level = rng.randi_range(1, mini(3, _spawn_cap()))
	state = State.PLAYING
	game_over_panel.close()
	pause_panel.close()
	level_complete_panel.close()
	danger_line.intensity = 0.0
	hud.reset_score()
	objective = LevelObjective.new(level_def) if mode == "level" else null
	if mode == "level":
		for d in level_def.get("board", []):
			var p := spawn_pebble(int(d["level"]), Vector2(float(d["x"]), float(d["y"])))
			objective.on_board_level(p.level)
		hud.show_level(level_id(), objective)
		Analytics.track("level_start", {"level": level_id()})
		tutorial.hide_all()
		level_intro.show_level(level_id(), objective)
	else:
		_start_tutorial.call_deferred()
		hud.show_classic(SaveManager.get_best_score())
		if resume_classic:
			resume_classic = false
			_restore_classic(SaveManager.get_classic_save())
	SaveManager.add_stat("games_played")
	hud.set_next(next_level)
	_show_held()
	score_changed.emit(score)


func _restore_classic(save: Dictionary) -> void:
	if not save.has("board"):
		return
	load_board_snapshot(save["board"])
	score = int(save.get("score", 0))
	drops = int(save.get("drops", 0))
	merges = int(save.get("merges", 0))
	current_level = clampi(int(save.get("current", 1)), 1, 5)
	next_level = clampi(int(save.get("next", 1)), 1, 5)
	hud.set_score(score)


func save_classic_progress() -> void:
	if mode != "classic" or not (state == State.PLAYING or state == State.PAUSED):
		return
	SaveManager.set_classic_save({
		"board": get_board_snapshot(),
		"score": score,
		"drops": drops,
		"merges": merges,
		"current": current_level,
		"next": next_level,
	})
	_dirty = false


func _go_home() -> void:
	if mode == "classic" and state == State.PAUSED:
		save_classic_progress()
	get_tree().paused = false
	home_requested.emit()


func pause_game() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	_aiming = false
	get_tree().paused = true
	if mode == "classic":
		save_classic_progress()
	pause_panel.show_pause(objective.describe() if objective else "")


func resume_game() -> void:
	if state != State.PAUSED:
		return
	pause_panel.close()
	get_tree().paused = false
	state = State.PLAYING


func _notification(what: int) -> void:
	# auto-pause when the app goes to background
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_inside_tree() and state == State.PLAYING and not OS.has_feature("editor_hint"):
			if OS.has_feature("mobile"):
				pause_game()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_classic_progress()


func _trigger_game_over(reason: String = "Out of room!") -> void:
	if state == State.OVER or state == State.WON:
		return
	state = State.OVER
	over_reason = reason
	_aiming = false
	_pending_drop = false
	held_art.visible = false
	_guide.visible = false
	danger_line.intensity = 1.0
	for p in pebbles:
		p.freeze = true
		if p.position.y - p.radius < DANGER_Y:
			p.kick_squash(5.0)
	cancel_targeting()
	hud.set_boosters_enabled(false)
	var record := false
	if mode == "level":
		Analytics.track("level_fail", {"level": level_id(), "reason": reason, "score": score})
	else:
		Analytics.track("classic_end", {"score": score, "merges": merges})
	if mode == "classic":
		record = SaveManager.submit_classic_score(score)
		SaveManager.clear_classic_save()
		hud.show_classic(SaveManager.get_best_score())
		last_coins_earned = Progress.record_classic_end(score, _paid_score)
		_paid_score = score
	SaveManager.add_stat("total_merges", merges - _reported_merges)
	_reported_merges = merges
	SaveManager.save_data()
	Feedback.haptic(60)
	Audio.play("gameover")
	round_over.emit(score)
	await get_tree().create_timer(0.8).timeout
	if state == State.OVER and is_inside_tree():
		var offer := "" if continue_used or not Ads.ads_enabled() else ("drops" if reason == "Out of drops!" else "rescue")
		if mode == "classic":
			game_over_panel.show_result(reason, score, SaveManager.get_best_score(), record, "", last_coins_earned, offer)
		else:
			game_over_panel.show_result(reason, score, -1, false, objective.describe(), 0, offer)


func _trigger_win() -> void:
	if state != State.PLAYING:
		return
	state = State.WON
	_aiming = false
	_pending_drop = false
	held_art.visible = false
	_guide.visible = false
	danger_line.intensity = 0.0
	var id := level_id()
	cancel_targeting()
	hud.set_boosters_enabled(false)
	var first := SaveManager.complete_level(id, score, LevelDB.count())
	var reward := Progress.record_level_complete(id, first, int(level_def.get("coins", 20)))
	last_coins_earned = reward["coins"]
	SaveManager.add_stat("total_merges", merges)
	SaveManager.save_data()
	for i in 5:
		var at := Vector2(randf_range(INNER.position.x + 60, INNER.end.x - 60), randf_range(500, 900))
		Effects.spawn_burst(fx_layer, at, PebbleDefs.color(rng.randi_range(1, 9)), 60.0, i + merges)
	Feedback.haptic(40)
	Audio.play("victory")
	level_won.emit(id)
	await get_tree().create_timer(0.9).timeout
	if state == State.WON and is_inside_tree():
		level_complete_panel.show_result(id, objective.describe(), score, id < LevelDB.count(), reward["coins"], reward["booster"])


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYING:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var local := world.make_input_local(event) as InputEventMouseButton
		if targeting != "":
			if event.pressed:
				_try_target(local.position)
			get_viewport().set_input_as_handled()
			return
		if event.pressed:
			_aiming = true
			aim_x = local.position.x
		elif _aiming:
			_aiming = false
			aim_x = local.position.x
			request_drop()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var local_m := world.make_input_local(event) as InputEventMouseMotion
		# touch: only while finger is down; mouse: hover aims too
		if targeting == "" and (_aiming or not OS.has_feature("mobile")):
			aim_x = local_m.position.x


## Drop now if possible, otherwise queue the drop for when the cooldown ends.
func request_drop() -> void:
	if state != State.PLAYING or _out_of_drops():
		return
	if _cooldown > 0.0:
		_pending_drop = true
	else:
		_drop()


## Test/automation helper.
func drop_at(x: float) -> bool:
	aim_x = x
	return _drop()


func _out_of_drops() -> bool:
	return objective != null and objective.out_of_drops()


func _drop() -> bool:
	if state != State.PLAYING or _cooldown > 0.0 or _out_of_drops():
		return false
	var r := PebbleDefs.radius(current_level)
	var x := clampf(aim_x, INNER.position.x + r + 1.0, INNER.end.x - r - 1.0)
	var p := spawn_pebble(current_level, Vector2(x, DROP_Y), Vector2(0, 220))
	p.kick_squash(-2.5)
	Audio.play("drop", 0.08)
	drops += 1
	_dirty = true
	if objective:
		objective.on_drop(current_level)
		hud.update_objective(objective)
	pebble_dropped.emit(current_level)
	_tutorial_after_drop()
	current_level = next_level
	next_level = PebbleDefs.roll_spawn_level(rng, _spawn_cap())
	hud.set_next(next_level)
	_cooldown = DROP_COOLDOWN
	held_art.visible = false
	_guide.visible = false
	Feedback.haptic(10)
	return true


func _show_held() -> void:
	held_art.setup(current_level)
	held_art.visible = state == State.PLAYING and not _out_of_drops()
	_guide.visible = held_art.visible
	_guide.color = PebbleDefs.color(current_level)
	_guide.queue_redraw()
	held_art.scale = Vector2(0.3, 0.3)
	create_tween().tween_property(held_art, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ board

func spawn_pebble(level: int, pos: Vector2, vel: Vector2 = Vector2.ZERO, from_radius: float = -1.0) -> Pebble:
	var p := Pebble.new().setup(_next_uid, level, game_time, from_radius)
	_next_uid += 1
	p.position = pos
	p.linear_velocity = vel
	pebble_layer.add_child(p)
	pebbles.append(p)
	max_level_reached = maxi(max_level_reached, level)
	return p


func _remove_pebble(p: Pebble) -> void:
	p.consumed = true
	pebbles.erase(p)
	if p.get_parent():
		p.get_parent().remove_child(p)
	p.queue_free()


func get_board_snapshot() -> Array:
	var out := []
	for p in pebbles:
		if not p.consumed:
			out.append({"level": p.level, "x": p.position.x, "y": p.position.y, "rot": p.rotation})
	return out


## Rebuilds the board from a snapshot (used for resume / rewarded continue).
func load_board_snapshot(snapshot: Array) -> void:
	for p in pebbles.duplicate():
		_remove_pebble(p)
	for d in snapshot:
		var lvl := int(d.get("level", 0))
		if not PebbleDefs.is_valid(lvl):
			continue
		var r := PebbleDefs.radius(lvl)
		var pos := Vector2(
			clampf(float(d.get("x", INNER.get_center().x)), INNER.position.x + r, INNER.end.x - r),
			clampf(float(d.get("y", INNER.end.y - r)), INNER.position.y - 200.0, INNER.end.y - r))
		var p := spawn_pebble(lvl, pos)
		p.rotation = float(d.get("rot", 0.0))


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	game_time += delta
	if _cooldown > 0.0:
		_cooldown -= delta
		if _cooldown <= 0.0:
			_cooldown = 0.0
			_show_held()
			if _pending_drop:
				_pending_drop = false
				_drop()
	_resolve_merges()
	if state != State.PLAYING:
		return
	_sanitize_board()
	_update_danger(delta)
	_update_guide()
	if _out_of_drops() and state == State.PLAYING:
		_settle_t += delta
		if _settle_t >= SETTLE_TIME:
			_trigger_game_over("Out of drops!")
	if mode == "classic" and _dirty:
		_autosave_t += delta
		if _autosave_t >= AUTOSAVE_INTERVAL:
			_autosave_t = 0.0
			save_classic_progress()


func _can_merge(p: Pebble) -> bool:
	return not p.consumed and (p.chain_depth == 0 or game_time - p.born_time >= MERGE_MIN_AGE)


func _resolve_merges() -> void:
	var by_uid := {}
	var candidates := []
	for p in pebbles:
		if not _can_merge(p):
			continue
		by_uid[p.uid] = p
		for other in p.get_colliding_bodies():
			var b := other as Pebble
			if b == null or b == p or b.level != p.level or not _can_merge(b):
				continue
			candidates.append({"a": p.uid, "b": b.uid, "level_a": p.level, "level_b": b.level})
	if candidates.is_empty():
		return
	var pairs := MergeResolver.resolve(candidates)
	for pair in pairs:
		if by_uid.has(pair.x) and by_uid.has(pair.y):
			_execute_merge(by_uid[pair.x], by_uid[pair.y])
	_settle_t = 0.0
	_dirty = true
	if objective and objective.is_complete():
		_trigger_win()
	for p in pebbles:
		p.sleeping = false


func _chain_of(p: Pebble) -> int:
	if p.chain_depth > 0 and game_time - p.born_time <= CHAIN_WINDOW:
		return p.chain_depth
	return 0


func _execute_merge(a: Pebble, b: Pebble) -> void:
	var lvl := a.level
	var depth := 1 + maxi(_chain_of(a), _chain_of(b))
	var pos := (a.position + b.position) / 2.0
	var vel := (a.linear_velocity + b.linear_velocity) / 2.0
	var old_r := a.radius
	_remove_pebble(a)
	_remove_pebble(b)
	merges += 1
	best_chain = maxi(best_chain, depth)
	var mult := PebbleDefs.chain_multiplier(depth)

	if lvl >= PebbleDefs.MAX_LEVEL:
		# two max pebbles: both pop for a big bonus, freeing lots of space
		var bonus := int(round(PebbleDefs.MAX_MERGE_BONUS * mult))
		_add_score(bonus)
		Effects.spawn_burst(fx_layer, pos, Palette.GOLD, old_r * 1.4, merges)
		Effects.spawn_popup(fx_layer, pos, "+%d" % bonus, Palette.GOLD.darkened(0.2), 54)
		_shake = 14.0
		Feedback.haptic(45)
		Audio.play("levelup")
		if objective:
			objective.on_merge(lvl, depth)
			hud.update_objective(objective)
		Progress.record_merge(lvl, depth)
		merged.emit(lvl, depth)
		return

	var new_level := lvl + 1
	var nr := PebbleDefs.radius(new_level)
	pos.x = clampf(pos.x, INNER.position.x + nr, INNER.end.x - nr)
	pos.y = minf(pos.y, INNER.end.y - nr)
	var p := spawn_pebble(new_level, pos, vel * 0.5, old_r)
	p.chain_depth = depth

	var gained := int(round(PebbleDefs.merge_score(new_level) * mult))
	_add_score(gained)
	var col := PebbleDefs.color(new_level)
	Effects.spawn_burst(fx_layer, pos, col, nr, merges)
	Effects.spawn_popup(fx_layer, pos + Vector2(0, -nr * 0.4), "+%d" % gained, col.darkened(0.25), 30 + new_level * 2)
	if depth >= 2:
		Effects.spawn_popup(fx_layer, Vector2(INNER.get_center().x, INNER.position.y + 140.0),
			L.f("Chain ×%d", depth), Palette.PRIMARY_DARK, 44 + mini(depth, 6) * 4)
	Audio.play_merge(new_level)
	if depth >= 2:
		Audio.play("chain", 0.0, 0.0, 1.0 + 0.06 * mini(depth - 2, 6))
	if new_level > _round_best_level and new_level >= 5:
		Audio.play("levelup", 0.0, 0.5)
	_round_best_level = maxi(_round_best_level, new_level)
	if new_level >= 7:
		_shake = maxf(_shake, 4.0 + (new_level - 7) * 3.0)
	Feedback.haptic(12 + new_level * 3)
	if objective:
		objective.on_merge(new_level, depth)
		hud.update_objective(objective)
	Progress.record_merge(new_level, depth)
	_tutorial_after_merge()
	merged.emit(new_level, depth)


func _add_score(v: int) -> void:
	score += v
	hud.set_score(score)
	if objective:
		objective.on_score(score)
		hud.update_objective(objective)
	score_changed.emit(score)


## Fail-safe: anything that somehow escapes the jar is put back inside.
func _sanitize_board() -> void:
	for p in pebbles:
		var pos := p.position
		var bad := is_nan(pos.x) or is_nan(pos.y)
		if not bad:
			bad = pos.x < INNER.position.x - 30.0 or pos.x > INNER.end.x + 30.0 or pos.y > INNER.end.y + 30.0
		if bad:
			var r := p.radius
			var fixed := Vector2(
				clampf(pos.x if not is_nan(pos.x) else INNER.get_center().x, INNER.position.x + r, INNER.end.x - r),
				DROP_Y)
			PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, fixed))
			PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
			push_warning("Game: pebble %d escaped the jar and was restored" % p.uid)


func is_danger_pebble(p: Pebble) -> bool:
	return not p.consumed and game_time - p.born_time >= DANGER_GRACE and p.position.y - p.radius < DANGER_Y


func _update_danger(delta: float) -> void:
	var over := false
	for p in pebbles:
		if is_danger_pebble(p):
			over = true
			break
	if over:
		danger_time += delta
		if not SaveManager.tutorial_seen("danger"):
			SaveManager.mark_tutorial("danger")
			tutorial.show_hint("Keep pebbles below the red line, or the round ends!", _screen_y(DANGER_Y + 30.0), 3.5)
	else:
		danger_time = maxf(danger_time - delta * 2.0, 0.0)
	danger_line.intensity = 0.0 if danger_time <= 0.0 else maxf(0.3, danger_time / DANGER_LIMIT)
	if danger_time >= DANGER_LIMIT:
		_trigger_game_over()


func _update_guide() -> void:
	if not _guide.visible:
		return
	var r := PebbleDefs.radius(current_level)
	var from := world.to_global(Vector2(_held_x, DROP_Y + r))
	var to := world.to_global(Vector2(_held_x, INNER.end.y))
	var q := PhysicsRayQueryParameters2D.create(from, to)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	var end_y := INNER.end.y
	if not hit.is_empty():
		end_y = world.to_local(hit["position"]).y
	_guide.top = DROP_Y + r + 6.0
	_guide.bottom = end_y - 4.0
	_guide.queue_redraw()


func _process(delta: float) -> void:
	var r := PebbleDefs.radius(current_level)
	var target := clampf(aim_x, INNER.position.x + r + 1.0, INNER.end.x - r - 1.0)
	_held_x = lerpf(_held_x, target, minf(1.0, delta * 22.0))
	_bob_t += delta
	held_art.position = Vector2(_held_x, DROP_Y + sin(_bob_t * 3.0) * 3.0)
	_guide.position.x = _held_x
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 40.0, 0.0)
		_apply_view()


## Centering and screen shake go through the canvas transform, never through
## node transforms: moving a RigidBody's parent would teleport the bodies.
func _apply_view() -> void:
	var off := _world_offset
	if _shake > 0.0:
		off += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	get_viewport().canvas_transform = Transform2D(0.0, off)


# ------------------------------------------------------------------ boosters

func on_booster_pressed(kind: String) -> void:
	if state != State.PLAYING:
		return
	if targeting == kind:
		cancel_targeting()
		return
	cancel_targeting()
	if Progress.booster_count(kind) <= 0:
		_open_modal()
		booster_panel.show_offer(kind)
		return
	if kind == "shuffle":
		if use_booster("shuffle", null):
			return
		Toasts.show_toast("shuffle", L.t("Nothing to shuffle yet"))
		return
	targeting = kind
	_aiming = false
	_pending_drop = false
	hud.show_targeting(kind)


func cancel_targeting() -> void:
	if targeting == "":
		return
	targeting = ""
	hud.hide_targeting()


func _try_target(pos: Vector2) -> void:
	var p := pebble_at(pos)
	if p == null:
		return
	var kind := targeting
	if use_booster(kind, p):
		cancel_targeting()
	elif kind == "upgrade":
		Toasts.show_toast("upgrade", L.t("Already at max level"))


## Applies a booster and consumes it only if the effect happened.
func use_booster(kind: String, target: Pebble) -> bool:
	if state != State.PLAYING or Progress.booster_count(kind) <= 0:
		return false
	var ok := false
	match kind:
		"hammer": ok = apply_hammer(target)
		"upgrade": ok = apply_upgrade(target)
		"shuffle": ok = apply_shuffle()
	if ok:
		Progress.consume_booster(kind)
		_dirty = true
		Feedback.haptic(30)
		booster_applied.emit(kind)
	return ok


func pebble_at(pos: Vector2) -> Pebble:
	var best: Pebble = null
	var best_d := INF
	for p in pebbles:
		var d := p.position.distance_to(pos)
		if d <= p.radius + 10.0 and d < best_d:
			best_d = d
			best = p
	return best


func apply_hammer(p: Pebble) -> bool:
	if p == null or p.consumed or not p in pebbles:
		return false
	Effects.spawn_burst(fx_layer, p.position, PebbleDefs.color(p.level), p.radius * 1.2, p.uid)
	_shake = maxf(_shake, 6.0)
	Audio.play("smash")
	_remove_pebble(p)
	_wake_all()
	return true


func apply_upgrade(p: Pebble) -> bool:
	if p == null or p.consumed or not p in pebbles or p.level >= PebbleDefs.MAX_LEVEL:
		return false
	var new_level := p.level + 1
	var nr := PebbleDefs.radius(new_level)
	var pos := p.position
	pos.x = clampf(pos.x, INNER.position.x + nr, INNER.end.x - nr)
	pos.y = minf(pos.y, INNER.end.y - nr)
	var old_r := p.radius
	var rot := p.rotation
	_remove_pebble(p)
	var np := spawn_pebble(new_level, pos, Vector2.ZERO, old_r)
	np.rotation = rot
	Effects.spawn_burst(fx_layer, pos, PebbleDefs.color(new_level), nr, np.uid)
	Audio.play("booster")
	_wake_all()
	if objective:
		objective.on_board_level(new_level)
		hud.update_objective(objective)
		if objective.is_complete():
			_trigger_win.call_deferred()
	return true


## Re-packs every pebble in random order from the floor up. Bodies are
## teleported (no deletion), velocities zeroed and the danger grace restarted.
func apply_shuffle() -> bool:
	var list: Array[Pebble] = []
	for p in pebbles:
		if not p.consumed:
			list.append(p)
	if list.size() < 2:
		return false
	var srng := RandomNumberGenerator.new()
	srng.randomize()
	for i in range(list.size() - 1, 0, -1):
		var j := srng.randi_range(0, i)
		var tmp := list[i]
		list[i] = list[j]
		list[j] = tmp
	# bigger pebbles first keeps rows dense and the pile stable
	list.sort_custom(func(a: Pebble, b: Pebble) -> bool: return a.level > b.level)
	var gap := 3.0
	var x := INNER.position.x + gap
	var floor_y := INNER.end.y
	var row_h := 0.0
	for p in list:
		var d := p.radius * 2.0
		if x + d > INNER.end.x - gap:
			floor_y -= row_h + gap
			x = INNER.position.x + gap
			row_h = 0.0
		var pos := Vector2(x + p.radius, floor_y - p.radius - 1.0)
		x += d + gap
		row_h = maxf(row_h, d)
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(p.rotation, pos))
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_state(p.get_rid(), PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, 0.0)
		p.born_time = game_time
		p.chain_depth = 0
		p.kick_squash(3.0)
	danger_time = 0.0
	_wake_all()
	Audio.play("booster")
	return true


func _wake_all() -> void:
	for q in pebbles:
		q.sleeping = false


func _open_modal() -> void:
	state = State.PAUSED
	_aiming = false
	get_tree().paused = true


func _close_modal() -> void:
	if state == State.PAUSED and not pause_panel.visible:
		get_tree().paused = false
		state = State.PLAYING


# ------------------------------------------------------------------ tutorial

func _screen_y(world_y: float) -> float:
	return (world.get_global_transform_with_canvas() * Vector2(0, world_y)).y


func _screen_pos(p: Vector2) -> Vector2:
	return world.get_global_transform_with_canvas() * p


func _start_tutorial() -> void:
	if state != State.PLAYING or not is_inside_tree():
		return
	if not SaveManager.tutorial_seen("drop"):
		tutorial.show_drag(_screen_pos(Vector2(200, DROP_Y + 60.0)), _screen_pos(Vector2(520, DROP_Y + 60.0)),
			"Drag to aim, release to drop", _screen_y(INNER.position.y + 220.0))


func _tutorial_after_drop() -> void:
	if not SaveManager.tutorial_seen("drop"):
		SaveManager.mark_tutorial("drop")
		tutorial.hide_all()
		if not SaveManager.tutorial_seen("merge"):
			tutorial.show_hint("Two pebbles of the same color merge into a bigger one!", _screen_y(INNER.position.y + 220.0), 0.0)
	elif drops == 15 and not SaveManager.tutorial_seen("booster"):
		SaveManager.mark_tutorial("booster")
		tutorial.show_hint("Stuck? Tap a booster below to smash, shuffle or upgrade.", _screen_y(INNER.end.y - 260.0), 4.0)


func _tutorial_after_merge() -> void:
	if not SaveManager.tutorial_seen("merge"):
		SaveManager.mark_tutorial("merge")
		tutorial.show_hint("Bigger pebbles score more. Quick merges in a row make a chain bonus!", _screen_y(INNER.position.y + 220.0), 3.5)


# ------------------------------------------------------------------ rewarded continue

## Player tapped "Continue" on the game over card: one rewarded ad per round.
func request_continue() -> void:
	if state != State.OVER or continue_used:
		return
	game_over_panel.set_continue_busy(true)
	var had_ad := Ads.is_rewarded_available()
	Ads.show_rewarded("continue",
		func(_placement: String) -> void: apply_continue(),
		func(earned: bool) -> void:
			if not earned and state == State.OVER:
				game_over_panel.show_ad_unavailable(had_ad))


## Revives the existing board. Only ever called from an EARNED reward.
func apply_continue() -> bool:
	if state != State.OVER or continue_used:
		return false
	continue_used = true
	game_over_panel.close()
	for p in pebbles:
		p.freeze = false
		p.born_time = game_time        # fresh danger grace for everyone
	if over_reason == "Out of drops!" and objective:
		objective.max_drops += CONTINUE_EXTRA_DROPS
		hud.update_objective(objective)
		_settle_t = 0.0
		Effects.spawn_popup(fx_layer, Vector2(INNER.get_center().x, INNER.position.y + 160.0),
			L.f("+%d drops!", CONTINUE_EXTRA_DROPS), Palette.MINT_DARK, 52)
	else:
		_rescue_board()
	danger_time = 0.0
	danger_line.intensity = 0.0
	state = State.PLAYING
	hud.set_boosters_enabled(true)
	_cooldown = 0.6
	held_art.visible = false
	_wake_all()
	_dirty = true
	Audio.play("booster")
	Feedback.haptic(30)
	return true


## Removes the pebbles that caused the overflow plus the highest few, so the
## player gets real breathing room. Returns how many were removed.
func _rescue_board() -> int:
	var sorted := pebbles.duplicate()
	sorted.sort_custom(func(a: Pebble, b: Pebble) -> bool:
		return a.position.y - a.radius < b.position.y - b.radius)
	var removed := 0
	for p: Pebble in sorted:
		var top := p.position.y - p.radius
		var must := top < DANGER_Y + 60.0
		var room := removed < 3 or top < DANGER_Y + 160.0
		if removed >= RESCUE_MAX_REMOVED or not (must or room):
			break
		Effects.spawn_burst(fx_layer, p.position, PebbleDefs.color(p.level), p.radius, p.uid)
		_remove_pebble(p)
		removed += 1
	Effects.spawn_popup(fx_layer, Vector2(INNER.get_center().x, INNER.position.y + 160.0), L.t("Rescued!"), Palette.MINT_DARK, 56)
	return removed
