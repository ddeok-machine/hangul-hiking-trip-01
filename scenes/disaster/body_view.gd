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
## D3b: slump() tips a downed (alive) body forward; fall() is the tip-over after a death cutscene.
## set_overlay() tints pieces toward a colour (the charred head) and composes with flash();
## group_nodes() lists the nodes a cutscene moves together; add_cap() puts a red cap on a cut.

const Traveler := preload("res://scenes/foraging/traveler.gd")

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
var _sit_t := -1.0  ## < 0: standing; else seconds since sit()
var _sit_drop := 0.0
var _sit_seconds := 0.5
var _working := false  ## the arms move a little (cooking)
var _work_u := 0.0  ## 0..1, how far into the working movement
var _work_deg := 16.0
var _work_hz := 1.6
var _overlay := {}  ## piece name -> [Color, amount 0..1]
var _flash_left := 0.0
var _flash_total := 0.001
var _flash_tint := Color.WHITE


## `body_cfg` is scene.body. `traveler_color` tints the pieces whose colour is "traveler".
func setup(body_cfg: Dictionary, traveler_color: Color) -> void:
	cfg = body_cfg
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
	cap.position = Vector3(float(s[0]), float(s[1]), float(s[2]))
	root.add_child(cap)
	stumps.append(cap)
	return cap


## Where `piece_name` joined the body, in world space (its stump's place, else its centre).
func joint_world(piece_name: String) -> Vector3:
	var def: Dictionary = cfg["pieces"][piece_name]
	var at := _vec3(def["stump"]) if def.has("stump") else _vec3(def["at"])
	return root.to_global(at)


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


## The downed body tips forward over slump.seconds and stays alive, lying down. Once.
func slump() -> void:
	if _slump_t < 0.0:
		_slump_t = 0.0


## K2b: the body sits down: it sinks `drop_m` over `seconds` (onto a log or the ground; the legs go
## under it, placeholder) and stops hopping. Once; the lost parts stay lost.
func sit(drop_m: float, seconds: float) -> void:
	if _sit_t >= 0.0:
		return
	_sit_t = 0.0
	_sit_drop = drop_m
	_sit_seconds = maxf(seconds, 0.001)


## K3b: a seated body stands up again (the fire went out). It may sit again.
func stand() -> void:
	_sit_t = -1.0
	_sit_drop = 0.0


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
	if _fall_t >= 0.0:
		_fall_t = minf(_fall_t + delta, fall_seconds())
		fall_u = smoothstep(0.0, 1.0, _fall_t / maxf(fall_seconds(), 0.001))
	var idle_y := 0.0
	if _hopping and _sit_t < 0.0:
		idle_y = absf(sin(_t * float(cfg["hop"]["hz"]) * PI)) * float(cfg["hop"]["height_m"])
	else:
		idle_y = (0.5 + 0.5 * sin(_t * float(cfg["idle"]["hz"]) * TAU)) * float(cfg["idle"]["bob_m"])
	var slump_u := 0.0
	if _slump_t >= 0.0:
		_slump_t = minf(_slump_t + delta, slump_seconds())
		slump_u = smoothstep(0.0, 1.0, _slump_t / maxf(slump_seconds(), 0.001))
	var sit_u := 0.0
	if _sit_t >= 0.0:
		_sit_t = minf(_sit_t + delta, _sit_seconds)
		sit_u = smoothstep(0.0, 1.0, _sit_t / _sit_seconds)
	root.rotation.z = lerpf(deg_to_rad(_lean), _fall_sign * deg_to_rad(float(cfg["fall"]["deg"])), fall_u)
	root.rotation.x = -deg_to_rad(float(cfg["slump"]["deg"])) * slump_u  # forward is -z, the front
	root.position.y = lerpf(lerpf(idle_y, float(cfg["slump"]["lift_m"]), slump_u), float(cfg["fall"]["lift_m"]), fall_u) - _sit_drop * sit_u
	_work_u = move_toward(_work_u, 1.0 if _working else 0.0, delta * 6.0)
	if _work_u > 0.0 or _working:
		for arm in ["upper_arm_l", "upper_arm_r", "arm_l", "arm_r", "hand_l", "hand_r"]:
			if _pieces.has(arm):
				var side := 1.0 if arm.ends_with("_l") else -1.0
				_pieces[arm].rotation.x = deg_to_rad(_work_deg) * _work_u * sin(_t * _work_hz * TAU + (0.0 if side > 0.0 else PI))
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_paint()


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
