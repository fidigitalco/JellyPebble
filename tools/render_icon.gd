extends SceneTree
## godot --headless --path . --script tools/render_icon.gd
## Rasterises icon.svg to the 1024px opaque App Store icon.
func _init() -> void:
	var img := Image.new()
	img.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg"), 1.0)
	img.convert(Image.FORMAT_RGB8)  # store icons must be opaque
	img.save_png("res://assets/icons/icon_1024.png")
	print("icon ", img.get_size())
	quit()
