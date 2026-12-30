extends RefCounted
## The gun's script (K6b-2), worked out before the first round is fired and from the seed alone: when each round goes, which
## are tracers, where each lands, who is hit, which part comes off at which round, and when each traveler falls. No nodes, no
## sound, no mountain names; gun_view.gd plays it. Data: camp.walk.threat.cutscene.shows.gun.fire.
##
## build(cfg, seed, targets, around) -> {
##   shots:   [{i, t, burst, tracer, kind, target, part, side, miss, at, jitter, walk_u}]   kind: "walk" (the first burst's dirt
##            line), "miss" (miss: dirt | log | pot | fire | visitor; at: x z), "hit" (a round into a traveler), "body" (into
##            one who lies), "part" / "hole" / "fall" (a hit that takes a part, tears a hole, or drops the traveler)
##   bursts:  [{start, count, end}]
##   events:  [{t, shot, id, kind, part, side}]   the hits that do something, in time order
##   fall_t:  id -> seconds (only for travelers who stand)
##   first:   the id the first burst walks up to
##   total_s, down_s }
##
## targets: [{id, lying: bool, at: Vector2, steps: [{part, side}]}]  (steps: the parts they still have, in the data's order)
## around: {has_visitor: bool, visitor: Vector2, fire: Vector2, pot: Vector2, logs: [Vector2], from: Vector2 (where the
##          rounds come from, over the ground)}


static func build(cfg: Dictionary, seed_value: int, targets: Array, around: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rate: float = float(cfg["rate_s"])
	var total: float = float(cfg["down_s"]) + float(cfg["tail_s"])
	var bursts: Array = []
	var shots: Array = []
	var t := 0.0
	var guard := 0
	while t < total - 0.0001 and guard < 100:
		guard += 1
		var length: float = rng.randf_range(float((cfg["burst_s"] as Array)[0]), float((cfg["burst_s"] as Array)[1]))
		var count := maxi(int(length / rate), 1)
		var made := 0
		for k in count:
			var at_t: float = t + float(k) * rate
			if at_t >= total - 0.0001:
				break
			var index := shots.size()
			shots.append({"i": index, "t": at_t, "burst": bursts.size(), "tracer": (index + 1) % int(cfg["tracer_every"]) == 0,
				"kind": "", "target": "", "part": "", "side": "", "miss": "", "at": Vector2.ZERO, "jitter": Vector3.ZERO, "walk_u": 0.0})
			made += 1
		bursts.append({"start": t, "count": made, "end": t + float(made) * rate})
		t = t + float(count) * rate + float(cfg["gap_s"]) + rng.randf_range(-float(cfg["gap_vary_s"]), float(cfg["gap_vary_s"]))
	var plan := {"shots": shots, "bursts": bursts, "events": [], "fall_t": {}, "first": "", "total_s": total, "down_s": float(cfg["down_s"])}
	if targets.is_empty() or shots.is_empty():
		return plan

	# ---- who falls when: the two times in a seeded order; one who stands alone falls at the later
	var standing: Array = []
	for target in targets:
		if not bool(target["lying"]):
			standing.append(String(target["id"]))
	var falls: Array = cfg["fall_s"]
	var jitter: float = float(cfg["fall_jitter_s"])
	var fall_t: Dictionary = plan["fall_t"]
	if standing.size() == 2:
		if rng.randf() < 0.5:
			standing.reverse()
		fall_t[standing[0]] = float(falls[0]) + rng.randf_range(-jitter, jitter)
		fall_t[standing[1]] = float(falls[1]) + rng.randf_range(-jitter, jitter)
	elif standing.size() == 1:
		fall_t[standing[0]] = float(falls[1]) + rng.randf_range(-jitter, jitter)

	# ---- the first burst walks up to one of them
	var first_target: Dictionary = targets[rng.randi() % targets.size()]
	plan["first"] = String(first_target["id"])
	var first_cfg: Dictionary = cfg["first_burst"]
	var burst0: Dictionary = bursts[0]
	var origin: Vector2 = around["from"]
	var goal: Vector2 = first_target["at"]
	var toward: Vector2 = (origin - goal)
	toward = toward.normalized() if toward.length() > 0.001 else Vector2(-1.0, 0.0)
	var side_way := Vector2(-toward.y, toward.x)
	var start_at: Vector2 = goal + toward * float(first_cfg["short_m"])
	var reach: float = float(first_cfg["reach_u"])
	var walk_count := int(burst0["count"])
	for k in walk_count:
		var shot: Dictionary = shots[k]
		var u: float = float(k) / float(maxi(walk_count - 1, 1))
		shot["walk_u"] = u
		if u < reach:
			shot["kind"] = "walk"
			var along: float = u / maxf(reach, 0.001)
			shot["at"] = _clear_of_visitor(start_at.lerp(goal, along) + side_way * rng.randf_range(-1.0, 1.0) * float(first_cfg["wander_m"]), cfg, around)
		else:
			shot["kind"] = "hit"
			shot["target"] = String(first_target["id"])
			shot["jitter"] = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))

	# ---- the hits that do something, each at the first free round at or after the time it wants
	var wanted: Array = []  # {id, kind, part, side, at, order}
	var holes_every := maxi(int(cfg["hole_every"]), 1)
	for target in targets:
		var id := String(target["id"])
		var steps: Array = []
		var made_parts := 0
		for step in target["steps"]:
			steps.append({"kind": "part", "part": String(step["part"]), "side": String(step["side"])})
			made_parts += 1
			if made_parts % holes_every == 0 and made_parts < (target["steps"] as Array).size():
				steps.append({"kind": "hole", "part": "", "side": ""})
		while steps.size() < int(cfg["bare_holes"]):
			steps.insert(0, {"kind": "hole", "part": "", "side": ""})
		var lying := bool(target["lying"])
		var count := steps.size()
		var last_at := total - float(cfg["end_margin_s"])
		if lying:
			for j in count:
				var want := lerpf(float(cfg["lying_from_s"]), last_at, float(j + 1) / float(count))
				wanted.append({"id": id, "kind": String(steps[j]["kind"]), "part": steps[j]["part"], "side": steps[j]["side"], "at": want, "order": j})
		else:
			var f: float = float(fall_t[id])
			var pre := clampi(int(roundf(float(count) * float(cfg["pre_fall_share"]))), 0, count)
			for j in pre:
				var want := lerpf(float(cfg["hits_from_s"]), f - 0.25, (float(j) + 0.5) / float(maxi(pre, 1)))
				wanted.append({"id": id, "kind": String(steps[j]["kind"]), "part": steps[j]["part"], "side": steps[j]["side"], "at": want, "order": j})
			wanted.append({"id": id, "kind": "fall", "part": "", "side": "", "at": f, "order": pre})
			for j in range(pre, count):
				var want := lerpf(f + float(cfg["after_fall_s"]), last_at, float(j - pre + 1) / float(maxi(count - pre, 1)))
				wanted.append({"id": id, "kind": String(steps[j]["kind"]), "part": steps[j]["part"], "side": steps[j]["side"], "at": want, "order": j + 1})
	wanted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]) or (float(a["at"]) == float(b["at"]) and int(a["order"]) < int(b["order"])))
	var taken: Dictionary = {}  # shot index -> true
	var by_target: Dictionary = {}  # id -> [{shot, entry}]
	for entry in wanted:
		var pick := -1
		for shot in shots:
			var k := int(shot["i"])
			if taken.has(k) or String(shot["kind"]) != "" and not (String(shot["kind"]) == "hit" and int(shot["burst"]) == 0 and String(shot["target"]) == String(entry["id"])):
				continue
			if float(shot["t"]) >= float(entry["at"]) - rate * 0.5:
				pick = k
				break
		if pick < 0:
			for k in range(shots.size() - 1, -1, -1):
				var shot: Dictionary = shots[k]
				if not taken.has(k) and (String(shot["kind"]) == "" or (String(shot["kind"]) == "hit" and int(shot["burst"]) == 0 and String(shot["target"]) == String(entry["id"]))):
					pick = k
					break
		if pick < 0:
			continue
		taken[pick] = true
		if not by_target.has(String(entry["id"])):
			by_target[String(entry["id"])] = []
		(by_target[String(entry["id"])] as Array).append({"shot": pick, "entry": entry})
	# one traveler's events go in the order of their steps, at the rounds they were given (sorted)
	var events: Array = []
	for id in by_target:
		var list: Array = by_target[id]
		var slots: Array = []
		for item in list:
			slots.append(int(item["shot"]))
		slots.sort()
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["entry"]["order"]) < int(b["entry"]["order"]))
		for j in list.size():
			var entry: Dictionary = list[j]["entry"]
			var shot: Dictionary = shots[int(slots[j])]
			shot["kind"] = String(entry["kind"])
			shot["target"] = String(id)
			shot["part"] = String(entry["part"])
			shot["side"] = String(entry["side"])
			shot["jitter"] = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			events.append({"t": float(shot["t"]), "shot": int(shot["i"]), "id": String(id), "kind": String(entry["kind"]), "part": String(entry["part"]), "side": String(entry["side"])})
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["shot"]) < int(b["shot"]))
	plan["events"] = events

	# ---- every other round: a plain hit, a miss, or (once both are down) into the bodies
	var down_at := 0.0
	for id in fall_t:
		down_at = maxf(down_at, float(fall_t[id]))
	var weights: Dictionary = (cfg["miss_weights"] as Dictionary).duplicate()
	if not bool(around["has_visitor"]):
		weights.erase("visitor")
	var weight_sum := 0.0
	for key in weights:
		weight_sum += float(weights[key])
	var logs: Array = around["logs"]
	var focus := Vector2.ZERO
	for target in targets:
		focus += (target["at"] as Vector2) / float(targets.size())
	var body_turn := 0
	for shot in shots:
		if String(shot["kind"]) != "":
			continue
		var tt: float = float(shot["t"])
		shot["jitter"] = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		if tt >= down_at and tt >= float(cfg["down_s"]) - 0.0001 or (standing.is_empty() and tt >= float(first_cfg["bodies_from_s"])):
			shot["kind"] = "body"
			shot["target"] = String((targets[body_turn % targets.size()] as Dictionary)["id"])
			body_turn += 1
			continue
		if rng.randf() < float(cfg["hit_share"]):
			var pool: Array = []
			for target in targets:
				var id := String(target["id"])
				if bool(target["lying"]) or not fall_t.has(id) or tt < float(fall_t[id]):
					pool.append(id)
			if not pool.is_empty():
				shot["kind"] = "hit"
				shot["target"] = String(pool[rng.randi() % pool.size()])
				continue
		shot["kind"] = "miss"
		var pickw := rng.randf() * weight_sum
		var kind := "dirt"
		for key in weights:
			pickw -= float(weights[key])
			if pickw <= 0.0:
				kind = String(key)
				break
		shot["miss"] = kind
		var at: Vector2 = focus
		match kind:
			"log":
				at = (logs[rng.randi() % logs.size()] as Vector2) if not logs.is_empty() else focus
				at += Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.1))
			"pot":
				at = around["pot"]
			"fire":
				at = (around["fire"] as Vector2) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
			"visitor":
				var ring: Array = cfg["visitor_ring_m"]
				var angle := rng.randf() * TAU
				at = (around["visitor"] as Vector2) + Vector2(cos(angle), sin(angle)) * rng.randf_range(float(ring[0]), float(ring[1]))
			_:
				var around_m: Array = cfg["dirt_ring_m"]
				var angle2 := rng.randf() * TAU
				at = focus + Vector2(cos(angle2), sin(angle2)) * rng.randf_range(float(around_m[0]), float(around_m[1]))
		shot["at"] = _clear_of_visitor(at, cfg, around)
	return plan


## `at` pushed out of the visitor's clear circle (no round is aimed within visitor_clear_m of her).
static func _clear_of_visitor(at: Vector2, cfg: Dictionary, around: Dictionary) -> Vector2:
	if not bool(around["has_visitor"]):
		return at
	var her: Vector2 = around["visitor"]
	var clear: float = float(cfg["visitor_clear_m"])
	var off := at - her
	if off.length() >= clear:
		return at
	var dir := off.normalized() if off.length() > 0.001 else Vector2(1.0, 0.0)
	return her + dir * clear


## The parts a body still has, in the data's order: [{part, side}] ("left" then "right" for a paired part, "" for a single one).
## `present` is Callable(part: String, side: String) -> bool.
static func steps_of(order: Array, paired: Dictionary, present: Callable) -> Array:
	var steps: Array = []
	for part in order:
		var sides: Array = ["left", "right"] if bool(paired.get(String(part), false)) else [""]
		for side in sides:
			if bool(present.call(String(part), String(side))):
				steps.append({"part": String(part), "side": String(side)})
	return steps
