class_name Main
extends Node
## App root and screen router. Owns exactly one screen at a time and fades
## between them.

const GameScene := preload("res://scenes/game/game.tscn")

var current: Node
var _screen_layer: CanvasLayer
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	_screen_layer = CanvasLayer.new()
	_screen_layer.layer = 1
	add_child(_screen_layer)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Palette.CREAM
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	fade_layer.add_child(_fade)
	get_tree().set_auto_accept_quit(false)
	show_home()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if current is Game:
			(current as Game).save_classic_progress()
		get_tree().quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button: game -> pause, other screens -> home
		if current is Game:
			var g := current as Game
			if g.state == Game.State.PLAYING:
				g.pause_game()
			elif g.state == Game.State.PAUSED:
				g.resume_game()
		elif current is LevelSelectScreen or current is ShopScreen:
			show_home()


func show_home() -> void:
	var home := HomeScreen.new()
	home.play_level_pressed.connect(start_level)
	home.classic_pressed.connect(start_classic)
	home.levels_pressed.connect(show_levels)
	home.shop_pressed.connect(show_shop)
	_switch(home, true)


func show_levels() -> void:
	var sel := LevelSelectScreen.new()
	sel.back_pressed.connect(show_home)
	sel.level_chosen.connect(start_level)
	_switch(sel, true)


func show_shop() -> void:
	var shop := ShopScreen.new()
	shop.back_pressed.connect(show_home)
	_switch(shop, true)


func start_classic(resume: bool) -> void:
	var g: Game = GameScene.instantiate()
	g.configure_classic(resume)
	g.home_requested.connect(show_home)
	_switch(g, false)


func start_level(id: int) -> void:
	var def := LevelDB.get_level(id)
	if def.is_empty() or not SaveManager.is_level_unlocked(id):
		show_levels()
		return
	var g: Game = GameScene.instantiate()
	g.configure_level(def)
	g.home_requested.connect(show_home)
	g.next_level_requested.connect(start_level)
	_switch(g, false)


func _switch(next: Node, is_ui: bool) -> void:
	if _busy:
		next.queue_free()
		return
	_busy = true
	var had_screen := current != null
	if had_screen:
		var tw := create_tween()
		tw.tween_property(_fade, "modulate:a", 1.0, 0.16)
		await tw.finished
		# remove synchronously so the old screen's _exit_tree runs before the new one's _ready
		current.get_parent().remove_child(current)
		current.queue_free()
	get_tree().paused = false
	current = next
	if is_ui:
		_screen_layer.add_child(next)
	else:
		add_child(next)
	if had_screen:
		var tw2 := create_tween()
		tw2.tween_property(_fade, "modulate:a", 0.0, 0.2)
		await tw2.finished
	_busy = false
