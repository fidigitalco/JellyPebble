class_name MergeResolver
extends RefCounted
## Pure, deterministic merge resolution.
##
## Input: contact candidates gathered during one physics frame, each a Dictionary
##   { "a": int uid, "b": int uid, "level_a": int, "level_b": int }
## Output: Array of Vector2i(lower_uid, higher_uid) pairs that should merge this frame.
##
## Rules:
##  - Only equal levels merge.
##  - A pebble takes part in at most one merge per frame.
##  - Candidates are processed in ascending (lower_uid, higher_uid) order, so the
##    oldest pebbles always win ties regardless of contact report order.


static func resolve(candidates: Array) -> Array[Vector2i]:
	var unique := {}
	for c in candidates:
		var a: int = c["a"]
		var b: int = c["b"]
		if a == b:
			continue
		if int(c["level_a"]) != int(c["level_b"]):
			continue
		var key := Vector2i(mini(a, b), maxi(a, b))
		unique[key] = true

	var pairs: Array[Vector2i] = []
	for k in unique.keys():
		pairs.append(k)
	pairs.sort_custom(func(p: Vector2i, q: Vector2i) -> bool:
		return p.x < q.x or (p.x == q.x and p.y < q.y))

	var used := {}
	var result: Array[Vector2i] = []
	for p in pairs:
		if used.has(p.x) or used.has(p.y):
			continue
		used[p.x] = true
		used[p.y] = true
		result.append(p)
	return result
