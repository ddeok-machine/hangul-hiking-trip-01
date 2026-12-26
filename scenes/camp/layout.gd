extends RefCounted
## The camp's seeded layout with no nodes (K2b): the trees, the rocks, the fuel pickups and the
## note's spot, from the camp.walk block and a seed. The same seed gives the same layout.
##
## Nothing that has to be found may be hidden: the camera looks down at pitch_deg from the near side
## (+z), so a tall prop hides the ground behind it (farther, smaller z) up to height / tan(pitch)
## away. A tree or rock that would hide the ring, the note, any pot spot or either corpse is never
## placed, and neither is fuel behind a prop. hides() is that one rule; the scene's tests use it too.
##
## Ground points are Vector2 over (x, z).

const FAR := Vector2(-9999.0, -9999.0)


## True if a vertical cylinder at `occluder_at` (radius, height) hides the ground point `target`
## (with `margin` of room round it) from a camera looking down at `pitch_deg` with its yaw at 0.
## The ray from the target to the camera climbs tan(pitch) per metre toward +z.
static func hides(pitch_deg: float, occluder_at: Vector2, radius: float, height: float, target: Vector2, margin: float) -> bool:
	var reach := radius + margin
	var across := absf(occluder_at.x - target.x)
	if across >= reach:
		return false
	var half := sqrt(reach * reach - across * across)
	if occluder_at.y + half <= target.y:  # entirely farther than the target: it hides nothing of it
		return false
	var enter := maxf(occluder_at.y - half, target.y)
	return (enter - target.y) * tan(deg_to_rad(pitch_deg)) <= height


## The trees' hiding body (a cylinder as wide as the crown, as high as the tree) and a rock's.
static func tree_body(cfg: Dictionary) -> Dictionary:
	var trees: Dictionary = cfg["trees"]
	return {"radius": float(trees["crown_radius_m"]), "height": float(trees["trunk_height_m"]) + float(trees["crown_height_m"]) - 0.3}


static func rock_body(size: float) -> Dictionary:
	return {"radius": size * 0.75, "height": size * 0.55}


## Where each traveler's body lies when dead (the middle), for both travelers.
static func corpse_spots(cfg: Dictionary) -> Array[Vector2]:
	var fire := _vec(cfg["fire_spot"]["at"])
	var out: Array[Vector2] = []
	for id in cfg["corpse"]["offsets"]:
		out.append(fire + _vec(cfg["corpse"]["offsets"][id]))
	return out


## What must stay in view: [{at, margin}] for the ring, the note, every pot spot and both corpses.
static func watch_list(cfg: Dictionary) -> Array[Dictionary]:
	var margins: Dictionary = cfg["layout"]["sight_margin_m"]
	var out: Array[Dictionary] = [{"at": _vec(cfg["fire_spot"]["at"]), "margin": float(margins["ring"])}, {"at": _vec(cfg["note"]["at"]), "margin": float(margins["note"])}]
	for spot in cfg["pot"]["spots"]:
		out.append({"at": _vec(spot), "margin": float(margins["pot"])})
	for at in corpse_spots(cfg):
		out.append({"at": at, "margin": float(margins["corpse"])})
	return out


## True if the body hides anything of `watch`.
static func hides_any(pitch_deg: float, at: Vector2, body: Dictionary, watch: Array[Dictionary]) -> bool:
	for item in watch:
		if hides(pitch_deg, at, float(body["radius"]), float(body["height"]), item["at"], float(item["margin"])):
			return true
	return false


## The whole layout: {"trees": [{at}], "rocks": [{at, size, depth, yaw}], "fuel": [{id, at}], "note": Vector2,
## "recipe_notes": [{id, at}]}. `dead`: a traveler arrives dead (the recipe notes may then guarantee one).
static func build(cfg: Dictionary, seed_value: int, dead := false) -> Dictionary:
	var width := float(cfg["stage"]["width"])
	var depth := float(cfg["stage"]["depth"])
	var pitch := float(cfg["camera"]["pitch_deg"])
	var tries := int(cfg["layout"]["tries"])
	var fire := _vec(cfg["fire_spot"]["at"])
	var note_at := _vec(cfg["note"]["at"])
	var watch := watch_list(cfg)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000003 + 7
	var keep_clear: Array[Dictionary] = [{"at": fire, "radius": float(cfg["fire_spot"]["place_radius_m"])}, {"at": note_at, "radius": 0.0}]
	for id in cfg["start"]:
		keep_clear.append({"at": _vec(cfg["start"][id]), "radius": 0.0})
	for spot in cfg["pot"]["spots"]:
		keep_clear.append({"at": _vec(spot), "radius": 0.0})
	for at in corpse_spots(cfg):
		keep_clear.append({"at": at, "radius": 0.0})
	var placed: Array[Vector2] = []
	var trees: Array[Dictionary] = []
	var rocks: Array[Dictionary] = []
	var tree_cfg: Dictionary = cfg["trees"]
	var tree_hide := tree_body(cfg)
	var attempts := 0
	while trees.size() < int(tree_cfg["count"]) and attempts < tries:
		attempts += 1
		var at := _spot(rng, width, depth, keep_clear, placed, float(tree_cfg["min_spacing_m"]), float(tree_cfg["clear_m"]))
		if at == FAR or hides_any(pitch, at, tree_hide, watch):
			continue
		placed.append(at)
		trees.append({"at": at})
	var rock_cfg: Dictionary = cfg["rocks"]
	var size_range: Array = rock_cfg["size_m"]
	attempts = 0
	while rocks.size() < int(rock_cfg["count"]) and attempts < tries:
		attempts += 1
		var at := _spot(rng, width, depth, keep_clear, placed, 1.2, float(rock_cfg["clear_m"]))
		if at == FAR:
			continue
		var size := rng.randf_range(float(size_range[0]), float(size_range[1]))
		var depth_scale := rng.randf_range(0.7, 1.0)
		var yaw := rng.randf() * TAU
		if hides_any(pitch, at, rock_body(size), watch):
			continue
		placed.append(at)
		rocks.append({"at": at, "size": size, "depth": depth_scale, "yaw": yaw})
	var fuel_found := _fuel(cfg, seed_value, trees, rocks)
	var reserve := _fuel_reserve(cfg, seed_value, trees, rocks, fuel_found)
	return {"trees": trees, "rocks": rocks, "fuel": fuel_found, "fuel_reserve": reserve, "note": note_at, "recipe_notes": _recipe_notes(cfg, seed_value, trees, rocks, fuel_found, reserve, dead)}


## The fuel pickups: `count` seeded spots that pass fuel_spot_ok(), each an item of fuel.items (the
## kinds dealt out in turn, then shuffled).
static func _fuel(cfg: Dictionary, seed_value: int, trees: Array[Dictionary], rocks: Array[Dictionary]) -> Array[Dictionary]:
	var fuel_cfg: Dictionary = cfg["fuel"]
	var width := float(cfg["stage"]["width"])
	var depth := float(cfg["stage"]["depth"])
	var edge := float(fuel_cfg["edge_m"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var spots: Array[Vector2] = []
	var attempts := 0
	while spots.size() < int(fuel_cfg["count"]) and attempts < int(cfg["layout"]["tries"]):
		attempts += 1
		var at := Vector2(rng.randf_range(edge, width - edge), rng.randf_range(-depth / 2.0 + edge, depth / 2.0 - edge))
		if fuel_spot_ok(cfg, at, spots, trees, rocks):
			spots.append(at)
	var kinds: Array = []
	for i in spots.size():
		kinds.append(String(fuel_cfg["items"][i % (fuel_cfg["items"] as Array).size()]))
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = swap
	var out: Array[Dictionary] = []
	for i in spots.size():
		out.append({"id": kinds[i], "at": spots[i]})
	return out


## K4a: which recipe notes lie on the ground this run: [{id, at}]. Between random.min and random.max of the pool
## (seeded), and with `dead` and dead_guarantee.on the guaranteed note is always one of them. Each spot passes
## fuel_spot_ok() against the fuel (spares included), the notes before it, the trees and the rocks: clear of the
## ring, the pot spots, the corpses and the first note, and in plain sight. Drawn after the fuel, so
## nothing else moves.
static func _recipe_notes(cfg: Dictionary, seed_value: int, trees: Array[Dictionary], rocks: Array[Dictionary], main: Array[Dictionary], reserve: Array[Vector2], dead: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var notes_cfg: Dictionary = cfg.get("recipe_notes", {})
	if notes_cfg.is_empty():
		return out
	var pool: Array = (notes_cfg["random"]["pool"] as Array).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 15485863 + 97
	var count := mini(rng.randi_range(int(notes_cfg["random"]["min"]), int(notes_cfg["random"]["max"])), pool.size())
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	var ids: Array = pool.slice(0, count)
	var guarantee: Dictionary = notes_cfg.get("dead_guarantee", {})
	if dead and bool(guarantee.get("on", false)) and not ids.has(guarantee["note"]) and count > 0:
		ids[count - 1] = guarantee["note"]
	var fuel_cfg: Dictionary = cfg["fuel"]
	var width := float(cfg["stage"]["width"])
	var depth := float(cfg["stage"]["depth"])
	var edge := float(fuel_cfg["edge_m"])
	var others: Array[Vector2] = []
	for entry in main:
		others.append(entry["at"])
	others.append_array(reserve)
	var attempts := 0
	while out.size() < count and attempts < int(cfg["layout"]["tries"]):
		attempts += 1
		var at := Vector2(rng.randf_range(edge, width - edge), rng.randf_range(-depth / 2.0 + edge, depth / 2.0 - edge))
		if fuel_spot_ok(cfg, at, others, trees, rocks):
			out.append({"id": String(ids[out.size()]), "at": at})
			others.append(at)
	return out


## K3b: spare fuel spots (burn.refill.reserve of them, drawn after the main ones, so those don't move):
## each passes fuel_spot_ok() against the pickups and the earlier spares. The camp puts a pickup on one
## when fuel would otherwise run out.
static func _fuel_reserve(cfg: Dictionary, seed_value: int, trees: Array[Dictionary], rocks: Array[Dictionary], main: Array[Dictionary]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var wanted := int(cfg.get("burn", {}).get("refill", {}).get("reserve", 0))
	if wanted <= 0:
		return out
	var fuel_cfg: Dictionary = cfg["fuel"]
	var width := float(cfg["stage"]["width"])
	var depth := float(cfg["stage"]["depth"])
	var edge := float(fuel_cfg["edge_m"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 104729 + 31
	var others: Array[Vector2] = []
	for entry in main:
		others.append(entry["at"])
	var attempts := 0
	while out.size() < wanted and attempts < int(cfg["layout"]["tries"]):
		attempts += 1
		var at := Vector2(rng.randf_range(edge, width - edge), rng.randf_range(-depth / 2.0 + edge, depth / 2.0 - edge))
		if fuel_spot_ok(cfg, at, others, trees, rocks):
			out.append(at)
			others.append(at)
	return out


## True if fuel may lie at `at`: clear of the fire spot, the starts, the pot spots, the corpses, the
## note, the fuel already placed (`others`), the trees and the rocks, and hidden by none of them
## (nor by the ring).
static func fuel_spot_ok(cfg: Dictionary, at: Vector2, others: Array[Vector2], trees: Array[Dictionary], rocks: Array[Dictionary]) -> bool:
	var fuel_cfg: Dictionary = cfg["fuel"]
	var clear: Dictionary = fuel_cfg["clear_m"]
	var margin := float(fuel_cfg["sight_margin_m"])
	var pitch := float(cfg["camera"]["pitch_deg"])
	var fire := _vec(cfg["fire_spot"]["at"])
	if at.distance_to(fire) < float(clear["fire"]) or at.distance_to(_vec(cfg["note"]["at"])) < float(clear["note"]):
		return false
	for id in cfg["start"]:
		if at.distance_to(_vec(cfg["start"][id])) < float(clear["start"]):
			return false
	for spot in cfg["pot"]["spots"]:
		if at.distance_to(_vec(spot)) < float(clear["pot_spot"]):
			return false
	for corpse in corpse_spots(cfg):
		if at.distance_to(corpse) < float(clear["corpse"]):
			return false
	for other in others:
		if at.distance_to(other) < float(fuel_cfg["min_gap_m"]):
			return false
	var tree_hide := tree_body(cfg)
	for tree in trees:
		if at.distance_to(tree["at"]) < float(clear["tree"]) or hides(pitch, tree["at"], float(tree_hide["radius"]), float(tree_hide["height"]), at, margin):
			return false
	for rock in rocks:
		var body := rock_body(float(rock["size"]))
		if at.distance_to(rock["at"]) < float(clear["rock"]) or hides(pitch, rock["at"], float(body["radius"]), float(body["height"]), at, margin):
			return false
	return not hides(pitch, fire, float(cfg["fire_spot"]["ring_radius_m"]) + 0.3, float(cfg["fire_spot"]["stone_size"][1]) + 0.1, at, margin)


static func _spot(rng: RandomNumberGenerator, width: float, depth: float, keep_clear: Array[Dictionary], placed: Array[Vector2], spacing: float, clear: float) -> Vector2:
	var at := Vector2(rng.randf_range(0.5, width - 0.5), rng.randf_range(-depth / 2.0 + 0.5, depth / 2.0 - 0.5))
	for area in keep_clear:
		if at.distance_to(area["at"]) < float(area["radius"]) + clear:
			return FAR
	for other in placed:
		if at.distance_to(other) < spacing:
			return FAR
	return at


static func _vec(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))
