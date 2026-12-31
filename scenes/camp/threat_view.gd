extends Node3D
## What the helicopter looks like (K6a), placeholder art; no rules here. A dark shape with a searchlight beam under it
## (seen only by the sitting camera), the light circle where the beam meets the ground (seen from the walking camera
## and the sitting one), and the umbrella that stands over a covered fire. Where they are comes from the clock
## (threat.gd) and the path data (camp.walk.threat.look): a plain pass crosses the sky and the beam sweeps the ground
## ahead of the camp; a sweep's beam creeps down to the fire and rests on it; a helicopter that circles or leaves
## goes round the fire and then away. Data: camp.walk.threat.look.

var look: Dictionary = {}
var fire := Vector3.ZERO
var heli: Node3D
var rotor: MeshInstance3D
var nav_light: MeshInstance3D
var beam: MeshInstance3D
var circle: MeshInstance3D
var umbrella: Node3D

var override: Dictionary = {}  ## K6b-2: {pos: Vector3, yaw: float}: the gun show puts the helicopter there (the beam stays on the fire)
var light_on := true  ## K6b-3: the searchlight (the beam, its circle and the red light) is on
var gone := false  ## K6b-3: the helicopter is gone from the picture (the nuke's flash)
var _t := 0.0
var _heli_at := Vector3.ZERO
var _ground_at := Vector3.ZERO


## `look` is camp.walk.threat.look; `fire_at` the fire spot over (x, z).
func setup(look_cfg: Dictionary, fire_at: Vector2) -> void:
	name = "ThreatView"
	look = look_cfg
	fire = Vector3(fire_at.x, 0.0, fire_at.y)
	_build_heli()
	_build_beam()
	_build_circle()
	_build_umbrella()
	hide_all()


func hide_all() -> void:
	heli.visible = false
	beam.visible = false
	circle.visible = false
	umbrella.visible = false


## Puts everything where the clock says. `sitting`: the sitting camera is up (it sees the helicopter and its beam);
## `covered`: the umbrella stands over the fire.
func apply(threat, sitting: bool, covered: bool, delta: float) -> void:
	_t += delta
	umbrella.visible = covered
	if gone:
		heli.visible = false
		beam.visible = false
		circle.visible = false
		return
	if threat == null or threat.phase == "idle":
		heli.visible = false
		beam.visible = false
		circle.visible = false
		return
	var at := placement(threat)
	if not override.is_empty():
		at = {"heli": override["pos"], "ground": fire}
	_heli_at = at["heli"]
	_ground_at = at["ground"]
	circle.visible = light_on
	circle.position = Vector3(_ground_at.x, float((look["circle"] as Dictionary)["height_m"]) * 0.5, _ground_at.z)
	heli.visible = sitting
	beam.visible = sitting and light_on
	if not sitting:
		return
	heli.position = _heli_at
	heli.rotation.y = float(override["yaw"]) if not override.is_empty() else (0.0 if threat.dir > 0.0 else PI)
	rotor.rotation.y = _t * TAU * float(look["heli"]["rotor_hz"])
	nav_light.visible = light_on and fmod(_t * float(look["heli"]["light_hz"]), 1.0) < 0.5
	_aim_beam(_heli_at, _ground_at)


## Where the helicopter and the spot of light on the ground are: {heli: Vector3, ground: Vector3}.
func placement(th) -> Dictionary:
	var p: Dictionary = look["path"]
	var span := float(p["span_m"])
	var height := float(p["heli_height_m"])
	var dir: float = th.dir
	var ground_z := fire.z - float(p["ground_ahead_m"]) + float(th.lane) * float(p["lane_m"])
	var heli_z := fire.z - float(p["heli_behind_m"])
	var lead := float(p["lead_m"]) * dir
	var approach_x := fire.x - dir * float(p["approach_x_m"])
	var hover := Vector3(fire.x + dir * float(p["hover_dx_m"]), float(p["hover_height_m"]), fire.z - float(p["hover_behind_m"]))
	match th.phase:
		"pass":
			var x: float
			if th.sweep:
				x = lerpf(fire.x - dir * span, approach_x, smoothstep(0.0, 1.0, float(th.approach_u())))
			else:
				x = lerpf(fire.x - dir * span, fire.x + dir * span, clampf(th.pass_t / th.pass_s(), 0.0, 1.0))
			return {"heli": Vector3(x, height, heli_z), "ground": Vector3(x + lead, 0.0, ground_z)}
		"creep":
			var c: float = smoothstep(0.0, 1.0, th.creep_u())
			var h0 := Vector3(approach_x, height, heli_z)
			var g0 := Vector3(approach_x + lead, 0.0, ground_z)
			return {"heli": h0.lerp(hover, c), "ground": g0.lerp(fire, c)}
		"spotted", "caught":
			return {"heli": hover + Vector3(0.0, sin(_t * 2.0) * float(p["bob_m"]), 0.0), "ground": fire}
		"circle", "leave":
			var total: float = th.circle_s() if th.phase == "circle" else th.leave_s()
			var angle: float = th.phase_t * float(p["orbit_hz"]) * TAU
			var round_fire := Vector3(cos(angle), 0.0, sin(angle))
			var ground: Vector3 = fire + round_fire * float(p["orbit_m"]) * smoothstep(0.0, 1.0, float(th.phase_t))
			var up := hover + round_fire
			var exit_s := maxf(float(p["exit_s"]), 0.001)
			var away: float = smoothstep(0.0, 1.0, (float(th.phase_t) - (total - exit_s)) / exit_s)
			var gone := Vector3(fire.x + dir * (span + 10.0), height, heli_z)
			return {"heli": up.lerp(gone, away), "ground": ground.lerp(Vector3(gone.x + lead, 0.0, ground_z), away)}
	return {"heli": Vector3(fire.x - dir * span, height, heli_z), "ground": Vector3(fire.x - dir * span, 0.0, ground_z)}


## K6b-2: the helicopter is at `pos` turned `yaw` (radians about up; 0 is nose to +x, its side to the camera), at once.
func set_override(pos: Vector3, yaw: float) -> void:
	override = {"pos": pos, "yaw": yaw}
	_heli_at = pos
	_ground_at = fire
	heli.position = pos
	heli.rotation.y = yaw
	if heli.visible:
		_aim_beam(pos, fire)


func clear_override() -> void:
	override = {}
	light_on = true
	gone = false


## K6b-3: the searchlight goes off (or on again).
func set_light(on: bool) -> void:
	light_on = on
	if not on:
		beam.visible = false
		circle.visible = false
		nav_light.visible = false


## K6b-3: the helicopter is out of the picture (or back).
func set_gone(on: bool) -> void:
	gone = on
	if on:
		heli.visible = false
		beam.visible = false
		circle.visible = false


func heli_at() -> Vector3:
	return _heli_at


func ground_at() -> Vector3:
	return _ground_at


## True while the light circle shows on the ground.
func circle_shown() -> bool:
	return circle.visible


# ---- Building ----

func _build_heli() -> void:
	var h: Dictionary = look["heli"]
	heli = Node3D.new()
	heli.name = "Heli"
	add_child(heli)
	var dark := _unshaded(_color3(h["color"]))
	var body_size: Array = h["body_m"]
	var body := BoxMesh.new()
	body.size = Vector3(float(body_size[0]), float(body_size[1]), float(body_size[2]))
	heli.add_child(_mesh("Body", body, dark, Vector3.ZERO))
	var tail_size: Array = h["tail_m"]
	var tail := BoxMesh.new()
	tail.size = Vector3(float(tail_size[0]), float(tail_size[1]), float(tail_size[2]))
	heli.add_child(_mesh("Tail", tail, dark, Vector3(-(float(body_size[0]) + float(tail_size[0])) * 0.5, float(body_size[1]) * 0.15, 0.0)))
	var disc := CylinderMesh.new()
	disc.top_radius = float(h["rotor_radius_m"])
	disc.bottom_radius = float(h["rotor_radius_m"])
	disc.height = 0.06
	rotor = _mesh("Rotor", disc, dark, Vector3(0.0, float(body_size[1]) * 0.5 + 0.2, 0.0))
	heli.add_child(rotor)
	var bead := SphereMesh.new()
	bead.radius = 0.18
	bead.height = 0.36
	nav_light = _mesh("NavLight", bead, _unshaded(_color3(h["light_color"])), Vector3(-float(body_size[0]) * 0.5 - float(tail_size[0]), float(body_size[1]) * 0.15 + 0.25, 0.0))
	heli.add_child(nav_light)


func _build_beam() -> void:
	var b: Dictionary = look["beam"]
	var cone := CylinderMesh.new()
	cone.top_radius = float(b["top_radius_m"])
	cone.bottom_radius = float(b["radius_m"])
	cone.height = 1.0
	cone.radial_segments = 14
	cone.rings = 1
	beam = _mesh("Beam", cone, _glow(_color4(b["color"])), Vector3.ZERO)
	add_child(beam)


func _build_circle() -> void:
	var c: Dictionary = look["circle"]
	var disc := CylinderMesh.new()
	disc.top_radius = float(c["radius_m"])
	disc.bottom_radius = float(c["radius_m"])
	disc.height = float(c["height_m"])
	disc.radial_segments = 24
	circle = _mesh("Circle", disc, _glow(_color4(c["color"])), Vector3.ZERO)
	add_child(circle)


func _build_umbrella() -> void:
	var u: Dictionary = look["umbrella"]
	umbrella = Node3D.new()
	umbrella.name = "Umbrella"
	add_child(umbrella)
	umbrella.position = fire
	var canopy := CylinderMesh.new()
	canopy.top_radius = 0.0
	canopy.bottom_radius = float(u["radius_m"])
	canopy.height = float(u["canopy_m"])
	var shade := StandardMaterial3D.new()
	shade.albedo_color = _color3(u["color"])
	shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	umbrella.add_child(_mesh("Canopy", canopy, shade, Vector3(0.0, float(u["height_m"]), 0.0)))
	var pole := CylinderMesh.new()
	pole.top_radius = float(u["pole_radius_m"])
	pole.bottom_radius = float(u["pole_radius_m"])
	pole.height = float(u["height_m"])
	var wood := StandardMaterial3D.new()
	wood.albedo_color = _color3(u["pole_color"])
	umbrella.add_child(_mesh("Pole", pole, wood, Vector3(0.0, float(u["height_m"]) * 0.5, 0.0)))


func _aim_beam(from_heli: Vector3, to_ground: Vector3) -> void:
	var along := from_heli - to_ground
	var length := along.length()
	if length < 0.01:
		beam.visible = false
		return
	var y := along / length
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	beam.transform = Transform3D(Basis(x, y * length, z), (from_heli + to_ground) * 0.5)


func _mesh(node_name: String, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	node.position = at
	return node


func _unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _glow(color: Color) -> StandardMaterial3D:
	var material := _unshaded(color)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _color3(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _color4(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
