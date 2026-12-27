extends Node3D
## The placeholder look of the camp's visitor (K4b; data: camp.walk.visitor): a bright capsule figure with a
## head and two arms that can walk, sit, wave her arms, cry, slump and lie down, a scrap of paper that can lie
## on the ground and the acorns that tumble out of her bag. No collider: nobody bumps into her. The camp's
## clock drives it (advance), so it stops where the camp stops.
##
## K5a: she has legs and sits as the travelers do: the thighs lie level on her own log, the shins stay down with
## the feet on the ground, and the body sinks by what the thighs take of its height.
##
## Places are world (x, z) over the ground; the data gives them as offsets from the fire spot.

const Traveler := preload("res://scenes/foraging/traveler.gd")

var pose := ""
var hidden_now := true
var scrap_node: MeshInstance3D
var acorn_nodes: Array[MeshInstance3D] = []

var _look: Dictionary
var _cfg: Dictionary
var _origin := Vector2.ZERO  ## the fire spot
var _seat := Vector2.ZERO
var _spawn := Vector2.ZERO
var _exit_at := Vector2.ZERO
var _pos := Vector2.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _move_t := 0.0
var _move_s := 0.0
var _moving := false
var _body: Node3D  ## at her feet; tilts and sinks as a whole
var _arms: Array[Node3D] = []
var _head: MeshInstance3D
var _hips: Array[Node3D] = []  ## the thighs turn about these
var _shins: Array[Node3D] = []  ## hang vertical from the knees
var _feet: Array[Node3D] = []
var _log: MeshInstance3D  ## her seat, shown while she is here
var _t := 0.0
var _sit := 0.0
var _lean := 0.0
var _lie := 0.0
var _wave := 0.0
var _cry := 0.0
var _walk := 0.0
var _target := {"sit": 0.0, "lean": 0.0, "lie": 0.0, "wave": 0.0, "cry": 0.0, "walk": 0.0}
var _tumbles: Array[Dictionary] = []  ## {node, from, to, t}


## `cfg` is camp.walk.visitor; `origin` the fire spot (x, z).
func setup(cfg: Dictionary, origin: Vector2) -> void:
	name = "Visitor"
	_cfg = cfg
	_look = cfg["look"]
	_origin = origin
	_seat = origin + _vec2(cfg["seat"])
	_spawn = origin + _vec2(cfg["spawn"])
	_exit_at = origin + _vec2(cfg["leave_to"])
	var height := float(_look["height_m"])
	var radius := float(_look["radius_m"])
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var hip := float(_look["hip_m"])
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height - hip
	var torso := _bright(capsule, _color(_look["color"]))
	torso.name = "Torso"
	torso.position.y = hip + (height - hip) / 2.0
	_body.add_child(torso)
	var thick := float(_look["leg_thickness_m"])
	var foot_size: Array = _look["foot_size_m"]
	for side in [-1.0, 1.0]:
		var x: float = side * (float(_look["leg_gap_m"]) / 2.0 + thick / 2.0)
		var pivot := Node3D.new()
		pivot.name = "Hip%s" % ("L" if side < 0.0 else "R")
		pivot.position = Vector3(x, hip, 0.0)
		var thigh_box := BoxMesh.new()
		thigh_box.size = Vector3(thick, hip / 2.0, thick)
		var thigh := _bright(thigh_box, _color(_look["color"]))
		thigh.position.y = -hip / 4.0
		pivot.add_child(thigh)
		_body.add_child(pivot)
		_hips.append(pivot)
		var shin := Node3D.new()
		shin.name = "Shin%s" % ("L" if side < 0.0 else "R")
		var shin_box := BoxMesh.new()
		shin_box.size = Vector3(thick, hip / 2.0 - float(foot_size[1]), thick)
		var shin_mesh := _bright(shin_box, _color(_look["color"]))
		shin_mesh.position.y = -(hip / 2.0 - float(foot_size[1])) / 2.0
		shin.add_child(shin_mesh)
		var foot_box := BoxMesh.new()
		foot_box.size = Vector3(float(foot_size[0]), float(foot_size[1]), float(foot_size[2]))
		var foot := _bright(foot_box, _color(_look["skin"]))
		foot.name = "Foot"
		foot.position = Vector3(0.0, -(hip / 2.0 - float(foot_size[1])) - float(foot_size[1]) / 2.0, -0.06)
		shin.add_child(foot)
		_body.add_child(shin)
		_shins.append(shin)
		_feet.append(foot)
	var ball := SphereMesh.new()
	ball.radius = float(_look["head_radius_m"])
	ball.height = ball.radius * 2.0
	_head = _bright(ball, _color(_look["skin"]))
	_head.name = "Head"
	_head.position.y = height + ball.radius * 0.55
	_body.add_child(_head)
	var arm_size: Array = _look["arm_size_m"]
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.name = "Arm%s" % ("L" if side < 0.0 else "R")
		shoulder.position = Vector3(side * (radius + 0.06), height * 0.78, 0.0)
		var box := BoxMesh.new()
		box.size = Vector3(float(arm_size[0]), float(arm_size[1]), float(arm_size[2]))
		var arm := _bright(box, _color(_look["color"]))
		arm.position.y = -float(arm_size[1]) / 2.0
		shoulder.add_child(arm)
		_body.add_child(shoulder)
		_arms.append(shoulder)
	visible = false
	if get_parent() != null:
		var log_size: Array = _look["log_size_m"]
		var log_box := BoxMesh.new()
		log_box.size = Vector3(float(log_size[0]), float(log_size[1]), float(log_size[2]))
		_log = Traveler.gray_mesh(log_box, _color(_look["log_color"]))
		_log.name = "Seat_visitor"
		get_parent().add_child(_log)
		_log.global_position = Vector3(_seat.x, float(log_size[1]) / 2.0, _seat.y)
		var toward := origin - _seat
		_log.rotation.y = atan2(-toward.x, -toward.y)
		_log.visible = false
	_apply()


func _bright(mesh: Mesh, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = Traveler.gray_mesh(mesh, color)
	var material := node.material_override as StandardMaterial3D
	if material != null:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = float(_look["emission"])
	return node


## Shows her at the spawn place, walking to her seat over `seconds`.
func arrive(seconds: float) -> void:
	hidden_now = false
	visible = true
	if _log != null:
		_log.visible = true
	_pos = _spawn
	_walk_to(_seat, seconds)
	_set_targets("walk")


## Changes what she is doing: walk, sit, wave, cry, slump, lie or leave (`seconds` is how long the move takes).
func set_pose(new_pose: String, seconds: float) -> void:
	if hidden_now and new_pose != "leave":
		return
	pose = new_pose
	if new_pose == "leave":
		_walk_to(_exit_at, maxf(seconds, 0.1))
	elif new_pose != "walk" and _moving:
		_pos = _to  # (the arrival is over: she is on her seat)
		_moving = false
	_set_targets(new_pose)


## She is gone: nothing of her shows.
func vanish() -> void:
	hidden_now = true
	visible = false
	_moving = false
	if _log != null:
		_log.visible = false


## Her place now (x, z).
func position_xz() -> Vector2:
	return _pos


func is_moving() -> bool:
	return _moving


## How far she has gone down onto the ground or her seat (0 standing .. 1), for tests.
func sit_amount() -> float:
	return _sit


func lie_amount() -> float:
	return _lie


func lean_amount() -> float:
	return _lean


func wave_amount() -> float:
	return _wave


## The scrap lies on the ground beside her (or not).
func show_scrap(on: bool) -> void:
	if on:
		if scrap_node == null:
			var cfg: Dictionary = _cfg["scrap"]
			var size: Array = cfg["size_m"]
			var paper := BoxMesh.new()
			paper.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
			scrap_node = Traveler.gray_mesh(paper, _color(cfg["color"]))
			scrap_node.name = "Scrap"
			get_parent().add_child(scrap_node)
			var at := _seat + _vec2(cfg["offset"])
			scrap_node.global_position = Vector3(at.x, float(size[1]) / 2.0 + 0.012, at.y)
			scrap_node.rotation.y = 0.6
	elif scrap_node != null:
		scrap_node.queue_free()
		scrap_node = null


## Where the scrap lies (x, z).
func scrap_spot() -> Vector2:
	return _seat + _vec2(_cfg["scrap"]["offset"])


## `count` acorns tumble out of her bag over the ground by her.
func spill(count: int) -> void:
	var cfg: Dictionary = _cfg["acorns"]
	var sphere := SphereMesh.new()
	sphere.radius = float(cfg["radius_m"])
	sphere.height = sphere.radius * 2.0
	for i in count:
		var node := Traveler.gray_mesh(sphere, _color(cfg["color"]))
		node.name = "Acorn"
		get_parent().add_child(node)
		var side := -1.0 if i % 2 == 0 else 1.0
		var from := Vector3(_seat.x + side * 0.2, 0.7, _seat.y + 0.1)
		var to := Vector3(_seat.x + side * float(cfg["spread_m"]) * (0.6 + 0.4 * float(i)), float(cfg["radius_m"]), _seat.y + 0.7 + 0.2 * float(i))
		node.global_position = from
		acorn_nodes.append(node)
		_tumbles.append({"node": node, "from": from, "to": to, "t": 0.0})


func advance(delta: float) -> void:
	_t += delta
	if _moving:
		_move_t += delta
		var u := clampf(_move_t / maxf(_move_s, 0.001), 0.0, 1.0)
		_pos = _from.lerp(_to, u)
		if u >= 1.0:
			_moving = false
	var rate := delta / maxf(float(_cfg["blend_s"]), 0.01)
	_sit = move_toward(_sit, float(_target["sit"]), rate)
	_lean = move_toward(_lean, float(_target["lean"]), rate)
	_lie = move_toward(_lie, float(_target["lie"]), rate)
	_wave = move_toward(_wave, float(_target["wave"]), rate)
	_cry = move_toward(_cry, float(_target["cry"]), rate)
	_walk = move_toward(_walk, float(_target["walk"]), rate)
	_tick_tumbles(delta)
	_apply()


func _walk_to(to: Vector2, seconds: float) -> void:
	_from = _pos
	_to = to
	_move_t = 0.0
	_move_s = seconds
	_moving = true


func _set_targets(new_pose: String) -> void:
	_target = {"sit": 0.0, "lean": 0.0, "lie": 0.0, "wave": 0.0, "cry": 0.0, "walk": 0.0}
	match new_pose:
		"walk", "leave":
			_target["walk"] = 1.0
		"sit":
			_target["sit"] = 1.0
		"wave":
			_target["sit"] = 1.0
			_target["wave"] = 1.0
		"cry":
			_target["sit"] = 1.0
			_target["cry"] = 1.0
			_target["lean"] = 0.35
		"slump":
			_target["sit"] = 1.0
			_target["lean"] = 1.0
		"lie":
			_target["lie"] = 1.0


## The figure's pose on the nodes.
func _apply() -> void:
	if _body == null:
		return
	var height := float(_look["height_m"])
	var shake := sin(_t * 30.0) * float(_look["shake_m"]) * _cry
	var sway := sin(_t * TAU * float(_look["sway_hz"])) * deg_to_rad(float(_look["sway_deg"])) * _walk
	var bob := absf(sin(_t * TAU * float(_look["sway_hz"]))) * 0.05 * _walk
	var facing := _facing()
	global_position = Vector3(_pos.x + shake, 0.0, _pos.y)
	rotation.y = facing
	var theta := deg_to_rad(90.0) * _sit * (1.0 - _lie)
	var thigh_len := float(_look["hip_m"]) / 2.0
	_body.position.y = -thigh_len * (1.0 - cos(theta)) + float(_look["radius_m"]) * _lie + bob
	var foot_h := float(_look["foot_size_m"][1])
	for i in _hips.size():  # the thighs forward from the hips, the shins and feet hang from the knees, vertical
		_hips[i].rotation.x = theta
		_shins[i].position = _hips[i].position + Vector3(0.0, -thigh_len * cos(theta), -thigh_len * sin(theta))
		_shins[i].rotation = Vector3.ZERO
		_feet[i].position.y = -(thigh_len - foot_h) - foot_h / 2.0
	_body.rotation = Vector3(-deg_to_rad(float(_look["lean_deg"])) * _lean * (1.0 - _lie), 0.0, sway + deg_to_rad(90.0) * _lie * float(_look["tip_side"]))
	var swing := sin(_t * TAU * float(_look["wave_hz"])) * deg_to_rad(float(_look["wave_deg"]))
	for i in _arms.size():
		var opposite := -1.0 if i == 1 else 1.0
		var raise := -deg_to_rad(150.0) * _wave + -deg_to_rad(160.0) * _cry
		_arms[i].rotation.x = raise + swing * _wave * opposite + sin(_t * TAU * float(_look["sway_hz"]) + float(i) * PI) * 0.5 * _walk + deg_to_rad(float(_look["arm_sit_deg"])) * _sit * (1.0 - _lie)
	_head.position.y = height + float(_look["head_radius_m"]) * 0.55


## Facing: toward the fire when she sits, along her way when she walks.
func _facing() -> float:
	var toward := _origin - _pos
	if _moving:
		toward = _to - _from
	if toward.length() < 0.001:
		return rotation.y
	return atan2(-toward.x, -toward.y)


func _tick_tumbles(delta: float) -> void:
	var total := float(_cfg["acorns"]["tumble_s"])
	for entry in _tumbles.duplicate():
		entry["t"] = float(entry["t"]) + delta
		var u := clampf(float(entry["t"]) / maxf(total, 0.001), 0.0, 1.0)
		var node: MeshInstance3D = entry["node"]
		if not is_instance_valid(node):
			_tumbles.erase(entry)
			continue
		var from: Vector3 = entry["from"]
		var to: Vector3 = entry["to"]
		var at := from.lerp(to, u)
		at.y = lerpf(from.y, to.y, u) + absf(sin(u * PI * 3.0)) * 0.25 * (1.0 - u)
		node.global_position = at
		if u >= 1.0:
			_tumbles.erase(entry)
			acorn_nodes.erase(node)
			node.queue_free()


## True while an acorn still tumbles.
func tumbling() -> bool:
	return not _tumbles.is_empty()


static func _vec2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
