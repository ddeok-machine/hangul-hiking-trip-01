extends Node3D
## The placeholder mannequin of the disaster scene (D3a): a body of primitives, one piece per part
## so each can vanish. Built from the disaster block's scene.body (layout, colours, the part ->
## pieces map and every number below). Feet at this node's origin, the front toward -z.
##
## remove_part() hides the pieces a body_state hit took; add_stump() puts the dark red cap where a
## piece joined; splatter() adds a blood patch on the torso. A lost waist leans the body, a lost
## leg makes it hop, fall() tips it over. advance() runs all the motion by hand (the scene's
## step()), so nothing here depends on the frame rate or on tweens.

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


# ---- Motion ----

## Tints every piece `tint`, fading back to its own colour over `seconds`.
func flash(tint: Color, seconds: float) -> void:
	_flash_tint = tint
	_flash_total = maxf(seconds, 0.001)
	_flash_left = _flash_total
	_apply_flash()


## The body tips over (toward the data's fall side) over fall.seconds. Once.
func fall() -> void:
	if _fall_t >= 0.0:
		return
	_fall_t = 0.0
	_fall_sign = -float(cfg["side_x"][String(cfg["fall"]["side"])])


func fall_seconds() -> float:
	return float(cfg["fall"]["seconds"])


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
	if _hopping:
		idle_y = absf(sin(_t * float(cfg["hop"]["hz"]) * PI)) * float(cfg["hop"]["height_m"])
	else:
		idle_y = (0.5 + 0.5 * sin(_t * float(cfg["idle"]["hz"]) * TAU)) * float(cfg["idle"]["bob_m"])
	root.rotation.z = lerpf(deg_to_rad(_lean), _fall_sign * deg_to_rad(float(cfg["fall"]["deg"])), fall_u)
	root.position.y = lerpf(idle_y, float(cfg["fall"]["lift_m"]), fall_u)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_apply_flash()


func _apply_flash() -> void:
	var back := 1.0 - _flash_left / _flash_total
	for piece_name in _pieces:
		var material: StandardMaterial3D = _pieces[piece_name].material_override
		material.albedo_color = _flash_tint.lerp(_base_colors[piece_name], back)


static func _color(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
