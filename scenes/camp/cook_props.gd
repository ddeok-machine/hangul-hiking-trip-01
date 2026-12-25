extends Node3D
## The placeholder props of cooking, round the fire (this node sits at the fire): a glow and steam on
## the pot, a flat hot rock, a ring of stones with a water hollow and a skewer in the coals. Only the
## one in use is active (shown); the pot itself is the camp's, this is its glow. Every place, size and
## colour comes from the camp's `cook.props` block.

var active := ""  ## pot, hot_rock, stones, coals or ""
var groups: Dictionary = {}  ## id -> Node3D

var _cfg: Dictionary
var _steam: CPUParticles3D


func setup(props: Dictionary) -> void:
	_cfg = props
	name = "CookProps"
	groups["pot"] = _build_pot(props["pot_glow"])
	groups["hot_rock"] = _build_rock(props["hot_rock"])
	groups["stones"] = _build_stones(props["stones"])
	groups["coals"] = _build_coals(props["coals"])
	for id in groups:
		add_child(groups[id])
		(groups[id] as Node3D).visible = false


## Shows `id` only ("" shows none).
func set_active(id: String) -> void:
	active = id if groups.has(id) else ""
	for key in groups:
		(groups[key] as Node3D).visible = key == active
	if _steam != null:
		_steam.emitting = active == "pot"


## The ids that are shown now.
func shown() -> Array:
	var out: Array = []
	for key in groups:
		if (groups[key] as Node3D).visible:
			out.append(key)
	return out


func _build_pot(cfg: Dictionary) -> Node3D:
	var group := Node3D.new()
	group.name = "PotGlow"
	var disc := CylinderMesh.new()
	disc.top_radius = float(cfg["radius"])
	disc.bottom_radius = float(cfg["radius"])
	disc.height = 0.02
	group.add_child(_mesh(disc, Color(0.3, 0.2, 0.15), _color(cfg["color"]), Vector3(0.0, 0.03, 0.0)))
	_steam = CPUParticles3D.new()
	_steam.name = "Steam"
	var puff := SphereMesh.new()
	puff.radius = 0.06
	puff.height = 0.12
	var puff_material := StandardMaterial3D.new()
	puff_material.albedo_color = Color(0.92, 0.92, 0.95, 0.5)
	puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = puff_material
	_steam.mesh = puff
	_steam.amount = 8
	_steam.lifetime = 1.4
	_steam.direction = Vector3.UP
	_steam.spread = 12.0
	_steam.initial_velocity_min = 0.4
	_steam.initial_velocity_max = 0.7
	_steam.gravity = Vector3.ZERO
	_steam.position = Vector3(0.0, 0.7, 0.0)
	_steam.emitting = false
	group.add_child(_steam)
	return group


func _build_rock(cfg: Dictionary) -> Node3D:
	var group := Node3D.new()
	group.name = "HotRock"
	var at: Array = cfg["at"]
	group.position = Vector3(float(at[0]), 0.0, float(at[1]))
	var size: Array = cfg["size"]
	var slab := BoxMesh.new()
	slab.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	group.add_child(_mesh(slab, _color(cfg["color"]), Color.BLACK, Vector3(0.0, float(size[1]) * 0.5, 0.0)))
	var top := BoxMesh.new()
	top.size = Vector3(float(size[0]) * 0.9, 0.02, float(size[2]) * 0.9)
	group.add_child(_mesh(top, _color(cfg["glow"]), _color(cfg["glow"]), Vector3(0.0, float(size[1]) + 0.01, 0.0)))
	return group


func _build_stones(cfg: Dictionary) -> Node3D:
	var group := Node3D.new()
	group.name = "Stones"
	var at: Array = cfg["at"]
	group.position = Vector3(float(at[0]), 0.0, float(at[1]))
	var hollow := CylinderMesh.new()
	hollow.top_radius = float(cfg["hollow_radius"])
	hollow.bottom_radius = float(cfg["hollow_radius"])
	hollow.height = 0.04
	group.add_child(_mesh(hollow, _color(cfg["water"]), Color.BLACK, Vector3(0.0, 0.03, 0.0)))
	for i in 3:
		var stone := SphereMesh.new()
		stone.radius = float(cfg["stone_radius"])
		stone.height = 2.0 * float(cfg["stone_radius"])
		var angle := TAU * float(i) / 3.0
		group.add_child(_mesh(stone, _color(cfg["stone"]), _color(cfg["glow"]) * 0.5, Vector3(cos(angle), 0.0, sin(angle)) * float(cfg["hollow_radius"]) * 0.55 + Vector3(0.0, 0.1, 0.0)))
	return group


func _build_coals(cfg: Dictionary) -> Node3D:
	var group := Node3D.new()
	group.name = "Coals"
	var at: Array = cfg["at"]
	group.position = Vector3(float(at[0]), 0.0, float(at[1]))
	var bed := CylinderMesh.new()
	bed.top_radius = float(cfg["radius"])
	bed.bottom_radius = float(cfg["radius"])
	bed.height = 0.06
	group.add_child(_mesh(bed, _color(cfg["coal"]), Color.BLACK, Vector3(0.0, 0.03, 0.0)))
	for i in 5:
		var ember := BoxMesh.new()
		ember.size = Vector3(0.08, 0.05, 0.08)
		var angle := TAU * float(i) / 5.0
		group.add_child(_mesh(ember, _color(cfg["glow"]), _color(cfg["glow"]), Vector3(cos(angle), 0.0, sin(angle)) * float(cfg["radius"]) * 0.5 + Vector3(0.0, 0.07, 0.0)))
	var skewer := CylinderMesh.new()
	skewer.top_radius = 0.012
	skewer.bottom_radius = 0.012
	skewer.height = 0.9
	var stick := _mesh(skewer, _color(cfg["skewer"]), Color.BLACK, Vector3(0.0, 0.2, 0.0))
	stick.rotation = Vector3(0.0, 0.0, deg_to_rad(70.0))
	group.add_child(stick)
	return group


func _mesh(mesh: Mesh, color: Color, glow: Color, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
		material.emission_energy_multiplier = 0.9
	instance.material_override = material
	instance.position = at
	return instance


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
