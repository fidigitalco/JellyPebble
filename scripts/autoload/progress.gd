extends Node
## Economy and meta-progression: coins, boosters, daily reward, daily challenge,
## achievements and cosmetics ownership. Gameplay reports events here; this
## node decides rewards and persists them through SaveManager.

signal coins_changed(total: int)
signal boosters_changed
signal achievement_unlocked(def: Dictionary)
signal challenge_completed(def: Dictionary)
signal cosmetics_changed

const BOOSTERS := ["hammer", "shuffle", "upgrade"]
const BOOSTER_PRICES := {"hammer": 150, "shuffle": 100, "upgrade": 200}
const BOOSTER_NAMES := {"hammer": "Hammer", "shuffle": "Shuffle", "upgrade": "Upgrade"}
const CLASSIC_POINTS_PER_COIN := 40
const LEVEL_REPLAY_DIVISOR := 4

var date_override := ""   ## tests set this to simulate days


func _ready() -> void:
	L.apply()
	Cosmetics.apply()


func today() -> String:
	return date_override if date_override != "" else Time.get_date_string_from_system()


# ------------------------------------------------------------------ coins

func coins() -> int:
	return int(SaveManager.data.get("coins", 0))


func add_coins(amount: int, source: String) -> void:
	if amount <= 0:
		return
	SaveManager.data["coins"] = coins() + amount
	SaveManager.save_data()
	Analytics.track("coins_earned", {"amount": amount, "source": source})
	coins_changed.emit(coins())


func spend_coins(amount: int, reason: String) -> bool:
	if amount < 0 or coins() < amount:
		return false
	SaveManager.data["coins"] = coins() - amount
	SaveManager.save_data()
	Analytics.track("coins_spent", {"amount": amount, "reason": reason})
	coins_changed.emit(coins())
	return true


# ------------------------------------------------------------------ boosters

func booster_count(kind: String) -> int:
	return int(SaveManager.data["boosters"].get(kind, 0))


func add_booster(kind: String, amount: int = 1) -> void:
	if not kind in BOOSTERS:
		return
	SaveManager.data["boosters"][kind] = booster_count(kind) + amount
	SaveManager.save_data()
	boosters_changed.emit()


## Consumes one booster. Call only once the effect has actually been applied.
func consume_booster(kind: String) -> bool:
	if booster_count(kind) <= 0:
		return false
	SaveManager.data["boosters"][kind] = booster_count(kind) - 1
	SaveManager.save_data()
	Analytics.track("booster_used", {"kind": kind})
	boosters_changed.emit()
	return true


func buy_booster(kind: String) -> bool:
	if not spend_coins(BOOSTER_PRICES.get(kind, 999999), "booster_" + kind):
		return false
	add_booster(kind)
	return true


# ------------------------------------------------------------------ ad rewards

func booster_ads_left_today() -> int:
	var b: Dictionary = SaveManager.data["ad_boosters"]
	if b["date"] != today():
		return AdConfig.BOOSTER_ADS_PER_DAY
	return maxi(AdConfig.BOOSTER_ADS_PER_DAY - int(b["count"]), 0)


## Call from the rewarded-ad reward callback only.
func grant_booster_from_ad(kind: String) -> bool:
	if booster_ads_left_today() <= 0:
		return false
	var b: Dictionary = SaveManager.data["ad_boosters"]
	if b["date"] != today():
		b["date"] = today()
		b["count"] = 0
	b["count"] = int(b["count"]) + 1
	add_booster(kind)
	return true


## The ad bonus unlocks once today's daily reward is claimed, once per day.
func daily_ad_bonus_available() -> bool:
	var d: Dictionary = SaveManager.data["daily"]
	return d["last_claim"] == today() and d.get("ad_bonus_date", "") != today()


## Call from the rewarded-ad reward callback only.
func claim_daily_ad_bonus() -> bool:
	if not daily_ad_bonus_available():
		return false
	SaveManager.data["daily"]["ad_bonus_date"] = today()
	add_coins(AdConfig.DAILY_AD_BONUS_COINS, "ad_daily_bonus")
	return true


# ------------------------------------------------------------------ cosmetics

func owns(item_id: String) -> bool:
	return item_id in SaveManager.data["cosmetics"]["owned"]


func buy_cosmetic(item_id: String) -> bool:
	var it := Cosmetics.item(item_id)
	if it.is_empty() or owns(item_id) or int(it["price"]) < 0:
		return false
	if not spend_coins(int(it["price"]), "cosmetic_" + item_id):
		return false
	_grant_cosmetic(item_id)
	return true


func select_cosmetic(item_id: String) -> bool:
	var it := Cosmetics.item(item_id)
	if it.is_empty() or not owns(item_id):
		return false
	SaveManager.data["cosmetics"]["selected"][it["cat"]] = item_id
	SaveManager.save_data()
	Cosmetics.apply()
	cosmetics_changed.emit()
	return true


func _grant_cosmetic(item_id: String) -> void:
	if not owns(item_id):
		SaveManager.data["cosmetics"]["owned"].append(item_id)
		SaveManager.save_data()
	cosmetics_changed.emit()


# ------------------------------------------------------------------ daily reward

func daily_available() -> bool:
	return Daily.can_claim(today(), str(SaveManager.data["daily"]["last_claim"]))


func daily_index() -> int:
	return int(SaveManager.data["daily"]["index"])


## Returns {coins, skin} granted, or {} if already claimed today.
func claim_daily() -> Dictionary:
	if not daily_available():
		return {}
	var d: Dictionary = SaveManager.data["daily"]
	var idx := int(d["index"])
	var amount := Daily.reward_for_index(idx)
	var skin := ""
	if Daily.is_day7(idx):
		if owns(Daily.DAY7_SKIN):
			amount += Daily.DAY7_DUPLICATE_BONUS
		else:
			skin = Daily.DAY7_SKIN
			_grant_cosmetic(skin)
	d["last_claim"] = today()
	d["index"] = idx + 1
	d["total"] = int(d["total"]) + 1
	add_coins(amount, "daily")
	Analytics.track("daily_reward_claimed", {"day": posmod(idx, 7) + 1})
	check_achievements()
	return {"coins": amount, "skin": skin}


# ------------------------------------------------------------------ daily challenge

func challenge() -> Dictionary:
	var c: Dictionary = SaveManager.data["challenge"]
	if c["date"] != today():
		var def := Daily.challenge_for(today())
		c["date"] = today()
		c["id"] = def["id"]
		c["progress"] = 0
		c["done"] = false
		SaveManager.save_data()
	return c


func challenge_def() -> Dictionary:
	var id: String = challenge()["id"]
	for d in Daily.CHALLENGES:
		if d["id"] == id:
			return d
	return Daily.CHALLENGES[0]


func _challenge_event(stat: String, value: int, accumulate: bool) -> void:
	var c := challenge()
	if c["done"]:
		return
	var def := challenge_def()
	if def["stat"] != stat:
		return
	if accumulate:
		c["progress"] = int(c["progress"]) + value
	else:
		c["progress"] = maxi(int(c["progress"]), value)
	if int(c["progress"]) >= int(def["goal"]):
		c["done"] = true
		add_coins(Daily.CHALLENGE_COINS, "challenge")
		challenge_completed.emit(def)
	SaveManager.save_data()


# ------------------------------------------------------------------ gameplay events

func record_merge(new_level: int, chain_depth: int) -> void:
	var st: Dictionary = SaveManager.data["stats"]
	st["total_merges"] = int(st["total_merges"]) + 1
	st["max_level"] = maxi(int(st["max_level"]), new_level)
	if chain_depth >= 2:
		st["chains"] = int(st["chains"]) + 1
		st["best_chain"] = maxi(int(st["best_chain"]), chain_depth)
	_challenge_event("merges", 1, true)
	_challenge_event("make_level", new_level, false)
	_challenge_event("chain", chain_depth, false)
	check_achievements()


## Classic round finished. Returns coins earned. already_paid_score is the score
## that was paid out at an earlier game over of the same (continued) round.
func record_classic_end(score: int, already_paid_score: int = 0) -> int:
	_challenge_event("classic_score", score, false)
	var earned := score / CLASSIC_POINTS_PER_COIN - already_paid_score / CLASSIC_POINTS_PER_COIN
	add_coins(earned, "classic")
	check_achievements()
	return earned


## Level won. Returns {coins, booster}.
func record_level_complete(level_id: int, first_clear: bool, level_coins: int) -> Dictionary:
	var earned := level_coins if first_clear else maxi(level_coins / LEVEL_REPLAY_DIVISOR, 5)
	add_coins(earned, "level")
	var booster := ""
	if first_clear and level_id % 5 == 0:
		booster = BOOSTERS[(level_id / 5 - 1) % BOOSTERS.size()]
		add_booster(booster)
	_challenge_event("levels", 1, true)
	Analytics.track("level_completed", {"level": level_id, "first": first_clear})
	check_achievements()
	return {"coins": earned, "booster": booster}


# ------------------------------------------------------------------ achievements

func stats_snapshot() -> Dictionary:
	var st: Dictionary = SaveManager.data["stats"]
	return {
		"merges": int(st["total_merges"]),
		"chains": int(st["chains"]),
		"best_chain": int(st["best_chain"]),
		"max_level": int(st["max_level"]),
		"best_score": SaveManager.get_best_score(),
		"levels_done": SaveManager.completed_count(),
		"daily_total": int(SaveManager.data["daily"]["total"]),
	}


func is_unlocked(id: String) -> bool:
	return SaveManager.data["achievements"].has(id)


## Unlocks and pays every newly met achievement exactly once.
func check_achievements() -> void:
	var stats := stats_snapshot()
	for def in Achievements.LIST:
		if is_unlocked(def["id"]) or not Achievements.is_met(def, stats):
			continue
		SaveManager.data["achievements"][def["id"]] = true
		add_coins(int(def["coins"]), "achievement")
		achievement_unlocked.emit(def)
