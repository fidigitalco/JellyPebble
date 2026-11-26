class_name Feedback
extends RefCounted
## Haptics wrapper. Respects the vibration setting; no-op on desktop.


static func haptic(duration_ms: int, amplitude: float = -1.0) -> void:
	if not OS.has_feature("mobile"):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or not tree.root.has_node("SaveManager"):
		return
	if not bool(tree.root.get_node("SaveManager").get_setting("vibration", true)):
		return
	Input.vibrate_handheld(duration_ms, amplitude)
