class_name Daily
extends RefCounted
## Pure date logic for daily rewards and daily challenges (unit tested).
## Dates are local "YYYY-MM-DD" strings.

const REWARDS := [50, 75, 100, 150, 200, 250, 300]
const DAY7_SKIN := "skin_aurora"
const DAY7_DUPLICATE_BONUS := 300   ## paid instead of the skin once it is owned
const CHALLENGE_COINS := 60

const CHALLENGES := [
	{"id": "merges", "text": "Make 40 merges", "stat": "merges", "goal": 40},
	{"id": "skyball", "text": "Create a Skyball", "stat": "make_level", "goal": 6},
	{"id": "classic", "text": "Score 800 in one Classic game", "stat": "classic_score", "goal": 800},
	{"id": "levels", "text": "Complete 2 levels", "stat": "levels", "goal": 2},
	{"id": "chain", "text": "Make a chain of 3", "stat": "chain", "goal": 3},
	{"id": "iris", "text": "Create an Iris", "stat": "make_level", "goal": 7},
]


static func day_number(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400.0)


## A reward is claimable once per calendar day. Clock moved backwards = wait.
static func can_claim(today: String, last_claim: String) -> bool:
	if last_claim == "":
		return true
	return day_number(today) > day_number(last_claim)


## Missing days never resets the cycle: the next claim is simply the next day.
static func reward_for_index(index: int) -> int:
	return REWARDS[posmod(index, REWARDS.size())]


static func is_day7(index: int) -> bool:
	return posmod(index, REWARDS.size()) == REWARDS.size() - 1


static func challenge_for(date: String) -> Dictionary:
	return CHALLENGES[posmod(day_number(date), CHALLENGES.size())]
