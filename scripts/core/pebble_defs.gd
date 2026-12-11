class_name PebbleDefs
extends RefCounted
## Static data for the 10 pebble levels. Levels are 1-based everywhere.

const MAX_LEVEL := 10

const RADII: Array[float] = [22.0, 30.0, 40.0, 50.0, 62.0, 76.0, 92.0, 108.0, 126.0, 146.0]

const COLORS: Array[Color] = [
	Color("#ff7a8a"), # 1 coral
	Color("#ff9f43"), # 2 tangerine
	Color("#ffd23f"), # 3 lemon
	Color("#8bd346"), # 4 lime
	Color("#2ec4b6"), # 5 mint
	Color("#4da8ff"), # 6 sky
	Color("#6c63ff"), # 7 iris
	Color("#b565d9"), # 8 grape
	Color("#e84393"), # 9 berry
	Color("#2d3561"), # 10 midnight (gold emblem)
]

const NAMES: Array[String] = [
	"Dewdrop", "Pip", "Gumdrop", "Sprout", "Lagoon",
	"Skyball", "Iris", "Plum", "Ruby Jelly", "Moonpebble",
]

## Points awarded for CREATING a pebble of the given level (index = level - 1).
const MERGE_SCORES: Array[int] = [0, 6, 12, 20, 30, 42, 56, 72, 90, 110]

## Bonus for merging two max-level pebbles (both vanish).
const MAX_MERGE_BONUS := 250

## Spawn weights for levels 1..5 (only small pebbles are ever dropped).
const SPAWN_WEIGHTS: Array[int] = [34, 28, 20, 12, 6]


static func is_valid(level: int) -> bool:
	return level >= 1 and level <= MAX_LEVEL


static func radius(level: int) -> float:
	return RADII[clampi(level, 1, MAX_LEVEL) - 1]


## Active cosmetic skin (set by Cosmetics.apply). Empty = default colors.
static var skin_palette: Array[Color] = []


static func color(level: int) -> Color:
	var i := clampi(level, 1, MAX_LEVEL) - 1
	if skin_palette.size() == MAX_LEVEL:
		return skin_palette[i]
	return COLORS[i]


## Number printed on the pebble: 2, 4, 8 ... 1024. Two equal numbers merge into their sum.
static func value(level: int) -> int:
	return 1 << clampi(level, 1, MAX_LEVEL)


## Name shown in goals and toasts: the pebble's number.
static func display_name(level: int) -> String:
	return str(value(level))


## The old flavour name ("Moonpebble"), translated. Kept for achievements text.
static func flavour_name(level: int) -> String:
	return L.t(NAMES[clampi(level, 1, MAX_LEVEL) - 1])


static func merge_score(new_level: int) -> int:
	return MERGE_SCORES[clampi(new_level, 1, MAX_LEVEL) - 1]


## Score multiplier for chain depth (1 = plain merge).
static func chain_multiplier(depth: int) -> float:
	return 1.0 + 0.5 * float(maxi(depth - 1, 0))


static func roll_spawn_level(rng: RandomNumberGenerator, max_level: int = 5) -> int:
	var cap := clampi(max_level, 1, SPAWN_WEIGHTS.size())
	var total := 0
	for i in cap:
		total += SPAWN_WEIGHTS[i]
	var pick := rng.randi_range(0, total - 1)
	for i in cap:
		pick -= SPAWN_WEIGHTS[i]
		if pick < 0:
			return i + 1
	return 1
