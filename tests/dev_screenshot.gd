extends Node
## Dev helper: captures screenshots of the main screens into user://shots/.
##   godot --fixed-fps 60 --quit-after 3000 res://tests/dev_screenshot.tscn
func _ready() -> void:
	SaveManager.use_storage_prefix("shots")
	SaveManager.reset_all()
	for i in 6:
		SaveManager.complete_level(i + 1, 100, 60)
	SaveManager.submit_classic_score(1840)
	SaveManager.data["levels"]["unlocked"] = 12
	SaveManager.data["stats"]["games_played"] = 3
	Progress.add_coins(1250, "dev")
	Progress.record_merge(5, 2)
	DirAccess.make_dir_recursive_absolute("user://shots")
	var main: Main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _wait(60)
	_shot("daily")
	(main.current as HomeScreen)._daily.close()
	await _wait(10)
	_shot("home")
	main.show_shop()
	await _wait(40)
	_shot("shop_skins")
	(main.current as ShopScreen)._select_tab("jar")
	await _wait(10)
	_shot("shop_jars")
	main.start_level(10)
	await _wait(40)
	var g := main.current as Game
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 14:
		g.drop_at(rng.randf_range(100, 620))
		await _wait(30)
	g.on_booster_pressed("hammer")
	await _wait(10)
	_shot("game_targeting")
	print("shots in ", ProjectSettings.globalize_path("user://shots"))
	SaveManager.reset_all()
	get_tree().quit()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % name)
