class_name Cosmetics
extends RefCounted
## Cosmetic catalog and the currently applied look. Purely visual: sizes,
## physics and spawn rules never depend on anything here.

const CATEGORIES := ["skin", "jar", "bg", "fx"]
const CATEGORY_TITLES := {"skin": "Pebbles", "jar": "Jars", "bg": "Backgrounds", "fx": "Effects"}

## price 0 = free default, -1 = not for sale (reward only)
const ITEMS := {
	# ---- pebble skins (10 colors, one per level)
	"skin_classic": {"cat": "skin", "name": "Classic", "price": 0, "colors": []},
	"skin_pastel": {"cat": "skin", "name": "Pastel", "price": 600, "colors": [
		"#ffa3b1", "#ffbe8a", "#ffe17d", "#b3e48f", "#86ddd2", "#94c8ff", "#aaa4ff", "#d6a3ec", "#f598c6", "#6d76c2"]},
	"skin_gem": {"cat": "skin", "name": "Gemstone", "price": 900, "colors": [
		"#e63950", "#f2711c", "#f6c90e", "#3cb043", "#0fa3a3", "#1e6fd9", "#4b3fd1", "#8e2fc2", "#c2185b", "#1a1f3d"]},
	"skin_candy": {"cat": "skin", "name": "Candy Pop", "price": 1200, "colors": [
		"#ff5f7e", "#ff8f3f", "#ffd93d", "#9be15d", "#1fd1b8", "#3aa0ff", "#8266ff", "#e05cff", "#ff3d8b", "#43206b"]},
	"skin_aurora": {"cat": "skin", "name": "Aurora", "price": -1, "colors": [
		"#ff7eb3", "#ff9e7a", "#ffd479", "#8ff0a4", "#59e3e3", "#6fb6ff", "#9d8bff", "#cf8bff", "#ff6fb0", "#0f2b46"]},
	# ---- jar themes
	"jar_glass": {"cat": "jar", "name": "Glass", "price": 0,
		"outer": Color(1, 1, 1, 0.62), "inner": Color("#fff3ec"), "cap": Color("#ffd9d2"), "grid": Color(0.85, 0.72, 0.74, 0.18)},
	"jar_mint": {"cat": "jar", "name": "Mint", "price": 400,
		"outer": Color("#d9f7f1"), "inner": Color("#f1fffb"), "cap": Color("#9fe6db"), "grid": Color(0.4, 0.75, 0.7, 0.18)},
	"jar_peach": {"cat": "jar", "name": "Peach Wood", "price": 500,
		"outer": Color("#f1d3b8"), "inner": Color("#fff3e6"), "cap": Color("#e0ae84"), "grid": Color(0.8, 0.6, 0.45, 0.2)},
	"jar_night": {"cat": "jar", "name": "Night", "price": 800,
		"outer": Color("#3b3355"), "inner": Color("#4a4268"), "cap": Color("#8a7fb5"), "grid": Color(1, 1, 1, 0.07)},
	# ---- backgrounds (top, bottom)
	"bg_cream": {"cat": "bg", "name": "Cream", "price": 0, "top": Color("#fff6ea"), "bottom": Color("#fde6dc")},
	"bg_sky": {"cat": "bg", "name": "Sky", "price": 300, "top": Color("#f1f8ff"), "bottom": Color("#d7e9fd")},
	"bg_lavender": {"cat": "bg", "name": "Lavender", "price": 300, "top": Color("#f8f3ff"), "bottom": Color("#e6dafc")},
	"bg_sunset": {"cat": "bg", "name": "Sunset", "price": 500, "top": Color("#fff2e5"), "bottom": Color("#ffd1cf")},
	# ---- merge effects
	"fx_splash": {"cat": "fx", "name": "Splash", "price": 0, "style": "splash"},
	"fx_stars": {"cat": "fx", "name": "Stars", "price": 450, "style": "stars"},
	"fx_petals": {"cat": "fx", "name": "Petals", "price": 450, "style": "petals"},
}


static func items_in(cat: String) -> Array[String]:
	var out: Array[String] = []
	for id in ITEMS.keys():
		if ITEMS[id]["cat"] == cat:
			out.append(id)
	return out


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func selected(cat: String) -> String:
	var sel: Dictionary = SaveManager.data["cosmetics"]["selected"]
	var id: String = sel.get(cat, "")
	if not ITEMS.has(id):
		id = items_in(cat)[0]
	return id


static func palette_of(skin_id: String) -> Array[Color]:
	var out: Array[Color] = []
	for c in item(skin_id).get("colors", []):
		out.append(Color(c))
	return out


## Pushes the selected skin into PebbleDefs so every renderer picks it up.
static func apply() -> void:
	PebbleDefs.skin_palette = palette_of(selected("skin"))


static func jar() -> Dictionary:
	return item(selected("jar"))


static func background() -> Dictionary:
	return item(selected("bg"))


static func fx_style() -> String:
	return item(selected("fx")).get("style", "splash")
