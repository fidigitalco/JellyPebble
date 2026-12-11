extends Node
## Records real gameplay as a 30 fps JPG sequence (1080x1920) plus a JSON list
## of sound events, for the Remotion marketing videos in video-renderer/.
##   godot --fixed-fps 60 --quit-after 4000 res://tools/capture_gameplay.tscn
## Output: video-renderer/public/gameplay/f_0000.jpg … and events.json

const OUT_DIR := "res://video-renderer/public/gameplay"
const SIZE := Vector2i(1080, 1920)
const SECONDS := 11.0
const DROP_EVERY := 0.62   # seconds between drops (game cooldown is 0.45)

var vp: SubViewport
var main: Main
var g: Game
var frame := 0
var events: Array = []


func _ready() -> void:
	SaveManager.use_storage_prefix("capture")
	SaveManager.reset_all()
	var d := SaveManager.data
	d["settings"]["music"] = false
	d["settings"]["sfx"] = false
	d["settings"]["language"] = "en"
	for k in d["tutorial"]:
		d["tutorial"][k] = true
	d["best_score"] = 5120
	d["coins"] = 1250
	SaveManager.save_data()
	L.apply()

	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	for f in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(f))

	vp = SubViewport.new()
	vp.size = SIZE
	vp.size_2d_override = Vector2i(720, 1280)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	main = load("res://scenes/main/main.tscn").instantiate()
	vp.add_child(main)
	await _frames(30)
	main.start_classic(false)
	await _frames(40)
	g = main.current as Game
	g.start_round(2024)
	await _seed_board()
	g.merged.connect(func(lvl: int, depth: int) -> void:
		events.append({"t": frame, "type": "merge", "level": lvl, "chain": depth}))
	g.pebble_dropped.connect(func(_lvl: int) -> void:
		events.append({"t": frame, "type": "drop"}))

	var total := int(SECONDS * 30)
	var next_drop := 8
	while frame < total:
		if frame >= next_drop and g.state == Game.State.PLAYING:
			g.aim_x = _choose_x()
			await _physics(1)
			g.drop_at(g.aim_x)
			next_drop = frame + int(DROP_EVERY * 30)
		await _physics(2)   # 60 Hz physics -> one 30 fps video frame
		_save_frame()
	var f := FileAccess.open(OUT_DIR + "/events.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"fps": 30, "frames": total, "score": g.score, "events": events}, "\t"))
	f.close()
	print("captured ", total, " frames, ", events.size(), " events, score ", g.score)
	SaveManager.reset_all()
	get_tree().quit()


func _seed_board() -> void:
	var floor_y := Game.INNER.end.y
	var layout := [[8, 180], [7, 520], [6, 600], [5, 330], [6, 120], [4, 450], [5, 250], [3, 560], [4, 140], [2, 380]]
	var y := floor_y - 150.0
	for e in layout:
		g.spawn_pebble(e[0], Vector2(e[1], y))
		y -= 34.0
		await _physics(10)
	await _physics(180)
	g.score = 1460
	g.hud.set_score(1460)


## Greedy aim (same idea as tests/level_bot.gd): land on an exposed pebble of
## the same level so the video shows merges, otherwise the deepest column.
func _choose_x() -> float:
	var lvl := g.current_level
	var best_x := -1.0
	var best_y := INF
	for p in g.pebbles:
		if p.level == lvl and p.position.y < best_y and absf(_surface(p.position.x) - (p.position.y - p.radius)) < 8.0:
			best_y = p.position.y
			best_x = p.position.x
	if best_x >= 0.0:
		return best_x
	var r := PebbleDefs.radius(lvl)
	var deepest := Game.INNER.get_center().x
	var deepest_y := -INF
	var x := Game.INNER.position.x + r
	while x <= Game.INNER.end.x - r:
		var s := _surface(x)
		if s > deepest_y + 1.0:
			deepest_y = s
			deepest = x
		x += 12.0
	return deepest


func _surface(x: float) -> float:
	var top := Game.INNER.end.y
	for p in g.pebbles:
		var dx := absf(p.position.x - x)
		if dx < p.radius:
			top = minf(top, p.position.y - sqrt(p.radius * p.radius - dx * dx))
	return top


func _save_frame() -> void:
	RenderingServer.force_draw(false)
	var img := vp.get_texture().get_image()
	img.save_jpg(OUT_DIR + "/f_%04d.jpg" % frame, 0.9)
	frame += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
