extends Node3D
## The arrest (K6b-1), placeholder art; no rules here. Four dark-uniformed figures with caps and flashlights (no insignia)
## walk in from the dark on both sides, two to each traveler; they pull a seated traveler up, cuff them (the hands behind the
## back, or what is left of the traveler, in the data's order), one steps forward and stands stiffly to attention, then the
## prisoners are marched off into the dark. A dead or downed one is dragged (K6b-2): one officer bends down and his hand closes
## on an ankle, a wrist or the collar, that limb lifts and stays stretched to his hand and the body follows behind it on its back,
## the rest of it trailing and bumping, leaving a blood trail; the other officer walks beside with his flashlight.
## The camp tells it which beat is on and how far through it is (apply); the beats, places and looks are data:
## camp.walk.threat.cutscene.shows.arrest. The travelers' own nodes are moved from here, so what they lost stays lost
## and keeps bleeding.
##
## `host`: {travelers: id -> Node3D, views: id -> BodyView, stand: Callable(id), trail: Callable(at: Vector2)}.
## A plan (camp.arrest_plan()): id -> {id, mode "stand" | "lie", side -1 | 1, at (where the officers go, x z), start (the
## traveler's node, x z), cuff {part, sides}, drag {part, side}}.

var spec: Dictionary = {}
var fire := Vector2.ZERO
var host: Dictionary = {}
var plan: Dictionary = {}
var officers: Array[Dictionary] = []  ## {id, node, side, role, prisoner, spawn, lane, post, pos, from, speaker, parts}
var rings: Dictionary = {}  ## traveler id -> Array of the cuff rings on them
var beat := ""

var _look: Dictionary
var _t := 0.0
var _prisoners: Dictionary = {}  ## id -> {pos, from, acc}
var _drags: Dictionary = {}  ## id (a body that is dragged) -> {o, kind, p0, yaw0, reach, face, arm_a, last, acc}


## `show_cfg` is camp.walk.threat.cutscene.shows.arrest; `fire_at` the fire spot (x, z).
func setup(show_cfg: Dictionary, fire_at: Vector2, host_calls: Dictionary) -> void:
	name = "ArrestView"
	spec = show_cfg
	_look = show_cfg["look"]
	fire = fire_at
	host = host_calls


## Builds the officers for `plan_` and puts them in the dark, off the sides, ready to walk in.
func begin(plan_: Dictionary) -> void:
	clear()
	plan = plan_
	for entry in spec["officers"]:
		var prisoner := ""
		for id in plan:
			if int(plan[id]["side"]) == int(entry["side"]):
				prisoner = String(id)
				break
		var o := {"id": String(entry["id"]), "side": int(entry["side"]), "role": String(entry["role"]), "prisoner": prisoner,
			"speaker": String(entry["id"]) == String(spec["speaker"]["officer"]), "pos": Vector2.ZERO, "from": Vector2.ZERO}
		var node := _make_officer(o)
		o["node"] = node
		if prisoner != "":
			var anchor: Vector2 = plan[prisoner]["at"]
			var s := float(o["side"])
			var flank := float(spec["flank_m"]) * (s if String(o["role"]) == "outer" else -s)
			var post := anchor + Vector2(flank, 0.0)
			var lane := Vector2(post.x, anchor.y + float(spec["lane_dz"]))
			o["post"] = post
			o["lane"] = lane
			o["spawn"] = Vector2(fire.x + s * float(spec["spawn_dx"]), lane.y)
			o["pos"] = o["spawn"]
			o["from"] = o["spawn"]
		node.visible = prisoner != ""
		officers.append(o)
		_place(o, o["pos"], Vector2.ZERO, 0.0, 0.0, 0.0)
	for id in plan:
		_prisoners[id] = {"pos": plan[id]["start"], "from": plan[id]["start"], "acc": 0.0}


## Everything the arrest put in the scene goes.
func clear() -> void:
	for o in officers:
		if is_instance_valid(o["node"]):
			(o["node"] as Node).queue_free()
	officers.clear()
	for id in rings:
		for ring in rings[id]:
			if host.has("views") and (host["views"] as Dictionary).has(id):
				(host["views"][id]).unfollow(ring)
			if is_instance_valid(ring):
				(ring as Node).queue_free()
		if host.has("views") and (host["views"] as Dictionary).has(id):
			(host["views"][id]).uncuff()
	rings.clear()
	for id in _drags:
		if host.has("views") and (host["views"] as Dictionary).has(id):
			(host["views"][id]).drag_end()
	_drags.clear()
	_prisoners.clear()
	plan = {}
	beat = ""


## A beat begins: what each figure starts from and what happens at once (a traveler is pulled up, the cuffs go on).
func enter_beat(id: String, seconds: float) -> void:
	beat = id
	for o in officers:
		o["from"] = o["pos"]
	for pid in _prisoners:
		_prisoners[pid]["from"] = _prisoners[pid]["pos"]
		_prisoners[pid]["acc"] = 0.0
	match id:
		"pull_up":
			for pid in plan:
				if String(plan[pid]["mode"]) == "stand":
					(host["stand"] as Callable).call(pid)
		"cuff":
			for pid in plan:
				_cuff(String(pid), seconds)
		"march":
			for pid in plan:
				if String(plan[pid]["mode"]) == "lie":
					_drag_begin(String(pid))


## One tick of the beat `id`, `u` (0..1) through it.
func apply(id: String, u: float, delta: float) -> void:
	_t += delta
	var e := smoothstep(0.0, 1.0, u)
	for o in officers:
		if String(o["prisoner"]) == "":
			continue
		var p: Dictionary = plan[String(o["prisoner"])]
		var anchor: Vector2 = p["at"]
		var from: Vector2 = o["from"]
		var pos: Vector2 = o["pos"]
		var dir := anchor - pos
		var walk := 0.0
		var attention := 0.0
		var hold := 0.0
		match id:
			"walk_in":
				pos = _along([o["spawn"], o["lane"], o["post"]], 1.0 - (1.0 - u) * (1.0 - u))
				walk = 1.0 if u < 1.0 else 0.0
				dir = pos - (o["pos"] as Vector2)
				if u >= 1.0:
					dir = anchor - pos
			"pull_up", "cuff":
				hold = 1.0
			"step_forward":
				if bool(o["speaker"]):
					pos = from.lerp(_speaker_at(), e)
					walk = 1.0 if u < 1.0 else 0.0
					dir = pos - (o["pos"] as Vector2) if u < 1.0 else Vector2(0.0, 1.0)
				else:
					hold = 1.0
			"speak":
				if bool(o["speaker"]):
					pos = _speaker_at()
					attention = 1.0
					dir = Vector2(0.0, 1.0)
				else:
					hold = 1.0
			"march":
				var shift := Vector2(fire.x + float(p["side"]) * float(spec["exit_dx"]) - anchor.x, 0.0) * e
				if _drags.has(String(o["prisoner"])):
					_march_lying(o, u)
					(o["node"] as Node3D).visible = true
					continue
				if bool(o["speaker"]):
					pos = from.lerp((o["post"] as Vector2) + shift, smoothstep(0.0, 0.4, u))
				else:
					pos = from + shift
				walk = 1.0
				hold = 0.0 if String(p["mode"]) == "stand" else 1.0
				dir = Vector2(float(p["side"]), 0.0)
			"alone":
				pass
		o["pos"] = pos
		(o["node"] as Node3D).visible = id != "alone" and beat != "alone"
		_place(o, pos, dir, walk, attention, hold)
	_move_prisoners(id, u, e)


## True while any officer shows.
func officers_visible() -> bool:
	for o in officers:
		if (o["node"] as Node3D).visible:
			return true
	return false


func officer(officer_id: String) -> Dictionary:
	for o in officers:
		if String(o["id"]) == officer_id:
			return o
	return {}


## The officers' places now (x, z), by id.
func officer_positions() -> Dictionary:
	var out := {}
	for o in officers:
		out[String(o["id"])] = o["pos"]
	return out


## Where the speaker stands to speak (x, z).
func _speaker_at() -> Vector2:
	var at: Array = spec["speaker"]["at"]
	return fire + Vector2(float(at[0]), float(at[1]))


func _move_prisoners(id: String, u: float, e: float) -> void:
	for pid in plan:
		var p: Dictionary = plan[pid]
		var state: Dictionary = _prisoners[pid]
		var node: Node3D = host["travelers"][pid]
		if _drags.has(pid) and id == "march":
			continue  # (a body that is dragged is held by the officer's hand: _march_lying)
		var from: Vector2 = state["from"]
		var pos: Vector2 = state["pos"]
		match id:
			"pull_up":
				if String(p["mode"]) == "stand":
					pos = from + Vector2(0.0, float(spec["pull_m"])) * e
			"march":
				pos = from + Vector2(fire.x + float(p["side"]) * float(spec["exit_dx"]) - float((p["at"] as Vector2).x), 0.0) * e
				if String(p["mode"]) == "stand":
					node.rotation.y = atan2(-float(p["side"]), -0.0)
				else:
					var moved := pos.distance_to(state["pos"])
					state["acc"] = float(state["acc"]) + moved
					while float(state["acc"]) >= float(spec["drag_trail_every_m"]) and float(spec["drag_trail_every_m"]) > 0.0:
						state["acc"] = float(state["acc"]) - float(spec["drag_trail_every_m"])
						(host["trail"] as Callable).call(pos)
		state["pos"] = pos
		node.global_position = Vector3(pos.x, node.global_position.y, pos.y)


## The cuffs go on `id`: rings on the part the plan names and, for hands or arms of a standing body, the arms swing back.
func _cuff(id: String, seconds: float) -> void:
	var target: Dictionary = plan[id]["cuff"]
	var part := String(target["part"])
	if part == "":
		return
	var view = host["views"][id]
	var made: Array = rings.get(id, [])
	for side in target["sides"]:
		var piece := ""
		for name in view.pieces_for(part, String(side)):
			if view.piece_visible(name):
				piece = String(name)
				break
		if piece == "":
			continue
		var ring := _ring()
		view.root.add_child(ring)
		view.follow_cut(ring, piece)
		made.append(ring)
	rings[id] = made
	if String(plan[id]["mode"]) == "stand" and (part == "hand" or part == "arm"):
		view.cuff(seconds * 0.8, float(_look["cuff"]["deg"]))


func _ring() -> MeshInstance3D:
	var cfg: Dictionary = _look["cuff"]
	var torus := TorusMesh.new()
	torus.inner_radius = float(cfg["radius_m"]) - float(cfg["tube_m"])
	torus.outer_radius = float(cfg["radius_m"]) + float(cfg["tube_m"])
	var ring := MeshInstance3D.new()
	ring.name = "Cuff"
	ring.mesh = torus
	ring.material_override = _mat(_color(cfg["color"]), 0.3)
	return ring


## The point `u` (0..1) of the way along the path through `points` (Vector2, by length).
func _along(points: Array, u: float) -> Vector2:
	var total := 0.0
	for i in range(1, points.size()):
		total += (points[i] as Vector2).distance_to(points[i - 1])
	var left := clampf(u, 0.0, 1.0) * total
	for i in range(1, points.size()):
		var leg := (points[i] as Vector2).distance_to(points[i - 1])
		if left <= leg or i == points.size() - 1:
			return (points[i - 1] as Vector2).lerp(points[i], clampf(left / maxf(leg, 0.0001), 0.0, 1.0))
		left -= leg
	return points[points.size() - 1]


# ---- A body dragged (K6b-2) ----

## The officer who drags `id`'s body: the data's role, on that prisoner's side ({} if none).
func _dragger_of(id: String) -> Dictionary:
	for o in officers:
		if String(o["prisoner"]) == id and String(o["role"]) == String((spec["drag"] as Dictionary)["role"]):
			return o
	return {}


## The end of the arm `i` of officer `o`, where his fist is, in the world.
func hand_of(o: Dictionary, i: int) -> Vector3:
	var arm_len := float((_look["arm_size_m"] as Array)[1])
	return (o["arms"][i] as Node3D).to_global(Vector3(0.0, -arm_len, 0.0))


## True once the officer's hand has closed on `id`'s body (it is held from then on).
func drag_locked(id: String) -> bool:
	return _drags.has(id) and bool(_drags[id].get("locked", false))


## How far the hand of the officer who drags `id` is from the grabbed point of the body (m); -1 while nothing is held.
func drag_gap(id: String) -> float:
	if not drag_locked(id):
		return -1.0
	var d: Dictionary = _drags[id]
	return hand_of(d["o"], int(spec["drag"]["arm"])).distance_to(host["views"][id].drag_point_world())


## What a dragged body is held by: "leg", "arm" or "collar" ("" when it is not dragged).
func drag_kind_of(id: String) -> String:
	return String(_drags[id]["kind"]) if _drags.has(id) else ""


## The march begins for the body `id`: which limb is grabbed, where the ankle (wrist, collar) is, and where the officer stands
## to bend over it.
func _drag_begin(id: String) -> void:
	var part := String(plan[id]["drag"]["part"])
	var o := _dragger_of(id)
	if o.is_empty() or part == "":
		return
	var view = host["views"][id]
	var node: Node3D = host["travelers"][id]
	view.drag_begin(part, String(plan[id]["drag"]["side"]), spec["drag"])
	var chest: Vector3 = view.piece("chest").global_position
	var d := {"o": o, "kind": part, "p0": view.drag_point_world(), "yaw0": node.rotation.y, "arm_a": 0.0, "reach": Vector2.ZERO,
		"face": Vector2(0.0, 1.0), "acc": 0.0, "last": Vector2(chest.x, chest.z), "locked": false}
	_drags[id] = d
	_solve_reach(o, d)


## Where the officer must stand, bent over, for his fist to be on the grabbed point (found by moving him until it is).
func _solve_reach(o: Dictionary, d: Dictionary) -> void:
	var cfg: Dictionary = spec["drag"]
	var p0: Vector3 = d["p0"]
	var hip := float(_look["hip_m"])
	var height := float(_look["height_m"])
	var arm_len := float((_look["arm_size_m"] as Array)[1])
	var stoop := deg_to_rad(float(cfg["reach_stoop_deg"]))
	var shoulder_h := hip + (height * 0.78 - hip) * cos(stoop)
	var a := stoop + acos(clampf((shoulder_h - p0.y) / arm_len, -1.0, 1.0))
	d["arm_a"] = a
	var target := Vector2(p0.x, p0.z)
	var face: Vector2 = target - (o["pos"] as Vector2)
	face = face.normalized() if face.length() > 0.01 else Vector2(0.0, 1.0)
	d["face"] = face
	var arm_i := int(cfg["arm"])
	var arms_x: Array = [NAN, NAN]
	arms_x[arm_i] = a
	o["stoop"] = float(cfg["reach_stoop_deg"])
	o["arm_x"] = arms_x
	var pos: Vector2 = target - face * float(cfg["reach_guess_m"])
	for i in 4:
		_place(o, pos, face, 0.0, 0.0, 0.0)
		var h := hand_of(o, arm_i)
		pos += Vector2(p0.x - h.x, p0.z - h.z)
	d["reach"] = pos
	o["stoop"] = 0.0
	o.erase("arm_x")


## One tick of the march of a lying prisoner's two officers and the body. The dragger bends over, takes hold, straightens, turns
## and walks off with the body behind him; whatever his hand does, the grabbed point is on it.
func _march_lying(o: Dictionary, u: float) -> void:
	var id := String(o["prisoner"])
	var d: Dictionary = _drags[id]
	var p: Dictionary = plan[id]
	var cfg: Dictionary = spec["drag"]
	var side := float(p["side"])
	var march_dir := Vector2(side, 0.0)
	var anchor: Vector2 = p["at"]
	var shift := Vector2(fire.x + side * float(spec["exit_dx"]) - anchor.x, 0.0)
	var reach_u := float(cfg["reach_u"])
	var turn_u := maxf(float(cfg["turn_u"]), reach_u + 0.001)
	var w := smoothstep(0.0, 1.0, clampf((u - reach_u) / maxf(1.0 - reach_u, 0.001), 0.0, 1.0))
	var from: Vector2 = o["from"]
	if String(o["role"]) != String(cfg["role"]):  # the other one walks beside with his flashlight
		var beside := from.lerp((o["post"] as Vector2) + shift, w)
		o["pos"] = beside
		_place(o, beside, march_dir, 1.0 if w > 0.0 and w < 1.0 else 0.0, 0.0, 0.0)
		return
	var view = host["views"][id]
	var node: Node3D = host["travelers"][id]
	var arm_i := int(cfg["arm"])
	var r := smoothstep(0.0, 1.0, clampf(u / maxf(reach_u, 0.001), 0.0, 1.0))
	var t := smoothstep(0.0, 1.0, clampf((u - reach_u) / (turn_u - reach_u), 0.0, 1.0))
	var reach_stoop := float(cfg["reach_stoop_deg"])
	var walk_stoop := float(cfg["walk_stoop_deg"])
	var reaching := u < reach_u
	var stoop := reach_stoop * r if reaching else lerpf(reach_stoop, walk_stoop, t)
	var walk_a := deg_to_rad(walk_stoop) - deg_to_rad(float(cfg["arm_back_deg"]))
	var arm_a := lerpf(deg_to_rad(float(_look["hold_deg"])), float(d["arm_a"]), r) if reaching else lerpf(float(d["arm_a"]), walk_a, t)
	var post: Vector2 = o["post"]
	var pos: Vector2 = from.lerp(d["reach"], r) if reaching else (d["reach"] as Vector2).lerp(post + shift, w)
	var face: Vector2 = d["face"]
	var yaw_march := atan2(-march_dir.x, -march_dir.y)
	var yaw := atan2(-face.x, -face.y) if reaching else lerp_angle(atan2(-face.x, -face.y), yaw_march, t)
	var arms_x: Array = [NAN, NAN]
	arms_x[arm_i] = arm_a
	o["stoop"] = stoop
	o["arm_x"] = arms_x
	o["pos"] = pos
	var moving := (reaching and r > 0.0 and r < 1.0) or (not reaching and w > 0.0 and w < 1.0)
	_place(o, pos, Vector2(-sin(yaw), -cos(yaw)), 1.0 if moving else 0.0, 0.0, 0.0)
	if reaching:
		return  # (the hand is on its way: the body lies as it did)
	d["locked"] = true
	var hand := hand_of(o, arm_i)
	var speed := clampf(4.0 * w * (1.0 - w), 0.0, 1.0)
	var bump_deg := deg_to_rad(float(cfg["bump_deg"])) * speed
	var bump := Vector3(sin(_t * TAU * float(cfg["bump_hz"])) * bump_deg, cos(_t * TAU * float(cfg["bump_hz"]) * 0.7) * bump_deg * 0.6,
		absf(sin(_t * TAU * float(cfg["bump_hz"]))) * float(cfg["bump_hop_m"]) * speed)
	view.drag_set(t, view.drag_solve(hand.y), bump)
	node.rotation.y = lerp_angle(float(d["yaw0"]), yaw_march + (PI if view.drag_head_first() else 0.0), t)
	node.global_position += hand - view.drag_point_world()  # (the grabbed point is on the hand: whatever the pose did)
	var chest: Vector3 = view.piece("chest").global_position
	var flat := Vector2(chest.x, chest.z)
	var every := float(spec["drag_trail_every_m"])
	d["acc"] = float(d["acc"]) + flat.distance_to(d["last"])
	d["last"] = flat
	while float(d["acc"]) >= every and every > 0.0:
		d["acc"] = float(d["acc"]) - every
		(host["trail"] as Callable).call(flat)
	(_prisoners[id] as Dictionary)["pos"] = Vector2(node.global_position.x, node.global_position.z)


# ---- The figure ----

func _make_officer(o: Dictionary) -> Node3D:
	var look := _look
	var root := Node3D.new()
	root.name = "Officer_" + String(o["id"])
	add_child(root)
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var height := float(look["height_m"])
	var radius := float(look["radius_m"])
	var hip := float(look["hip_m"])
	var upper := Node3D.new()  # (everything above the hips: it bends forward from them)
	upper.name = "Upper"
	upper.position = Vector3(0.0, hip, 0.0)
	body.add_child(upper)
	var uniform := _color(look["uniform"])
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height - hip
	upper.add_child(_mesh("Torso", capsule, uniform, Vector3(0.0, (height - hip) / 2.0, 0.0)))
	var thick := float(look["leg_thickness_m"])
	var legs: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "Hip%s" % ("L" if side < 0.0 else "R")
		pivot.position = Vector3(side * (float(look["leg_gap_m"]) / 2.0 + thick / 2.0), hip, 0.0)
		var leg := BoxMesh.new()
		leg.size = Vector3(thick, hip, thick)
		pivot.add_child(_mesh("Leg", leg, uniform, Vector3(0.0, -hip / 2.0, 0.0)))
		body.add_child(pivot)
		legs.append(pivot)
	var head_r := float(look["head_radius_m"])
	var ball := SphereMesh.new()
	ball.radius = head_r
	ball.height = head_r * 2.0
	var head_y := height + head_r * 0.55
	upper.add_child(_mesh("Head", ball, _color(look["skin"]), Vector3(0.0, head_y - hip, 0.0)))
	var crown := CylinderMesh.new()
	crown.top_radius = float(look["cap_radius_m"])
	crown.bottom_radius = float(look["cap_radius_m"])
	crown.height = float(look["cap_height_m"])
	var cap_color := _color(look["cap"])
	upper.add_child(_mesh("Cap", crown, cap_color, Vector3(0.0, head_y + head_r * 0.8 - hip, 0.0)))
	var brim := BoxMesh.new()
	var brim_size: Array = look["brim_m"]
	brim.size = Vector3(float(brim_size[0]), float(brim_size[1]), float(brim_size[2]))
	upper.add_child(_mesh("Brim", brim, cap_color, Vector3(0.0, head_y + head_r * 0.62 - hip, -head_r * 1.05)))
	var arm_size: Array = look["arm_size_m"]
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.name = "Arm%s" % ("L" if side < 0.0 else "R")
		shoulder.position = Vector3(side * (radius + 0.06), height * 0.78 - hip, 0.0)
		var arm := BoxMesh.new()
		arm.size = Vector3(float(arm_size[0]), float(arm_size[1]), float(arm_size[2]))
		shoulder.add_child(_mesh("Arm", arm, uniform, Vector3(0.0, -float(arm_size[1]) / 2.0, 0.0)))
		upper.add_child(shoulder)
		arms.append(shoulder)
	var flash: Dictionary = look["flash"]
	var holder := Node3D.new()
	holder.name = "Flashlight"
	var at: Array = flash["at"]
	holder.position = Vector3(float(at[0]), float(at[1]) - hip, float(at[2]))
	holder.rotation.x = -deg_to_rad(float(flash["pitch_deg"]))
	var torch := BoxMesh.new()
	var torch_size: Array = flash["size_m"]
	torch.size = Vector3(float(torch_size[0]), float(torch_size[1]), float(torch_size[2]))
	holder.add_child(_mesh("Torch", torch, _color(flash["color"]), Vector3.ZERO))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = float(flash["beam_radius_m"])
	cone.height = float(flash["beam_len_m"])
	cone.radial_segments = 12
	cone.rings = 1
	var beam_mat := _mat(_color4(flash["beam_color"]), 0.0)
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam := _mesh("Beam", cone, uniform, Vector3(0.0, 0.0, -float(flash["beam_len_m"]) / 2.0 - float(torch_size[2]) / 2.0))
	beam.material_override = beam_mat
	beam.rotation.x = deg_to_rad(90.0)
	holder.add_child(beam)
	upper.add_child(holder)
	o["body"] = body
	o["upper"] = upper
	o["legs"] = legs
	o["arms"] = arms
	root.set_meta("officer", String(o["id"]))
	return root


## Puts an officer where and how they stand: `dir` the way they face (x, z), `walk` the walking amount, `attention` the
## stiff stance, `hold` the arms out toward a prisoner.
func _place(o: Dictionary, pos: Vector2, dir: Vector2, walk: float, attention: float, hold: float) -> void:
	var node: Node3D = o["node"]
	node.position = Vector3(pos.x, 0.0, pos.y)
	if dir.length() > 0.001:
		node.rotation.y = atan2(-dir.x, -dir.y)
	var phase := _t * TAU * float(_look["walk_hz"]) + float(String(o["id"]).hash() % 7)
	var swing := sin(phase) * deg_to_rad(float(_look["swing_deg"])) * walk
	var legs: Array = o["legs"]
	var arms: Array = o["arms"]
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	var raise := deg_to_rad(float(_look["hold_deg"])) * hold * (1.0 - attention)
	arms[0].rotation.x = raise - swing * 0.8 * (1.0 - hold)
	arms[1].rotation.x = raise + swing * 0.8 * (1.0 - hold)
	(o["upper"] as Node3D).rotation.x = -deg_to_rad(float(o.get("stoop", 0.0)))
	var set_arms: Array = o.get("arm_x", [])
	for i in set_arms.size():
		if not is_nan(float(set_arms[i])):
			arms[i].rotation.x = float(set_arms[i])
	(o["body"] as Node3D).position.y = absf(sin(phase)) * float(_look["bob_m"]) * walk
	(o["body"] as Node3D).rotation.x = -deg_to_rad(4.0) * attention


func _mesh(node_name: String, mesh: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = _mat(color, float(_look["emission"]) if node_name != "Torch" else 0.0)
	node.position = at
	return node


func _mat(color: Color, emission: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


static func _color(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _color4(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
