extends Node
## Renders store screenshots (English).
##   App Store (iPhone 6.1"/6.3", 1179x2556, default):
##     godot --fixed-fps 60 --quit-after 20000 res://tools/store_shots.tscn
##   Google Play (9:16, 1080x1920; Play rejects ratios above 2:1):
##     godot --fixed-fps 60 --quit-after 20000 res://tools/store_shots.tscn -- size=1080x1920 out=res://store/play/screenshots
##   Google Play feature graphic (1024x500):
##     godot --fixed-fps 60 --quit-after 2000 res://tools/store_shots.tscn -- feature out=res://store/play
## Output: <out>/*.png (raw game frames: <out>/raw/)
##
## The game runs inside a SubViewport rendered at full store resolution with a
## 720-wide 2D override, i.e. exactly how it is laid out on an iPhone.

var OUT := "res://store/screenshots/en"
var SIZE := Vector2i(1179, 2556)
var DESIGN := Vector2(720, 1561)   # 720 wide at the store aspect ratio

const SHOTS := [
	["01_gameplay", "Drop, merge & grow!", "Squishy jelly pebbles with real physics"],
	["02_levels", "100 handcrafted levels", "New goals, limits and puzzles"],
	["03_map", "Play at your own pace", "Level map plus an endless Classic mode"],
	["04_shop", "Unlock skins & themes", "Pebbles, jars, scenes and effects"],
	["05_daily", "Daily rewards", "Fresh challenges and achievements"],
	["06_home", "Play offline, anytime", "No account needed. Just relax and merge."],
]

const ROUND_SHADER := """
shader_type canvas_item;
uniform vec2 box_size;
uniform float radius = 64.0;
void fragment() {
	vec2 p = UV * box_size;
	vec2 q = min(p, box_size - p);
	float a = 1.0;
	if (q.x < radius && q.y < radius) {
		a = clamp(radius - length(vec2(radius) - q) + 0.5, 0.0, 1.0);
	}
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= a;
}
"""

var game_vp: SubViewport
var main: Main


func _ready() -> void:
	var feature := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			var wh := a.substr(5).split("x")
			SIZE = Vector2i(int(wh[0]), int(wh[1]))
			DESIGN = Vector2(720, roundf(720.0 * SIZE.y / SIZE.x))
		elif a.begins_with("out="):
			OUT = a.substr(4)
		elif a == "feature":
			feature = true
	if feature:
		await _feature_graphic()
		get_tree().quit()
		return
	SaveManager.use_storage_prefix("store")
	SaveManager.reset_all()
	_seed_progress()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/raw"))

	game_vp = SubViewport.new()
	game_vp.size = SIZE
	game_vp.size_2d_override = Vector2i(DESIGN)
	game_vp.size_2d_override_stretch = true
	game_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(game_vp)
	main = load("res://scenes/main/main.tscn").instantiate()
	game_vp.add_child(main)
	await _frames(40)

	var raws := {}
	raws["01_gameplay"] = await _shot_gameplay()
	raws["02_levels"] = await _shot_level()
	main.show_levels()
	await _frames(60)
	# show mostly cleared levels: put the current level near the bottom
	var scroll: ScrollContainer = main.current.find_children("*", "ScrollContainer", true, false)[0]
	scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - 820)
	await _frames(10)
	raws["03_map"] = _grab()
	main.show_shop()
	await _frames(60)
	raws["04_shop"] = _grab()
	main.show_home()
	await _frames(60)
	(main.current as HomeScreen)._daily.open()
	await _frames(40)
	raws["05_daily"] = _grab()
	(main.current as HomeScreen)._daily.close()
	await _frames(20)
	raws["06_home"] = _grab()

	for s in SHOTS:
		var raw: Image = raws[s[0]]
		raw.save_png(OUT + "/raw/%s.png" % s[0])
		var final := await _compose(raw, s[1], s[2])
		final.save_png(OUT + "/%s.png" % s[0])
		print("saved ", s[0], " ", final.get_size())
	SaveManager.reset_all()
	print("screenshots in ", ProjectSettings.globalize_path(OUT))
	get_tree().quit()


func _seed_progress() -> void:
	var d := SaveManager.data
	d["settings"]["music"] = false
	d["settings"]["sfx"] = false
	d["settings"]["language"] = "en"
	for k in d["tutorial"]:
		d["tutorial"][k] = true
	d["coins"] = 1250
	d["best_score"] = 5120
	d["stats"]["games_played"] = 40
	for i in 47:
		d["levels"]["completed"][str(i + 1)] = 500
	d["levels"]["unlocked"] = 48
	d["daily"]["index"] = 3
	d["daily"]["last_claim"] = "2000-01-01"
	SaveManager.save_data()
	L.apply()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _grab() -> Image:
	RenderingServer.force_draw(false)
	var img := game_vp.get_texture().get_image()
	assert(_brightness(img) > 0.05, "game frame is black")
	return img


func _shot_gameplay() -> Image:
	main.start_classic(false)
	await _frames(40)
	var g := main.current as Game
	g.start_round(77)
	var floor_y := Game.INNER.end.y
	# a pleasing settled pile: big pebbles low, small ones on top
	var layout := [
		[9, 200], [7, 470], [8, 590], [6, 120], [5, 330], [6, 455],
		[4, 560], [3, 250], [5, 150], [2, 620], [4, 380], [3, 470],
		[1, 300], [2, 210], [3, 540], [1, 410],
	]
	var y := floor_y - 160.0
	for e in layout:
		g.spawn_pebble(e[0], Vector2(e[1], y))
		y -= 30.0
		await _physics(10)
	await _physics(200)
	g.score = 2480
	g.hud.set_score(2480)
	g.aim_x = 410
	# trigger a real merge right before capturing for the burst + chain popup
	var r := PebbleDefs.radius(3)
	g.spawn_pebble(3, Vector2(300, Game.DANGER_Y + 120))
	g.spawn_pebble(3, Vector2(300 + r * 2.0 - 4.0, Game.DANGER_Y + 120))
	await _physics(4)
	Effects.spawn_popup(g.fx_layer, Vector2(Game.INNER.get_center().x, Game.INNER.position.y + 140.0),
		L.f("Chain ×%d", 3), Palette.PRIMARY_DARK, 56)
	await _frames(9)
	return _grab()


func _shot_level() -> Image:
	main.start_level(45)   # starts with a big 8-6-7 board: "Create a Ruby Jelly"
	await _frames(50)
	var g := main.current as Game
	g.level_intro._dismiss()
	for x in [140.0, 560.0, 300.0, 470.0, 200.0, 380.0]:
		g.drop_at(x)
		await _physics(40)
	await _physics(150)   # let score popups fade
	g.aim_x = 330
	await _frames(20)
	return _grab()


func _compose(raw: Image, title: String, subtitle: String) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)

	var root := Control.new()
	root.size = Vector2(SIZE)
	vp.add_child(root)
	var bg := _Gradient.new()
	bg.size = Vector2(SIZE)
	root.add_child(bg)

	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", UiKit.font())
	var k := SIZE.x / 1179.0
	t.add_theme_font_size_override("font_size", int(96 * k))
	t.add_theme_color_override("font_color", Color.WHITE)
	t.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.3, 0.35))
	t.add_theme_constant_override("shadow_offset_y", 6)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, SIZE.y * 0.059)
	t.size = Vector2(SIZE.x - 80, 130 * k)
	root.add_child(t)
	var st := Label.new()
	st.text = subtitle
	st.add_theme_font_override("font", UiKit.font())
	st.add_theme_font_size_override("font_size", int(50 * k))
	st.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.position = Vector2(60, SIZE.y * 0.059 + 135 * k)
	st.size = Vector2(SIZE.x - 120, 140 * k)
	root.add_child(st)

	# phone: dark bezel + rounded screen
	var top := SIZE.y * 0.059 + 290 * k
	var scale := minf(0.80, (SIZE.y * 0.975 - top) / SIZE.y)
	var screen := Vector2(SIZE) * scale
	var pos := Vector2((SIZE.x - screen.x) / 2.0, top)
	var bezel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1b1530")
	sb.set_corner_radius_all(92)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0.08, 0.04, 0.25, 0.45)
	sb.shadow_size = 40
	sb.shadow_offset = Vector2(0, 20)
	bezel.add_theme_stylebox_override("panel", sb)
	bezel.position = pos - Vector2(20, 20)
	bezel.size = screen + Vector2(40, 40)
	root.add_child(bezel)
	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(raw)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.position = pos
	tex.size = screen
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = ROUND_SHADER
	mat.shader = sh
	mat.set_shader_parameter("box_size", screen)
	mat.set_shader_parameter("radius", 72.0)
	tex.material = mat
	root.add_child(tex)

	# The SubViewport sometimes hands back an unrendered (black) frame; wait
	# until it has really drawn, and fail loudly instead of saving black PNGs.
	var img: Image
	for attempt in 20:
		await _frames(2)
		# Godot skips drawing while the window is hidden/occluded (macOS);
		# force a draw so SubViewports really render before we read them.
		RenderingServer.force_draw(false)
		img = vp.get_texture().get_image()
		if _brightness(img) > 0.05:
			break
	vp.queue_free()
	assert(_brightness(img) > 0.05, "compose produced a black frame")
	img.convert(Image.FORMAT_RGB8)
	return img


static func _brightness(img: Image) -> float:
	var s := 0.0
	var n := 0
	for y in range(0, img.get_height(), 64):
		for x in range(0, img.get_width(), 64):
			s += img.get_pixel(x, y).get_luminance()
			n += 1
	return s / maxf(n, 1)


class _Gradient extends Control:
	func _draw() -> void:
		var top := Color("#8a7bff")
		var bottom := Color("#4b3bc7")
		var r := Rect2(Vector2.ZERO, size)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]),
			PackedColorArray([top, top, bottom, bottom]))
		draw_circle(Vector2(size.x * 0.12, size.y * 0.06), 120, Color(1, 1, 1, 0.07), true, -1.0, true)
		draw_circle(Vector2(size.x * 0.92, size.y * 0.14), 70, Color(1, 1, 1, 0.07), true, -1.0, true)
		draw_circle(Vector2(size.x * 0.05, size.y * 0.55), 90, Color(1, 1, 1, 0.05), true, -1.0, true)


## Google Play feature graphic: 1024 x 500, no alpha.
func _feature_graphic() -> void:
	L.apply()
	var size := Vector2i(1024, 500)
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := Control.new()
	root.size = Vector2(size)
	vp.add_child(root)
	var bg := _Gradient.new()
	bg.size = Vector2(size)
	root.add_child(bg)
	var title := HBoxContainer.new()
	title.position = Vector2(56, 150)
	root.add_child(title)
	for part in [["Jelly", Palette.GOLD], ["Pebble", Color.WHITE]]:
		var l := Label.new()
		l.text = part[0]
		l.add_theme_font_override("font", UiKit.font())
		l.add_theme_font_size_override("font_size", 100)
		l.add_theme_color_override("font_color", part[1])
		l.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.3, 0.35))
		l.add_theme_constant_override("shadow_offset_y", 6)
		title.add_child(l)
	var tag := Label.new()
	tag.text = "Drop. Merge. Grow!"
	tag.add_theme_font_override("font", UiKit.font())
	tag.add_theme_font_size_override("font_size", 46)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	tag.position = Vector2(62, 290)
	root.add_child(tag)
	var holder := Node2D.new()
	root.add_child(holder)
	for sp in [[1, Vector2(760, 300), 135.0], [5, Vector2(900, 355), 90.0], [3, Vector2(850, 160), 70.0]]:
		var a := PebbleArt.new().setup(sp[0], sp[2])
		a.position = sp[1]
		holder.add_child(a)
	var img: Image
	for attempt in 20:
		await _frames(2)
		# Godot skips drawing while the window is hidden/occluded (macOS);
		# force a draw so SubViewports really render before we read them.
		RenderingServer.force_draw(false)
		img = vp.get_texture().get_image()
		if _brightness(img) > 0.05:
			break
	img.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	img.save_png(OUT + "/feature_graphic_1024x500.png")
	print("saved feature graphic")
