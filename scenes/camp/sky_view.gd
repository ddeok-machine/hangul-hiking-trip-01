extends Node3D
## The camp's sky art (K2b), placeholder: a dome of stars and, far behind the fire spot, the
## silhouette of the mountain with a dull orange glow at its summit and smoke rising from it. It
## shows only to the perspective sitting camera (the top-down view never looks that far). apply()
## sets what the sky clock says (the stars' opacity, the glow, the silhouette's colour). Data:
## camp.walk.sky.

var cfg: Dictionary = {}
var stars: MeshInstance3D
var mountain: MeshInstance3D
var glow: MeshInstance3D
var halo: MeshInstance3D
var smoke: CPUParticles3D

var _star_material: StandardMaterial3D
var _mountain_material: StandardMaterial3D
var _glow_material: StandardMaterial3D
var _halo_material: StandardMaterial3D
var _glow_cfg: Dictionary = {}


## `sky` is camp.walk.sky; `centre` the ground point the fire is at (over x, y = 0, z).
func setup(sky: Dictionary, centre: Vector3) -> void:
	name = "SkyView"
	cfg = sky
	position = centre
	_build_stars(sky["stars"])
	_build_mountain(sky["mountain"])


func _build_stars(star_cfg: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var radius := float(star_cfg["radius_m"])
	var sizes: Array = star_cfg["size_m"]
	for i in int(star_cfg["count"]):
		var azimuth := deg_to_rad(rng.randf_range(-float(star_cfg["spread_deg"]), float(star_cfg["spread_deg"])))
		var elevation := deg_to_rad(lerpf(float(star_cfg["min_elevation_deg"]), float(star_cfg["max_elevation_deg"]), pow(rng.randf(), 0.8)))
		var direction := Vector3(sin(azimuth) * cos(elevation), sin(elevation), -cos(azimuth) * cos(elevation))
		var at := direction * radius
		var across := direction.cross(Vector3.UP).normalized()
		var up := across.cross(direction).normalized()
		var size := rng.randf_range(float(sizes[0]), float(sizes[1]))
		var brightness := rng.randf_range(0.45, 1.0)
		vertices.append(at + up * size)
		vertices.append(at - up * size * 0.5 + across * size * 0.87)
		vertices.append(at - up * size * 0.5 - across * size * 0.87)
		for corner in 3:
			colors.append(Color(1.0, 1.0, 1.0, brightness))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_star_material = StandardMaterial3D.new()
	_star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_star_material.vertex_color_use_as_albedo = true
	var c: Array = star_cfg["color"]
	_star_material.albedo_color = Color(float(c[0]), float(c[1]), float(c[2]), 0.0)
	stars = MeshInstance3D.new()
	stars.name = "Stars"
	stars.mesh = mesh
	stars.material_override = _star_material
	stars.visible = false
	add_child(stars)


func _build_mountain(m: Dictionary) -> void:
	var half := float(m["half_width_m"])
	var peak := float(m["peak_m"])
	var base := float(m["base_m"])
	var segments := int(m["segments"])
	var vertices := PackedVector3Array()
	var tops: Array[Vector3] = []
	for i in segments + 1:
		var x := lerpf(-half, half, float(i) / float(segments))
		var shape := pow(maxf(1.0 - pow(absf(x) / half, 1.5), 0.0), 1.7)
		var bumps := 1.0 + 0.04 * sin(x * 0.21) + 0.03 * sin(x * 0.53 + 1.3)
		tops.append(Vector3(x, peak * shape * bumps, 0.0))
	for i in segments:
		var a := tops[i]
		var b := tops[i + 1]
		var a_base := Vector3(a.x, base, 0.0)
		var b_base := Vector3(b.x, base, 0.0)
		vertices.append_array(PackedVector3Array([a, b, a_base, b, b_base, a_base]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mountain_material = StandardMaterial3D.new()
	_mountain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mountain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mountain = MeshInstance3D.new()
	mountain.name = "Mountain"
	mountain.mesh = mesh
	mountain.material_override = _mountain_material
	mountain.position = Vector3(0.0, 0.0, -float(m["distance_m"]))
	mountain.visible = false
	add_child(mountain)
	var summit := Vector3(0.0, tops[int(segments * 0.5)].y, 0.0)
	_glow_cfg = m["glow"]
	var glow_color: Array = _glow_cfg["color"]
	_glow_material = _glow_mat(Color(float(glow_color[0]), float(glow_color[1]), float(glow_color[2]), 0.0))
	_halo_material = _glow_mat(Color(float(glow_color[0]), float(glow_color[1]), float(glow_color[2]), 0.0))
	glow = _sphere(float(_glow_cfg["radius_m"]), _glow_material)
	glow.name = "SummitGlow"
	glow.position = summit + Vector3(0.0, float(_glow_cfg["lift_m"]), 1.0)
	mountain.add_child(glow)
	halo = _sphere(float(_glow_cfg["radius_m"]) * float(_glow_cfg["halo_scale"]), _halo_material)
	halo.name = "SummitHalo"
	halo.position = glow.position + Vector3(0.0, 0.0, 0.5)
	mountain.add_child(halo)
	var smoke_cfg: Dictionary = m["smoke"]
	smoke = CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = int(smoke_cfg["amount"])
	smoke.lifetime = float(smoke_cfg["lifetime_s"])
	smoke.direction = Vector3(0.25, 1.0, 0.0)
	smoke.spread = 14.0
	smoke.initial_velocity_min = float(smoke_cfg["rise_mps"]) * 0.7
	smoke.initial_velocity_max = float(smoke_cfg["rise_mps"])
	smoke.gravity = Vector3(float(smoke_cfg["drift_mps"]) * 0.05, 0.0, 0.0)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = float(smoke_cfg["radius_m"])
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.6
	var puff := SphereMesh.new()
	puff.radius = float(smoke_cfg["radius_m"])
	puff.height = puff.radius * 2.0
	var puff_material := StandardMaterial3D.new()
	puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_material.vertex_color_use_as_albedo = true
	puff.material = puff_material
	smoke.mesh = puff
	var tint: Array = smoke_cfg["color"]
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(float(tint[0]), float(tint[1]), float(tint[2]), 0.0), Color(float(tint[0]), float(tint[1]), float(tint[2]), float(tint[3])), Color(float(tint[0]), float(tint[1]), float(tint[2]), 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	smoke.color_ramp = ramp
	smoke.position = summit
	smoke.emitting = false
	mountain.add_child(smoke)


func _glow_mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material


func _sphere(radius: float, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node


## Shows the sky art (the sitting camera is up) or hides it (the top-down view).
func set_shown(shown: bool) -> void:
	stars.visible = shown
	mountain.visible = shown
	smoke.emitting = shown


## What the sky clock says: state() of the SkyClock (stars, glow, mountain).
func apply(state: Dictionary) -> void:
	var star := _star_material.albedo_color
	star.a = float(state["stars"])
	_star_material.albedo_color = star
	_mountain_material.albedo_color = state["mountain"]
	var amount := float(state["glow"])
	var glow_color := _glow_material.albedo_color
	glow_color.a = amount * float(_glow_cfg["alpha"])
	_glow_material.albedo_color = glow_color
	var halo_color := _halo_material.albedo_color
	halo_color.a = amount * float(_glow_cfg["halo_alpha"])
	_halo_material.albedo_color = halo_color


func star_opacity() -> float:
	return _star_material.albedo_color.a


func glow_opacity() -> float:
	return _glow_material.albedo_color.a
