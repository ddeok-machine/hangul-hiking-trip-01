extends RefCounted
## The 막걸리 아저씨's logic (Prompt 9g-i; data: animals.seller), with no nodes.
##
## Whether he comes at all is a draw of the scene's seed (`chance`); with the dev kit he always
## does. He walks in with his 수레 from the nearest of the map `edges` to a parking spot picked
## from the same seed on land (clear of the lake, the travelers' starts and the things lying
## about), parks it and stays. `spot` is where the cart stands; he stands `man_offset` from it.
## Nothing hurts him and nothing targets him: he is not one of the crossing's animals.
##
##   Seller.rolls_present(config, seed) -> bool        the chance alone (no dev kit)
##   Seller.new(config, seed, stage, bounds, lake_center, lake_radius, clearance, starts, avoid, forced)
##   present, spot, entry, cart, man, heading, parked
##   tick(delta)                         walks him in, then he is parked
##   park_now()                          (tests) he is parked at once
##   tick_bark(delta, near) -> Dictionary   {} or a line (a {ko, en} pair), while `near` (a traveler within bark.range_m)

var config: Dictionary = {}
var present := false
## Where the cart parks, where it was at the start of the walk, where it is now, and where he is now.
var spot := Vector2.ZERO
var entry := Vector2.ZERO
var cart := Vector2.ZERO
var man := Vector2.ZERO
var heading := Vector2(1.0, 0.0)
var parked := false
## The edge he came in by ("west", "east", "far" or "near").
var edge := ""
## Seconds until the next bark (counts down only while a traveler is near).
var bark_left := 0.0
var last_bark := -1

## Prompt 9g-ii: "open" until the 멧돼지 rams his cart, then "wrecked" for the rest of the hike
## (the shop is closed for good, his barks stop).
const OPEN := "open"
const WRECKED := "wrecked"
var state := OPEN

var _offset := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _loot_rng := RandomNumberGenerator.new()  # (its own: the barks' sequence is not touched)


## The first draw of the seed: true in `chance` of the seeds.
static func rolls_present(seller_config: Dictionary, seed_value: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng.randf() < float(seller_config["chance"])


## `stage` is the whole walkable stage as a Rect2 over (x, z); `bounds` where a traveler's feet may
## stand now; the lake is a half disc (centre, radius, clearance) nobody goes in or beside; `starts`
## are the travelers' start spots and `avoid` the spots of what lies about. `forced` = present
## whatever the roll (the dev kit). Not present if no spot was found in `park.tries` draws.
@warning_ignore("shadowed_variable")
func _init(seller_config: Dictionary, seed_value: int, stage: Rect2, bounds: Rect2, lake_center: Vector2, lake_radius: float, clearance: float, starts: Array, avoid: Array, forced := false) -> void:
	config = seller_config
	_rng.seed = seed_value
	_loot_rng.seed = hash([seed_value, "loot"])
	var rolled := _rng.randf() < float(config["chance"])  # (the same first draw as rolls_present)
	_offset = Vector2(float(config["man_offset"][0]), float(config["man_offset"][1]))
	var park: Dictionary = config["park"]
	var inner := bounds.grow(-float(park["edge_m"]))
	for attempt in int(park["tries"]):
		var candidate := Vector2(_rng.randf_range(inner.position.x, inner.end.x), _rng.randf_range(inner.position.y, inner.end.y))
		if candidate.distance_to(lake_center) < lake_radius + float(park["clear_lake_m"]) + clearance and candidate.y <= lake_center.y + float(park["clear_lake_m"]):
			continue
		var clear := true
		for start in starts:
			clear = clear and candidate.distance_to(start) >= float(park["clear_start_m"])
		for other in avoid:
			clear = clear and candidate.distance_to(other) >= float(park["clear_item_m"])
		if clear:
			spot = candidate
			present = rolled or forced
			break
	if not present:
		return
	_choose_entry(stage)
	_bark_reset()
	cart = entry
	man = cart + _offset
	heading = (spot - entry).normalized()


## The nearest of the data's edges to the spot, and the cart's start `entry_margin_m` outside it.
func _choose_entry(stage: Rect2) -> void:
	var margin := float(config["entry_margin_m"])
	var best := INF
	for name_edge in config["edges"]:
		var distance := 0.0
		var at := Vector2.ZERO
		match String(name_edge):
			"west":
				distance = spot.x - stage.position.x
				at = Vector2(stage.position.x - margin, spot.y)
			"east":
				distance = stage.end.x - spot.x
				at = Vector2(stage.end.x + margin, spot.y)
			"far":
				distance = spot.y - stage.position.y
				at = Vector2(spot.x, stage.position.y - margin)
			"near":
				distance = stage.end.y - spot.y
				at = Vector2(spot.x, stage.end.y + margin)
			_:
				continue
		if distance < best:
			best = distance
			edge = String(name_edge)
			entry = at


## Walks the cart (and him with it) toward the spot at walk_mps; at the spot he is parked.
func tick(delta: float) -> void:
	if not present or parked:
		return
	var to := spot - cart
	var step := float(config["walk_mps"]) * delta
	if to.length() <= step:
		park_now()
		return
	heading = to.normalized()
	cart += heading * step
	man = cart + _offset


func park_now() -> void:
	if not present:
		return
	cart = spot
	man = cart + _offset
	parked = true


# ---- Barks ----

func _bark_reset() -> void:
	var bark: Dictionary = config["bark"]
	bark_left = _rng.randf_range(float(bark["min_s"]), float(bark["max_s"]))


## The 멧돼지 rammed the cart: the shop is closed for good and the barks stop. False if he is not
## there or is wrecked already.
func wreck() -> bool:
	if not present or state != OPEN:
		return false
	state = WRECKED
	return true


## `count` places round the cart for what spills out of it, seeded: evenly spread round it, each with
## a little jitter, `min_m` to `max_m` from the cart's spot.
func loot_spots(count: int, min_m: float, max_m: float) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var base := _loot_rng.randf() * TAU
	for i in count:
		var angle := base + TAU * float(i) / float(maxi(count, 1)) + _loot_rng.randf_range(-0.25, 0.25)
		spots.append(cart + Vector2.from_angle(angle) * _loot_rng.randf_range(min_m, max_m))
	return spots


## Counts the bark clock down while a traveler is near; at 0 returns a line of `barks` (never the
## same as the last one) and starts the clock again. {} otherwise (and always once he is wrecked).
## A line is a {"ko", "en"} pair (Prompt 9g-iii).
func tick_bark(delta: float, near: bool) -> Dictionary:
	if not present or not near or state != OPEN:
		return {}
	bark_left -= delta
	if bark_left > 0.0:
		return {}
	_bark_reset()
	var lines: Array = config["barks"]
	var pick := _rng.randi_range(0, lines.size() - 1)
	if pick == last_bark and lines.size() > 1:
		pick = (pick + 1) % lines.size()
	last_bark = pick
	return (lines[pick] as Dictionary).duplicate()
