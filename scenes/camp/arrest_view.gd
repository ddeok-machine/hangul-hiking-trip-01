extends Node3D
## The arrest (K6b-1), placeholder art; no rules here. Four dark-uniformed figures with caps and flashlights (no insignia)
## walk in from the dark on both sides, two to each traveler; they pull a seated traveler up, cuff them (the hands behind the
## back, or what is left of the traveler, in the data's order), one steps forward and stands stiffly to attention, then the
## prisoners are marched off into the dark (a dead or downed one is dragged by a leg, or an arm, leaving a blood trail).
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
	var uniform := _color(look["uniform"])
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height - hip
	body.add_child(_mesh("Torso", capsule, uniform, Vector3(0.0, hip + (height - hip) / 2.0, 0.0)))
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
	body.add_child(_mesh("Head", ball, _color(look["skin"]), Vector3(0.0, head_y, 0.0)))
	var crown := CylinderMesh.new()
	crown.top_radius = float(look["cap_radius_m"])
	crown.bottom_radius = float(look["cap_radius_m"])
	crown.height = float(look["cap_height_m"])
	var cap_color := _color(look["cap"])
	body.add_child(_mesh("Cap", crown, cap_color, Vector3(0.0, head_y + head_r * 0.8, 0.0)))
	var brim := BoxMesh.new()
	var brim_size: Array = look["brim_m"]
	brim.size = Vector3(float(brim_size[0]), float(brim_size[1]), float(brim_size[2]))
	body.add_child(_mesh("Brim", brim, cap_color, Vector3(0.0, head_y + head_r * 0.62, -head_r * 1.05)))
	var arm_size: Array = look["arm_size_m"]
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.name = "Arm%s" % ("L" if side < 0.0 else "R")
		shoulder.position = Vector3(side * (radius + 0.06), height * 0.78, 0.0)
		var arm := BoxMesh.new()
		arm.size = Vector3(float(arm_size[0]), float(arm_size[1]), float(arm_size[2]))
		shoulder.add_child(_mesh("Arm", arm, uniform, Vector3(0.0, -float(arm_size[1]) / 2.0, 0.0)))
		body.add_child(shoulder)
		arms.append(shoulder)
	var flash: Dictionary = look["flash"]
	var holder := Node3D.new()
	holder.name = "Flashlight"
	var at: Array = flash["at"]
	holder.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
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
	body.add_child(holder)
	o["body"] = body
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
