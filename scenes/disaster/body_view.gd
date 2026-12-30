extends Node3D
## The placeholder mannequin of the disaster scene (D3a): a body of primitives, one piece per part
## so each can vanish. Built from the disaster block's scene.body (layout, colours, the part ->
## pieces map and every number below). Feet at this node's origin, the front toward -z.
##
## remove_part() hides the pieces a body_state hit took; add_stump() puts the dark red cap where a
## piece joined; splatter() adds a blood patch on the torso. A lost waist leans the body, a lost
## leg makes it hop, fall() tips it over. advance() runs all the motion by hand (the scene's
## step()), so nothing here depends on the frame rate or on tweens.
##
## K5a: sit() really sits the body: the thighs turn forward from the hips until level, the shins stay
## down with the feet on the ground, and the body sinks by what the thighs take of its height, so the
## hips end on whatever is as high as the thighs' undersides (the log). The arms swing forward a little.
## Stumps and followers (the blood drip) stay on their cuts in the pose. restore_part() grows a lost part
## back out of its stump.
##
## K5b: a body that lay dead comes back: twitch() shakes it where it lies, gasp() swells it once (a death with no
## part to grow back), get_up() stands a fallen body up again over its seconds (the reverse of fall()).
##
## K6b-2: drag_begin() lays a body on its back and drags it by an ankle, a wrist or the collar: the grabbed limb lifts to where
## the officer's hand is (drag_set / drag_point_world), the other limbs trail; look_up() tips the head back; jerk() and hop()
## are the shove and the bounce of a round that hits; add_hole() a torn hole in the torso.
##
## D3b: slump() tips a downed (alive) body forward; fall() is the tip-over after a death cutscene.
## set_overlay() tints pieces toward a colour (the charred head) and composes with flash();
## group_nodes() lists the nodes a cutscene moves together; add_cap() puts a red cap on a cut.

const Traveler := preload("res://scenes/foraging/traveler.gd")
const LEG_PIECES: Array[String] = ["leg_l", "leg_r", "foot_l", "foot_r"]
const ARM_PIECES: Array[String] = ["upper_arm_l", "upper_arm_r", "arm_l", "arm_r", "hand_l", "hand_r"]

var cfg: Dictionary = {}
## The node that leans, hops and falls; every piece is its child.
var root: Node3D
var stumps: Array[MeshInstance3D] = []
var splats: Array[MeshInstance3D] = []

var _pieces := {}  ## name -> MeshInstance3D
var _base_colors := {}  ## name -> Color
var _lost_parts: Array[String] = []  ## "part" or "part:side", in the order lost
var _lean_target := 0.0  ## degrees, signed (positive = rotation.z positive)
var _lean := 0.0
var _hopping := false
var _t := 0.0
var _fall_t := -1.0  ## < 0: upright; else seconds since fall()
var _fall_sign := 1.0
var _slump_t := -1.0  ## < 0: not slumped; else seconds since slump()
var _twitch_left := 0.0  ## K5b: seconds of twitching left
var _twitch_total := 0.001
var _twitch_deg := 0.0
var _twitch_hz := 8.0
var _gasp_left := 0.0  ## K5b: seconds of the gasp left
var _gasp_total := 0.001
var _gasp_amount := 0.0
var _getup_left := 0.0  ## K5b: seconds of getting up left
var _getup_total := 0.001
var _sit_t := -1.0  ## < 0: standing; else seconds since sit()
var _sit_u := 0.0  ## 0 standing .. 1 seated (the pose's amount now)
var _sit_seconds := 0.5
var _sit_cfg: Dictionary = {}
var _base := {}  ## piece name -> its standing centre
var _followers: Array[Dictionary] = []  ## {node, piece, base}: nodes that stay on a cut in the pose
var _grow := {}  ## piece name -> [seconds so far, seconds in all]: a part popping back out
var _spurts: Array[Dictionary] = []  ## {node, left}
var _cuff_deg := 0.0  ## K6b-1: how far the arms swing (negative: back) when cuffed
var _cuff_target := 0.0  ## 1 while the hands are meant to be behind the back
var _cuff_u := 0.0  ## 0..1, how far the arms are behind
var _cuff_seconds := 0.5
var _working := false  ## the arms move a little (cooking)
var _work_u := 0.0  ## 0..1, how far into the working movement
var _work_deg := 16.0
var _work_hz := 1.6
var _drag_kind := ""  ## K6b-2: "", "leg", "arm" or "collar": what an officer drags the body by
var _drag_side := ""  ## "left", "right" ("" for the collar)
var _drag_u := 0.0  ## 0..1, how far the body is into the dragged pose
var _drag_angle := 0.0  ## radians: how far the grabbed limb is lifted (a collar: how far the head end is raised)
var _drag_bump := Vector3.ZERO  ## x, z: the body's rocking (radians); y: its hop (m)
var _drag_cfg: Dictionary = {}
var _look_u := 0.0  ## 0..1 how far the head is tipped back
var _look_target := 0.0
var _look_deg := 0.0
var _look_seconds := 0.5
var _look_pieces: Array[String] = []
var _look_pivot := Vector3.ZERO
var _jerk_pos := Vector2.ZERO  ## the lean of a hit (x: about z, y: about x), radians
var _jerk_vel := Vector2.ZERO
var _hop_pos := 0.0
var _hop_vel := 0.0
var holes: Array[MeshInstance3D] = []  ## torn holes in the torso (K6b-2)
var _overlay := {}  ## piece name -> [Color, amount 0..1]
var _flash_left := 0.0
var _flash_total := 0.001
var _flash_tint := Color.WHITE


## `body_cfg` is scene.body. `traveler_color` tints the pieces whose colour is "traveler".
func setup(body_cfg: Dictionary, traveler_color: Color) -> void:
	cfg = body_cfg
	_sit_cfg = cfg.get("sit", {})
	name = "BodyView"
	root = Node3D.new()
	root.name = "Root"
	add_child(root)
	var pieces: Dictionary = cfg["pieces"]
	for piece_name in pieces:
		var def: Dictionary = pieces[piece_name]
		var color: Color = traveler_color if typeof(def["color"]) == TYPE_STRING else _color(def["color"])
		var size: Array = def["size"]
		var mesh: Mesh
		match String(def["shape"]):
			"box":
				var box := BoxMesh.new()
				box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
				mesh = box
			"sphere":
				var sphere := SphereMesh.new()
				sphere.radius = float(size[0])
				sphere.height = 2.0 * float(size[0])
				mesh = sphere
			_:
				var cylinder := CylinderMesh.new()
				cylinder.top_radius = float(size[0])
				cylinder.bottom_radius = float(size[0])
				cylinder.height = float(size[1])
				mesh = cylinder
		var instance := Traveler.gray_mesh(mesh, color)
		instance.name = String(piece_name)
		instance.position = _vec3(def["at"])
		root.add_child(instance)
		_pieces[String(piece_name)] = instance
		_base[String(piece_name)] = instance.position
		_base_colors[String(piece_name)] = color
	advance(0.0)


# ---- Parts and pieces ----

## The piece names of `part` on `side` ("left", "right" or "" for a single part; "" on a paired
## part gives both sides).
func pieces_for(part: String, side: String) -> Array[String]:
	var names: Array[String] = []
	var entry: Variant = cfg["part_pieces"].get(part)
	if entry is Array:
		names.assign(entry)
	elif entry is Dictionary:
		for s in entry:
			if side == "" or side == s:
				names.append_array(entry[s])
	return names


func has_piece(piece_name: String) -> bool:
	return _pieces.has(piece_name)


func piece(piece_name: String) -> MeshInstance3D:
	return _pieces.get(piece_name)


func piece_visible(piece_name: String) -> bool:
	return _pieces.has(piece_name) and _pieces[piece_name].visible


## The names of the pieces that are gone, sorted.
func hidden_pieces() -> Array[String]:
	var names: Array[String] = []
	for piece_name in _pieces:
		if not _pieces[piece_name].visible:
			names.append(piece_name)
	names.sort()
	return names


## True while any piece of `part` (either side) is still shown.
func part_visible(part: String) -> bool:
	for piece_name in pieces_for(part, ""):
		if piece_visible(piece_name):
			return true
	return false


## Hides the pieces of `part` on `side`; returns their names. A lost lean part leans the body
## toward `side` (the lean's default side for a single part); a lost hop part makes it hop.
func remove_part(part: String, side: String) -> Array[String]:
	var names := pieces_for(part, side)
	for piece_name in names:
		if _pieces.has(piece_name):
			_pieces[piece_name].visible = false
	_lost_parts.append(part if side == "" else "%s:%s" % [part, side])
	var lean: Dictionary = cfg["lean"]
	if part == String(lean["part"]):
		var lean_side := side if side != "" else String(lean["default_side"])
		_lean_target = -float(cfg["side_x"][lean_side]) * float(lean["deg"])
	if part == String(cfg["hop"]["part"]):
		_hopping = true
	return names


## K5a: a lost part grows back out of its stump over `seconds`: its pieces show again from the joint, small to
## whole, with one last burst of blood from `spurt` (hit_fx-like numbers: amount, lifetime_s, speed_mps, radius_m,
## color). The stumps of those pieces go. A body that no longer lacks the lean or hop part stops leaning or hopping.
## Returns the piece names that were brought back.
func restore_part(part: String, side: String, seconds: float, spurt := {}) -> Array[String]:
	var names := pieces_for(part, side)
	var key := part if side == "" else "%s:%s" % [part, side]
	var at := _lost_parts.find(key)
	if at >= 0:
		_lost_parts.remove_at(at)
	for piece_name in names:
		if not _pieces.has(piece_name):
			continue
		_pieces[piece_name].visible = true
		_grow[piece_name] = [0.0, maxf(seconds, 0.001)]
		remove_stump(piece_name)
		if not spurt.is_empty():
			_add_spurt(piece_name, spurt)
	var lean: Dictionary = cfg["lean"]
	if part == String(lean["part"]) and not _still_lost(part):
		_lean_target = 0.0
	if part == String(cfg["hop"]["part"]):
		_hopping = _still_lost(part)
	_place_all()
	return names


func _still_lost(part: String) -> bool:
	for key in _lost_parts:
		if key == part or key.begins_with(part + ":"):
			return true
	return false


## True while any restored part is still popping out.
func is_growing() -> bool:
	return not _grow.is_empty()


func growing_pieces() -> Array[String]:
	var out: Array[String] = []
	for piece_name in _grow:
		out.append(piece_name)
	return out


func _add_spurt(piece_name: String, spurt: Dictionary) -> void:
	var drops := CPUParticles3D.new()
	drops.name = "Spurt_" + piece_name
	drops.amount = int(spurt["amount"])
	drops.lifetime = float(spurt["lifetime_s"])
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.direction = Vector3(0.0, 1.0, -0.3)
	drops.spread = 60.0
	drops.initial_velocity_min = float(spurt["speed_mps"]) * 0.5
	drops.initial_velocity_max = float(spurt["speed_mps"])
	drops.gravity = Vector3(0.0, -4.0, 0.0)
	var drop := SphereMesh.new()
	drop.radius = float(spurt["radius_m"])
	drop.height = 2.0 * float(spurt["radius_m"])
	var material := StandardMaterial3D.new()
	material.albedo_color = _color(spurt["color"])
	material.roughness = 1.0
	drop.material = material
	drops.mesh = drop
	var def: Dictionary = cfg["pieces"][piece_name]
	drops.position = pose_point(piece_name, _vec3(def["stump"]) if def.has("stump") else _vec3(def["at"]))
	root.add_child(drops)
	drops.emitting = true
	_spurts.append({"node": drops, "left": float(spurt["lifetime_s"]) + 0.1})


## The dark red cap where `piece_name` joined: a small sphere, shown for good. Null if the piece
## has no stump entry.
func add_stump(piece_name: String) -> MeshInstance3D:
	var def: Dictionary = cfg["pieces"].get(piece_name, {})
	if not def.has("stump"):
		return null
	var s: Array = def["stump"]
	var sphere := SphereMesh.new()
	sphere.radius = float(s[3])
	sphere.height = 2.0 * float(s[3])
	var cap := Traveler.gray_mesh(sphere, _color(cfg["stump_color"]))
	cap.name = "Stump_" + piece_name
	var joint := Vector3(float(s[0]), float(s[1]), float(s[2]))
	cap.set_meta("piece", piece_name)
	cap.set_meta("base", joint)
	cap.position = pose_point(piece_name, joint)
	root.add_child(cap)
	stumps.append(cap)
	return cap


## Takes the stump of `piece_name` away (the part grew back); true if there was one.
func remove_stump(piece_name: String) -> bool:
	var found := false
	for cap in stumps.duplicate():
		if cap.has_meta("piece") and String(cap.get_meta("piece")) == piece_name:
			stumps.erase(cap)
			cap.queue_free()
			found = true
	return found


## The stump of `piece_name` (null if none).
func stump_of(piece_name: String) -> MeshInstance3D:
	for cap in stumps:
		if cap.has_meta("piece") and String(cap.get_meta("piece")) == piece_name:
			return cap
	return null


## Keeps `node` (a child of root) on the cut of `piece_name`, in whatever pose the body is in.
func follow_cut(node: Node3D, piece_name: String) -> void:
	var def: Dictionary = cfg["pieces"].get(piece_name, {})
	var base := _vec3(def["stump"]) if def.has("stump") else _vec3(def["at"])
	_followers.append({"node": node, "piece": piece_name, "base": base})
	node.position = pose_point(piece_name, base)


func unfollow(node: Node3D) -> void:
	for entry in _followers.duplicate():
		if entry["node"] == node:
			_followers.erase(entry)


## Where `piece_name` joined the body, in world space (its stump's place, else its centre), in the pose
## the body has now.
func joint_world(piece_name: String) -> Vector3:
	var def: Dictionary = cfg["pieces"][piece_name]
	var at := _vec3(def["stump"]) if def.has("stump") else _vec3(def["at"])
	return root.to_global(pose_point(piece_name, at))


# ---- The sitting pose ----

## The thighs' length and the hips' standing place of one side ("l" or "r"): {L, hip}; L 0 if the body has no thigh.
func _thigh(side: String) -> Dictionary:
	var def: Dictionary = cfg["pieces"].get("thigh_" + side, {})
	if def.is_empty():
		return {"L": 0.0, "hip": Vector3.ZERO}
	var at := _vec3(def["at"])
	var length := float(def["size"][1])
	return {"L": length, "hip": at + Vector3(0.0, length / 2.0, 0.0)}


## The shoulder end of the arm pieces on one side: the arm swings about it.
func _arm_pivot(side: String) -> Vector3:
	var def: Dictionary = cfg["pieces"].get("upper_arm_" + side, {})
	if def.is_empty():
		return Vector3.ZERO
	return _vec3(def["at"]) + Vector3(0.0, float(def["size"][1]) / 2.0, 0.0)


func _hip_angle() -> float:
	return deg_to_rad(float(_sit_cfg.get("thigh_deg", 0.0))) * _sit_u


func _arm_angle() -> float:
	return deg_to_rad(float(_sit_cfg.get("arm_deg", 0.0))) * _sit_u + deg_to_rad(_cuff_deg) * _cuff_u


## How far the body has sunk because the thighs lie forward (m): the hips' height lost.
func sit_drop() -> float:
	var length := float(_thigh("l")["L"])
	return length * (1.0 - cos(_hip_angle()))


## Where a point that belongs to `piece_name` (standing coordinates, this node's root space) is in the pose
## now: the shins and feet hang from the knees the thighs carry forward, the arms swing from the shoulders.
func pose_point(piece_name: String, point: Vector3) -> Vector3:
	if _drag_u > 0.0 or _look_u > 0.0:
		var turn := _chain_angle_of(piece_name)
		if not is_nan(turn):
			return _rot_x_about(point, _chain_pivot_of(piece_name), turn)
	if (_sit_u <= 0.0 and _cuff_u <= 0.0) or (_sit_cfg.is_empty() and _cuff_u <= 0.0):
		return point
	var side := "l" if piece_name.ends_with("_l") else ("r" if piece_name.ends_with("_r") else "")
	if side == "":
		return point
	if LEG_PIECES.has(piece_name):
		var theta := _hip_angle()
		var length := float(_thigh(side)["L"])
		return point + Vector3(0.0, length * (1.0 - cos(theta)), -length * sin(theta))
	if ARM_PIECES.has(piece_name):
		var pivot := _arm_pivot(side)
		var phi := _arm_angle()
		var v := point - pivot
		return pivot + Vector3(v.x, v.y * cos(phi) - v.z * sin(phi), v.y * sin(phi) + v.z * cos(phi))
	return point


## The lowest point of a piece in the pose, relative to the traveler's feet (tests): its centre less half its height.
func piece_bottom(piece_name: String) -> float:
	var def: Dictionary = cfg["pieces"][piece_name]
	var height := 2.0 * float(def["size"][0]) if String(def["shape"]) == "sphere" else float(def["size"][1])
	return root.position.y + (_pieces[piece_name] as Node3D).position.y - height / 2.0


## A blood patch on the torso, at the next of the data's spots.
func splatter() -> MeshInstance3D:
	var spot_cfg: Dictionary = cfg["splatter"]
	var spots: Array = spot_cfg["spots"]
	var spot: Array = spots[splats.size() % spots.size()]
	var sphere := SphereMesh.new()
	sphere.radius = float(spot_cfg["radius"])
	sphere.height = 2.0 * float(spot_cfg["radius"])
	var patch := Traveler.gray_mesh(sphere, _color(spot_cfg["color"]))
	patch.name = "Splat%d" % splats.size()
	patch.position = _vec3(spot)
	patch.scale = Vector3(1.0, 1.0, float(spot_cfg["flatten"]))
	root.add_child(patch)
	splats.append(patch)
	return patch


## The nodes of the pieces in `names` that are still shown, plus the stumps standing for those
## pieces, plus (when `splats_from_y` is finite) the blood patches at or above that height.
func group_nodes(names: Array, splats_from_y := INF) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for piece_name in names:
		if _pieces.has(piece_name) and _pieces[piece_name].visible:
			nodes.append(_pieces[piece_name])
	for stump in stumps:
		if names.has(stump.name.substr("Stump_".length())):
			nodes.append(stump)
	for patch in splats:
		if patch.position.y >= splats_from_y:
			nodes.append(patch)
	return nodes


## A dark red cap (like a stump) at `at` (this node's space), `radius` big; named "Cap_<label>".
func add_cap(label: String, at: Vector3, radius: float) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = 2.0 * radius
	var cap := Traveler.gray_mesh(sphere, _color(cfg["stump_color"]))
	cap.name = "Cap_" + label
	cap.position = at
	root.add_child(cap)
	stumps.append(cap)
	return cap


## Tints the pieces in `names` toward `color` by `amount` (0 = their own colour, 1 = `color`);
## it stays under a later flash().
func set_overlay(names: Array, color: Color, amount: float) -> void:
	for piece_name in names:
		if _pieces.has(piece_name):
			_overlay[piece_name] = [color, clampf(amount, 0.0, 1.0)]
	_paint()


# ---- Motion ----

## Tints every piece `tint`, fading back to its own colour over `seconds`.
func flash(tint: Color, seconds: float) -> void:
	_flash_tint = tint
	_flash_total = maxf(seconds, 0.001)
	_flash_left = _flash_total
	_paint()


## The body tips over (toward the data's fall side) over fall.seconds. Once.
func fall() -> void:
	if _fall_t >= 0.0:
		return
	_fall_t = 0.0
	_fall_sign = -float(cfg["side_x"][String(cfg["fall"]["side"])])


func fall_seconds() -> float:
	return float(cfg["fall"]["seconds"])


## K5b: the body shakes where it lies for `seconds`, up to `deg` degrees, `hz` times a second, fading out.
func twitch(seconds: float, deg: float, hz: float) -> void:
	_twitch_total = maxf(seconds, 0.001)
	_twitch_left = _twitch_total
	_twitch_deg = deg
	_twitch_hz = hz


func is_twitching() -> bool:
	return _twitch_left > 0.0


## K5b: the body swells once and sinks back over `seconds` (a gasping breath), `amount` of its size.
func gasp(seconds: float, amount: float) -> void:
	_gasp_total = maxf(seconds, 0.001)
	_gasp_left = _gasp_total
	_gasp_amount = amount


func is_gasping() -> bool:
	return _gasp_left > 0.0


## K5b: a fallen body stands up again over `seconds`: the tip-over run backwards. The lost parts stay lost.
func get_up(seconds: float) -> void:
	if _fall_t < 0.0:
		return
	_getup_total = maxf(seconds, 0.001)
	_getup_left = _getup_total
	_fall_t = minf(_fall_t, fall_seconds())


func is_getting_up() -> bool:
	return _getup_left > 0.0


## The downed body tips forward over slump.seconds and stays alive, lying down. Once.
func slump() -> void:
	if _slump_t < 0.0:
		_slump_t = 0.0


## K2b / K5a: the body sits down over `seconds` onto what is as high as the thighs' undersides once they lie
## level (a log): hips bent, knees bent, feet on the ground, and it stops hopping. Once; the lost parts stay lost.
func sit(seconds: float) -> void:
	if _sit_t >= 0.0:
		return
	_sit_t = 0.0
	_sit_seconds = maxf(seconds, 0.001)


## K3b: a seated body stands up again (the fire went out), straight, as before. It may sit again.
func stand() -> void:
	_sit_t = -1.0
	_sit_u = 0.0
	_place_all()


## K6b-1: the arms swing back over `seconds`, `deg` degrees (negative: behind the back), the hands cuffed there. The
## lost parts stay lost. uncuff() lets them hang again.
func cuff(seconds: float, deg: float) -> void:
	_cuff_deg = deg
	_cuff_seconds = maxf(seconds, 0.001)
	_cuff_target = 1.0


func uncuff() -> void:
	_cuff_target = 0.0


## True while the hands are meant to be behind the back (or already are).
func is_cuffed() -> bool:
	return _cuff_target > 0.0


## How far the arms are behind the back, 0 (hanging) .. 1.
func cuff_amount() -> float:
	return _cuff_u


## K6b-2: the body is dragged by a limb or the collar: it turns onto its back (over drag.seconds as drag_set()'s `u` rises),
## the grabbed ankle or wrist lifts to the officer's hand, the other limbs trail, the head end is lifted when it is the
## collar. `kind` "leg", "arm" or "collar"; `side` "left" or "right" (a collar has none); `cfg` the data's drag block
## (back_deg, back_lift_m, points, trail_arm_deg, trail_arm_wobble_deg, trail_arm_hz, leg_wobble_deg).
func drag_begin(kind: String, side: String, cfg: Dictionary) -> void:
	_drag_kind = kind
	_drag_side = side
	_drag_cfg = cfg
	_drag_u = 0.0
	_drag_angle = 0.0
	_drag_bump = Vector3.ZERO


## Sets how far into the pose the body is (`u` 0..1), how far the grabbed limb is lifted (`angle`, radians) and the rocking
## (`bump`: x, z radians, y m), and puts every piece there.
func drag_set(u: float, angle: float, bump: Vector3) -> void:
	_drag_u = clampf(u, 0.0, 1.0)
	_drag_angle = angle
	_drag_bump = bump
	advance(0.0)


## The body lies as it did again (the arms and legs hang), however it is dragged.
func drag_end() -> void:
	_drag_kind = ""
	_drag_u = 0.0
	_drag_angle = 0.0
	_drag_bump = Vector3.ZERO
	advance(0.0)


func is_dragged() -> bool:
	return _drag_kind != ""


func drag_kind() -> String:
	return _drag_kind


func drag_side() -> String:
	return _drag_side


func drag_amount() -> float:
	return _drag_u


## True when the head is the end nearest the officer (a wrist or the collar), false for the feet (an ankle).
func drag_head_first() -> bool:
	return _drag_kind == "arm" or _drag_kind == "collar"


## The grabbed point on the body in the pose now (this node's root space).
func drag_point_local() -> Vector3:
	var base := _drag_base()
	if _drag_u <= 0.0 or _drag_kind == "collar" or _drag_kind == "":
		return base
	var piece := ("leg_" if _drag_kind == "leg" else "arm_") + ("l" if _drag_side == "left" else "r")
	var turn := _chain_angle_of(piece)
	return base if is_nan(turn) else _rot_x_about(base, _chain_pivot_of(piece), turn)


func drag_point_world() -> Vector3:
	return root.to_global(drag_point_local())


## The grabbed point before any pose (standing coordinates): the data's point for the limb and side.
func _drag_base() -> Vector3:
	var points: Dictionary = _drag_cfg.get("points", {})
	match _drag_kind:
		"leg", "arm":
			return _vec3((points[_drag_kind] as Dictionary)[_drag_side])
		"collar":
			return _vec3(points["collar"])
	return Vector3.ZERO


## How far the grabbed limb must lift (radians) for its end to be `hand_y` m above the ground when the body lies on its back
## (a collar: how far the head end is raised), and so the pose the officer's hand at that height asks for.
func drag_solve(hand_y: float) -> float:
	var base_y := global_position.y + float(_drag_cfg.get("back_lift_m", 0.15))
	var reach := 1.0
	match _drag_kind:
		"leg", "arm":
			var piece := ("leg_" if _drag_kind == "leg" else "arm_") + ("l" if _drag_side == "left" else "r")
			reach = (_chain_pivot_of(piece) - _drag_base()).length()
		"collar":
			reach = _drag_base().y
		_:
			return 0.0
	var top := deg_to_rad(float(_drag_cfg.get("lift_max_deg", 80.0)))
	return clampf(asin(clampf((hand_y - base_y) / maxf(reach, 0.01), -1.0, 1.0)), 0.0, top)


func _rot_x_about(point: Vector3, pivot: Vector3, angle: float) -> Vector3:
	var v := point - pivot
	return pivot + Vector3(v.x, v.y * cos(angle) - v.z * sin(angle), v.y * sin(angle) + v.z * cos(angle))


## The turn (about x, radians) a piece has in the dragged or the looking-up pose; NAN for a piece that holds still.
func _chain_angle_of(piece_name: String) -> float:
	if _look_u > 0.0 and _look_pieces.has(piece_name):
		return deg_to_rad(_look_deg) * smoothstep(0.0, 1.0, _look_u)
	if _drag_u <= 0.0 or _drag_kind == "":
		return NAN
	var is_leg := LEG_PIECES.has(piece_name) or piece_name.begins_with("thigh_")
	var is_arm := ARM_PIECES.has(piece_name)
	if not is_leg and not is_arm:
		return NAN
	var e := smoothstep(0.0, 1.0, _drag_u)
	var mine := "left" if piece_name.ends_with("_l") else "right"
	var grabbed := _drag_side == mine
	var phase := 0.0 if mine == "left" else PI
	if is_leg:
		if _drag_kind == "leg" and grabbed:
			return _drag_angle * e
		return sin(_t * TAU * float(_drag_cfg.get("trail_arm_hz", 1.3)) + phase) * deg_to_rad(float(_drag_cfg.get("leg_wobble_deg", 5.0))) * e
	if _drag_kind == "arm" and grabbed:
		return (PI - _drag_angle) * e
	var tilt := deg_to_rad(float(_drag_cfg.get("trail_arm_deg", 18.0))) + sin(_t * TAU * float(_drag_cfg.get("trail_arm_hz", 1.3)) + phase) * deg_to_rad(float(_drag_cfg.get("trail_arm_wobble_deg", 8.0)))
	return (PI - tilt if not drag_head_first() else tilt) * e


func _chain_pivot_of(piece_name: String) -> Vector3:
	if _look_pieces.has(piece_name):
		return _look_pivot
	var side := "l" if piece_name.ends_with("_l") else "r"
	if LEG_PIECES.has(piece_name) or piece_name.begins_with("thigh_"):
		return _thigh(side)["hip"]
	return _arm_pivot(side)


## The root of a dragged body: from the lying pose it has now onto its back (a collar's head end raised), with the rocking.
func _apply_drag_root() -> void:
	var e := smoothstep(0.0, 1.0, _drag_u)
	var theta := deg_to_rad(float(_drag_cfg.get("back_deg", 90.0)))
	if _drag_kind == "collar":
		theta -= _drag_angle
	var from_q := Quaternion(root.basis.orthonormalized())
	var back_q := Quaternion(Vector3.RIGHT, theta + _drag_bump.x) * Quaternion(Vector3.BACK, _drag_bump.z)
	root.basis = Basis(from_q.slerp(back_q, e))
	root.position.y = lerpf(root.position.y, float(_drag_cfg.get("back_lift_m", 0.15)) + _drag_bump.y, e)


## K6b-2: the head tips back (`deg` degrees, the face up) over `seconds`, the pieces in `pieces` turning about `pivot` (the
## base of the neck). look_down() lets it come back.
func look_up(deg: float, seconds: float, pieces: Array, pivot: Vector3) -> void:
	_look_deg = deg
	_look_seconds = maxf(seconds, 0.001)
	_look_target = 1.0
	_look_pivot = pivot
	_look_pieces.clear()
	for piece_name in pieces:
		_look_pieces.append(String(piece_name))


func look_down() -> void:
	_look_target = 0.0


func look_amount() -> float:
	return _look_u


## K6b-2: a round hits: the body leans away along `dir` (a world direction) `deg` degrees and springs back.
func jerk(dir: Vector3, deg: float) -> void:
	var local := global_transform.basis.inverse() * Vector3(dir.x, 0.0, dir.z)
	if local.length() < 0.001:
		return
	local = local.normalized()
	_jerk_vel += Vector2(-local.x, local.z) * deg_to_rad(deg) * 24.0


## The body bounces `speed` m/s up (a round into one who lies).
func hop(speed: float) -> void:
	_hop_vel = maxf(_hop_vel, speed)


## How far the last hit still leans the body (radians, the larger of the two), and how high it still hops (m); for tests.
func jerk_amount() -> float:
	return maxf(absf(_jerk_pos.x), absf(_jerk_pos.y))


func hop_height() -> float:
	return _hop_pos


func _tick_hit(delta: float) -> void:
	var left := delta
	while left > 0.0:
		var step := minf(left, 0.01)
		left -= step
		_jerk_vel += (-_jerk_pos * 520.0 - _jerk_vel * 16.0) * step
		_jerk_pos += _jerk_vel * step
		_hop_vel -= 22.0 * step
		_hop_pos += _hop_vel * step
		if _hop_pos < 0.0:
			_hop_pos = 0.0
			_hop_vel = absf(_hop_vel) * 0.35 if absf(_hop_vel) > 0.6 else 0.0


## A torn hole in the torso: a dark, flattened blob at `at` (root space), `radius` big, kept to the newest `cap`.
func add_hole(at: Vector3, radius: float, color: Color, cap: int) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = 2.0 * radius
	var hole := Traveler.gray_mesh(sphere, color)
	hole.name = "Hole%d" % holes.size()
	hole.position = at
	hole.scale = Vector3(1.0, 1.0, 0.3)
	root.add_child(hole)
	holes.append(hole)
	while holes.size() > maxi(cap, 1):
		var old: MeshInstance3D = holes.pop_front()
		old.queue_free()
	return hole


## The arms move a little while `on` (a traveler who works with their hands). `deg` is how far, `hz` how fast.
func set_working(on: bool, deg := 16.0, hz := 1.6) -> void:
	_working = on
	_work_deg = deg
	_work_hz = hz


func is_working() -> bool:
	return _working


## True while an arm piece is turned from rest by the working movement.
func arms_moving() -> bool:
	return _work_u > 0.001


func is_sitting() -> bool:
	return _sit_t >= 0.0


func is_seated() -> bool:
	return _sit_t >= _sit_seconds


## A revived body stands up again (D4): the slump is undone, the lost parts stay lost.
func unslump() -> void:
	_slump_t = -1.0


func slump_seconds() -> float:
	return float(cfg["slump"]["seconds"])


func is_slumping() -> bool:
	return _slump_t >= 0.0 and _slump_t < slump_seconds()


func is_slumped() -> bool:
	return _slump_t >= slump_seconds()


func is_falling() -> bool:
	return _fall_t >= 0.0 and _fall_t < fall_seconds()


func is_fallen() -> bool:
	return _fall_t >= fall_seconds()


## True once a hop part (a leg) is lost.
func is_hopping() -> bool:
	return _hopping


## The body's lean in degrees (absolute) while upright.
func lean_degrees() -> float:
	return absf(rad_to_deg(root.rotation.z))


## Runs the lean, the idle (breathing, or the hop), the fall and the flash by `delta` seconds.
func advance(delta: float) -> void:
	_t += delta
	_lean = move_toward(_lean, _lean_target, float(cfg["lean"]["speed_deg_s"]) * delta)
	var fall_u := 0.0
	if _getup_left > 0.0:
		_getup_left = maxf(_getup_left - delta, 0.0)
		_fall_t = fall_seconds() * _getup_left / _getup_total if _getup_left > 0.0 else -1.0
		if _fall_t >= 0.0:
			fall_u = smoothstep(0.0, 1.0, _fall_t / maxf(fall_seconds(), 0.001))
	elif _fall_t >= 0.0:
		_fall_t = minf(_fall_t + delta, fall_seconds())
		fall_u = smoothstep(0.0, 1.0, _fall_t / maxf(fall_seconds(), 0.001))
	var idle_y := 0.0
	if _hopping and _sit_t < 0.0:
		idle_y = absf(sin(_t * float(cfg["hop"]["hz"]) * PI)) * float(cfg["hop"]["height_m"])
	elif _sit_t < 0.0:
		idle_y = (0.5 + 0.5 * sin(_t * float(cfg["idle"]["hz"]) * TAU)) * float(cfg["idle"]["bob_m"])
	var slump_u := 0.0
	if _slump_t >= 0.0:
		_slump_t = minf(_slump_t + delta, slump_seconds())
		slump_u = smoothstep(0.0, 1.0, _slump_t / maxf(slump_seconds(), 0.001))
	if _sit_t >= 0.0:
		_sit_t = minf(_sit_t + delta, _sit_seconds)
		_sit_u = smoothstep(0.0, 1.0, _sit_t / _sit_seconds)
	else:
		_sit_u = 0.0
	root.rotation.y = 0.0
	root.rotation.z = lerpf(deg_to_rad(_lean), _fall_sign * deg_to_rad(float(cfg["fall"]["deg"])), fall_u)
	root.rotation.x = -deg_to_rad(float(cfg["slump"]["deg"])) * slump_u  # forward is -z, the front
	root.position.y = lerpf(lerpf(idle_y, float(cfg["slump"]["lift_m"]), slump_u), float(cfg["fall"]["lift_m"]), fall_u) - sit_drop()
	if _twitch_left > 0.0:  # K5b: shaking where it lies
		_twitch_left = maxf(_twitch_left - delta, 0.0)
		var fade := _twitch_left / _twitch_total
		var shake := sin(_t * _twitch_hz * TAU) * deg_to_rad(_twitch_deg) * fade
		root.rotation.x += shake
		root.rotation.z += cos(_t * _twitch_hz * 0.7 * TAU) * deg_to_rad(_twitch_deg) * 0.5 * fade
		root.position.y += absf(shake) * 0.4
	_tick_hit(delta)
	root.rotation.x += _jerk_pos.y
	root.rotation.z += _jerk_pos.x
	root.position.y += _hop_pos
	_look_u = move_toward(_look_u, _look_target, delta / maxf(_look_seconds, 0.001))
	if _gasp_left > 0.0:  # K5b: one swelling breath
		_gasp_left = maxf(_gasp_left - delta, 0.0)
		root.scale = Vector3.ONE * (1.0 + _gasp_amount * sin(PI * (1.0 - _gasp_left / _gasp_total)))
	elif root.scale != Vector3.ONE:
		root.scale = Vector3.ONE
	if _drag_u > 0.0:
		_apply_drag_root()
	_work_u = move_toward(_work_u, 1.0 if _working else 0.0, delta * 6.0)
	_cuff_u = move_toward(_cuff_u, _cuff_target, delta / _cuff_seconds)
	_tick_grow(delta)
	_place_all()
	_tick_spurts(delta)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_paint()


## Every piece where the pose puts it: the thighs level, the shins and feet under the knees, the arms
## forward (and the cooking movement on top), a growing piece small and coming out of its joint; the
## stumps and followers stay on their cuts.
func _place_all() -> void:
	var theta := _hip_angle()
	var phi := _arm_angle()
	var min_scale := float(_sit_cfg.get("grow_min_scale", 0.02))
	for piece_name in _pieces:
		var node: MeshInstance3D = _pieces[piece_name]
		var base: Vector3 = _base[piece_name]
		var spot := pose_point(piece_name, base)
		if piece_name == "thigh_l" or piece_name == "thigh_r":
			var thigh := _thigh("l" if piece_name.ends_with("_l") else "r")
			var length := float(thigh["L"])
			spot = Vector3(base.x, float(thigh["hip"].y) - length / 2.0 * cos(theta), -length / 2.0 * sin(theta))
			node.rotation.x = theta
		elif ARM_PIECES.has(piece_name):
			var swing := 0.0
			if _work_u > 0.0 or _working:
				var sign_side := 1.0 if piece_name.ends_with("_l") else -1.0
				swing = deg_to_rad(_work_deg) * _work_u * sin(_t * _work_hz * TAU + (0.0 if sign_side > 0.0 else PI))
			node.rotation.x = phi + swing
		if _grow.has(piece_name):
			var entry: Array = _grow[piece_name]
			var u := smoothstep(0.0, 1.0, float(entry[0]) / float(entry[1]))
			var def: Dictionary = cfg["pieces"][piece_name]
			var joint := pose_point(piece_name, _vec3(def["stump"]) if def.has("stump") else base)
			spot = joint.lerp(spot, u)
			node.scale = Vector3.ONE * lerpf(min_scale, 1.0, u)
		elif node.scale != Vector3.ONE:
			node.scale = Vector3.ONE
		if _drag_u > 0.0 or _look_u > 0.0:
			var turn := _chain_angle_of(piece_name)
			if not is_nan(turn):
				spot = _rot_x_about(base, _chain_pivot_of(piece_name), turn)
				node.rotation.x = turn
		node.position = spot
	for cap in stumps:
		if cap.has_meta("piece"):
			cap.position = pose_point(String(cap.get_meta("piece")), cap.get_meta("base"))
	for entry in _followers:
		if is_instance_valid(entry["node"]):
			(entry["node"] as Node3D).position = pose_point(String(entry["piece"]), entry["base"])


func _tick_grow(delta: float) -> void:
	for piece_name in _grow.keys():
		_grow[piece_name][0] = float(_grow[piece_name][0]) + delta
		if float(_grow[piece_name][0]) >= float(_grow[piece_name][1]):
			_grow.erase(piece_name)


func _tick_spurts(delta: float) -> void:
	for entry in _spurts.duplicate():
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			_spurts.erase(entry)
			if is_instance_valid(entry["node"]):
				(entry["node"] as Node).queue_free()


## Every piece's colour: its own, the flash tint fading back to it, then any overlay on top.
func _paint() -> void:
	var back := 1.0 - _flash_left / _flash_total
	for piece_name in _pieces:
		var material: StandardMaterial3D = _pieces[piece_name].material_override
		var shown: Color = _flash_tint.lerp(_base_colors[piece_name], back)
		if _overlay.has(piece_name):
			shown = shown.lerp(_overlay[piece_name][0], _overlay[piece_name][1])
		material.albedo_color = shown


static func _color(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
