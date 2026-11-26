class_name Achievements
extends RefCounted
## Achievement catalog. Each entry is evaluated against a stats snapshot:
##   { merges, chains, best_chain, best_score, max_level, levels_done, daily_total }

const LIST := [
	{"id": "first_merge", "title": "First Merge", "desc": "Merge two pebbles", "stat": "merges", "goal": 1, "coins": 20},
	{"id": "first_chain", "title": "Chain Reaction", "desc": "Make your first chain", "stat": "chains", "goal": 1, "coins": 30},
	{"id": "lagoon", "title": "Deep Water", "desc": "Create a Lagoon (level 5)", "stat": "max_level", "goal": 5, "coins": 30},
	{"id": "score_1000", "title": "Four Digits", "desc": "Score 1,000 in Classic", "stat": "best_score", "goal": 1000, "coins": 50},
	{"id": "chain_4", "title": "Domino", "desc": "Make a chain of 4", "stat": "best_chain", "goal": 4, "coins": 60},
	{"id": "levels_10", "title": "Getting Good", "desc": "Complete 10 levels", "stat": "levels_done", "goal": 10, "coins": 60},
	{"id": "plum", "title": "Plum Perfect", "desc": "Create a Plum (level 8)", "stat": "max_level", "goal": 8, "coins": 80},
	{"id": "daily_7", "title": "Regular", "desc": "Claim 7 daily rewards", "stat": "daily_total", "goal": 7, "coins": 100},
	{"id": "merges_500", "title": "Merge Maniac", "desc": "Make 500 merges", "stat": "merges", "goal": 500, "coins": 100},
	{"id": "score_5000", "title": "High Roller", "desc": "Score 5,000 in Classic", "stat": "best_score", "goal": 5000, "coins": 150},
	{"id": "levels_30", "title": "On a Roll", "desc": "Complete 30 levels", "stat": "levels_done", "goal": 30, "coins": 150},
	{"id": "moon", "title": "Moonrise", "desc": "Create a Moonpebble (level 10)", "stat": "max_level", "goal": 10, "coins": 200},
	{"id": "levels_60", "title": "Pebble Master", "desc": "Complete 60 levels", "stat": "levels_done", "goal": 60, "coins": 400},
	{"id": "levels_100", "title": "Pebble Legend", "desc": "Complete all 100 levels", "stat": "levels_done", "goal": 100, "coins": 800},
]


static func progress(def: Dictionary, stats: Dictionary) -> int:
	return int(stats.get(def["stat"], 0))


static func is_met(def: Dictionary, stats: Dictionary) -> bool:
	return progress(def, stats) >= int(def["goal"])
