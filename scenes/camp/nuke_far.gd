extends Node3D
## The distant view of the bomb (K6b-3): a small set of its own, far from the camp in the world and seen by a camera of its own: dark
## lowland with a few town lights, the mountain's silhouette behind it (a heightfield, so that its slopes take the light of the fireball
## from the side), the stars and horizon of the camp's own sky (the camp's star dome and sky colours are reused, not copied), and the
## bomb: a fireball and its halo, a shock front with its skirt of dust, a pale ring in the air, and the mushroom cloud.
##
## How the cloud is drawn: ONE volume. A box that holds it carries nuke_cloud.gdshader, which marches a ray through a density made of
## the cloud's shape bulged by three octaves of noise (arithmetic noise, nothing to load, nothing repeats) and carried round the rim by
## the vortex; it is lit from the side of the fireball and glows from inside while there is heat. No card or sprite is used, so nothing
## shows a flat edge, nothing pops (every number is a smooth function of the show's clock: nuke_plan.gd) and the edge is soft by
## construction. It runs on the compatibility renderer and the web (no depth or screen texture, no compute); its price is the
## steps a pixel marches (data: far.cloud.steps, capped by caps.cloud_steps) and only the pixels of the box pay it. Shell shaders
## (the shock skirt and the ring) and the fireball are the other three. Their clocks are set by apply(), never TIME: a pause freezes
## the lot. Data: camp.walk.threat.cutscene.shows.nuke.far.

const Plan := preload("res://scenes/camp/nuke_plan.gd")
const CloudShader := preload("res://scenes/camp/nuke_cloud.gdshader")
const FireShader := preload("res://scenes/camp/nuke_fire.gdshader")
const ShockShader := preload("res://scenes/camp/nuke_shock.gdshader")

var spec: Dictionary = {}
var host: Dictionary = {}
var origin := Vector3.ZERO
var camera: Camera3D
var light: OmniLight3D
var cloud_box: MeshInstance3D
var fireball: MeshInstance3D
var halo: MeshInstance3D
var skirt: MeshInstance3D
var ring: MeshInstance3D
var ground: MeshInstance3D
var mountain: MeshInstance3D
var towns: MultiMeshInstance3D
var stars: MeshInstance3D

var last_state: Dictionary = {}
var last_t := 0.0
var lights_now := 1.0
var shock_now := 0.0

var _cloud_mat: ShaderMaterial
var _fire_mat: ShaderMaterial
var _halo_mat: ShaderMaterial
var _skirt_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _town_mat: StandardMaterial3D
var _cam_basis := Basis.IDENTITY
var _cam_pos := Vector3.ZERO
var _town_color := Color.WHITE


## `spec_cfg` is the show's far block; `host_calls`: {sky: Callable() -> {stars: MeshInstance3D|null, horizon: Color}, caps: Dictionary}.
func setup(spec_cfg: Dictionary, host_calls: Dictionary, at: Vector3) -> void:
	name = "NukeFar"
	spec = spec_cfg
	host = host_calls
	origin = at
	position = at
	var cam: Dictionary = spec["camera"]
	_cam_pos = _vec3(cam["at"])
	_cam_basis = Basis.looking_at(_vec3(cam["look_at"]) - _cam_pos, Vector3.UP)
	camera = Camera3D.new()
	camera.name = "FarCamera"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = float(cam["fov"])
	camera.near = float(cam["near"])
	camera.far = float(cam["far"])
	camera.transform = Transform3D(_cam_basis, _cam_pos)
	add_child(camera)
	_build_ground()
	_build_mountain()
	_build_towns()
	_build_stars()
	_build_bomb()
	apply(0.0, Vector2.ZERO, 1.0)


## This camera is the picture from now on.
func begin() -> void:
	camera.make_current()


## Everything the view shows `t` seconds into it. `shake_deg` the camera's shake now, `lights` the town lights' level (0..1).
func apply(t: float, shake_deg: Vector2, lights: float) -> void:
	last_t = t
	lights_now = lights
	var seconds := float(spec["seconds"])
	var cloud_cfg: Dictionary = spec["cloud"]
	var st := Plan.cloud(t / maxf(seconds, 0.001), cloud_cfg)
	last_state = st
	camera.transform = Transform3D(_cam_basis * Basis.from_euler(Vector3(deg_to_rad(shake_deg.x), deg_to_rad(shake_deg.y), 0.0)), _cam_pos)
	var sky: Dictionary = host["sky"].call()
	var horizon: Color = sky.get("horizon", Color(0.05, 0.04, 0.08))
	_apply_light(st)
	_apply_cloud(st, cloud_cfg, horizon)
	_apply_fire(st, t)
	_apply_shock(t)
	_town_mat.albedo_color = Color(_town_color.r * lights, _town_color.g * lights, _town_color.b * lights, 1.0)
	towns.visible = lights > 0.002


## Gives the camera back (the camp's) and frees the whole set.
func release() -> void:
	if host.has("restore_camera"):
		host["restore_camera"].call()
	queue_free()


## The cloud's height and width now (m).
func cloud_extent() -> Vector2:
	return Vector2(float(last_state.get("extent_h", 0.0)), float(last_state.get("extent_w", 0.0)))


## Every node of the set (the caps hold: it does not grow).
func node_count() -> int:
	return _count(self)


func _count(node: Node) -> int:
	var n := 1
	for child in node.get_children():
		n += _count(child)
	return n


# ---- Building ----

func _build_ground() -> void:
	var cfg: Dictionary = spec["ground"]
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(cfg["size_m"]), float(cfg["size_m"]))
	ground = MeshInstance3D.new()
	ground.name = "Lowland"
	ground.mesh = plane
	ground.material_override = _lit(_color3(cfg["color"]))
	add_child(ground)


func _build_mountain() -> void:
	var m: Dictionary = spec["mountain"]
	var half := float(m["half_width_m"])
	var peak := float(m["peak_m"])
	var z_front := float(m["z_front_m"])
	var z_back := float(m["z_back_m"])
	var nx := int(m["nx"])
	var nz := int(m["nz"])
	var heights := PackedFloat32Array()
	var points := PackedVector3Array()
	for iz in nz + 1:
		var v := float(iz) / float(nz)
		var z := lerpf(z_front, z_back, v)
		for ix in nx + 1:
			var u := float(ix) / float(nx)
			var x := lerpf(-half, half, u)
			var shape := pow(maxf(1.0 - pow(absf(x) / half, 1.5), 0.0), 1.7)
			var across := 1.0 - pow(absf(v * 2.0 - 1.0), 1.6)
			var bumps := 1.0 + 0.05 * sin(x * 0.0016) + 0.04 * sin(x * 0.0041 + 1.3) + 0.05 * sin(z * 0.002 + x * 0.0011)
			var y := peak * shape * across * bumps
			heights.append(y)
			points.append(Vector3(x, y, z))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for iz in nz + 1:
		for ix in nx + 1:
			var i := iz * (nx + 1) + ix
			var xl := points[maxi(ix - 1, 0) + iz * (nx + 1)]
			var xr := points[mini(ix + 1, nx) + iz * (nx + 1)]
			var zl := points[ix + maxi(iz - 1, 0) * (nx + 1)]
			var zr := points[ix + mini(iz + 1, nz) * (nx + 1)]
			var normal := (zr - zl).cross(xr - xl)
			if normal.y < 0.0:
				normal = -normal
			vertices.append(points[i])
			normals.append(normal.normalized())
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var d := a + nx + 1
			var c := d + 1
			indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mountain = MeshInstance3D.new()
	mountain.name = "Silhouette"
	mountain.mesh = mesh
	var material := _lit(_color3(m["color"]))
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mountain.material_override = material
	add_child(mountain)


func _build_towns() -> void:
	var cfg: Dictionary = spec["towns"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])
	var count := mini(int(cfg["count"]), int(host["caps"]["town_lights"]))
	var clusters: Array[Vector3] = []
	var area_x: Array = cfg["area_x_m"]
	var area_z: Array = cfg["area_z_m"]
	for i in int(cfg["clusters"]):
		clusters.append(Vector3(rng.randf_range(float(area_x[0]), float(area_x[1])), 0.0, rng.randf_range(float(area_z[0]), float(area_z[1]))))
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 6
	sphere.rings = 3
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = sphere
	multi.instance_count = count
	var size: Array = cfg["size_m"]
	for i in count:
		var centre := clusters[i % clusters.size()]
		var at := centre + Vector3(rng.randfn(0.0, float(cfg["spread_m"])), 0.0, rng.randfn(0.0, float(cfg["spread_m"])))
		var s := rng.randf_range(float(size[0]), float(size[1]))
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), Vector3(at.x, s * 0.5, at.z)))
	_town_color = _color3(cfg["color"])
	_town_mat = StandardMaterial3D.new()
	_town_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_town_mat.albedo_color = _town_color
	towns = MultiMeshInstance3D.new()
	towns.name = "TownLights"
	towns.multimesh = multi
	towns.material_override = _town_mat
	add_child(towns)


## The camp's own stars (the same mesh and material: they follow the sky clock), moved to this camera and made as big as the far
## sky needs.
func _build_stars() -> void:
	var sky: Dictionary = host["sky"].call()
	var source: Variant = sky.get("stars", null)
	if source == null or not (source is MeshInstance3D):
		return
	stars = MeshInstance3D.new()
	stars.name = "Stars"
	stars.mesh = (source as MeshInstance3D).mesh
	stars.material_override = (source as MeshInstance3D).material_override
	stars.position = _cam_pos
	var s := float(spec["stars"]["scale"])
	stars.scale = Vector3(s, s, s)
	add_child(stars)


func _build_bomb() -> void:
	var cloud_cfg: Dictionary = spec["cloud"]
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	cloud_box = MeshInstance3D.new()
	cloud_box.name = "Cloud"
	cloud_box.mesh = box
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = CloudShader
	_cloud_mat.render_priority = 0
	_cloud_mat.set_shader_parameter("u_steps", mini(int(cloud_cfg["steps"]), int(host["caps"]["cloud_steps"])))
	_cloud_mat.set_shader_parameter("u_origin", origin)
	_cloud_mat.set_shader_parameter("u_dust", _color3(cloud_cfg["dust"]))
	_cloud_mat.set_shader_parameter("u_glow", float(cloud_cfg["glow"]))
	_cloud_mat.set_shader_parameter("u_light_reach", float(cloud_cfg["light_reach_m"]))
	cloud_box.material_override = _cloud_mat
	cloud_box.extra_cull_margin = 2000.0
	add_child(cloud_box)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	fireball = MeshInstance3D.new()
	fireball.name = "Fireball"
	fireball.mesh = ball
	_fire_mat = ShaderMaterial.new()
	_fire_mat.shader = FireShader
	_fire_mat.render_priority = 1
	_fire_mat.set_shader_parameter("u_origin", origin)
	fireball.material_override = _fire_mat
	add_child(fireball)
	halo = MeshInstance3D.new()
	halo.name = "Halo"
	halo.mesh = ball
	_halo_mat = ShaderMaterial.new()
	_halo_mat.shader = FireShader
	_halo_mat.render_priority = 2
	_halo_mat.set_shader_parameter("u_halo", 1.0)
	_halo_mat.set_shader_parameter("u_origin", origin)
	halo.material_override = _halo_mat
	add_child(halo)
	var wall := CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 1.0
	wall.radial_segments = 96
	wall.rings = 1
	wall.cap_top = false
	wall.cap_bottom = false
	skirt = MeshInstance3D.new()
	skirt.name = "ShockSkirt"
	skirt.mesh = wall
	_skirt_mat = ShaderMaterial.new()
	_skirt_mat.shader = ShockShader
	_skirt_mat.render_priority = -1
	_skirt_mat.set_shader_parameter("u_origin", origin)
	skirt.material_override = _skirt_mat
	skirt.extra_cull_margin = 5000.0
	add_child(skirt)
	ring = MeshInstance3D.new()
	ring.name = "PaleRing"
	ring.mesh = wall
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = ShockShader
	_ring_mat.render_priority = -2
	_ring_mat.set_shader_parameter("u_origin", origin)
	_ring_mat.set_shader_parameter("u_band", 1.0)
	ring.material_override = _ring_mat
	ring.extra_cull_margin = 5000.0
	add_child(ring)
	light = OmniLight3D.new()
	light.name = "FireLight"
	light.omni_range = float(spec["light"]["range_m"])
	light.omni_attenuation = float(spec["light"]["attenuation"])
	light.shadow_enabled = false
	add_child(light)


# ---- Putting it where the clock says ----

func _apply_light(st: Dictionary) -> void:
	var cfg: Dictionary = spec["light"]
	var fade := float(st["light"])
	light.light_energy = float(cfg["energy"]) * fade
	light.light_color = _color3(cfg["hot"]).lerp(_color3(cfg["cool"]), 1.0 - fade)
	light.position = Vector3(0.0, maxf(float(cfg["min_y_m"]), float(st["head_y"]) * float(cfg["y_share"])), 0.0)
	light.visible = fade > 0.001


func _apply_cloud(st: Dictionary, cfg: Dictionary, horizon: Color) -> void:
	var head_r := float(st["head_r"])
	var edge := maxf(head_r * float(cfg["edge_k"]), 20.0)
	var bulge := head_r * float(cfg["bulge_k"])
	var half_w := float(st["extent_w"]) * 0.5 + absf(float(st["shear"])) + bulge
	var top := float(st["extent_h"]) + bulge
	var box_min := origin + Vector3(-half_w, -60.0, -half_w)
	var box_max := origin + Vector3(half_w, top, half_w)
	cloud_box.scale = box_max - box_min
	cloud_box.position = (box_min + box_max) * 0.5 - origin
	var m := _cloud_mat
	m.set_shader_parameter("u_box_min", box_min)
	m.set_shader_parameter("u_box_max", box_max)
	for key in ["head_y", "head_r", "cap_u", "stem_u", "stem_top", "stem_r", "collar_u", "collar_y", "collar_r", "base_r", "base_h", "shear", "heat"]:
		m.set_shader_parameter("u_" + key, float(st[key]))
	m.set_shader_parameter("u_roll", float(st["roll"]))
	m.set_shader_parameter("u_lit", float(st["light"]))
	m.set_shader_parameter("u_edge", edge)
	m.set_shader_parameter("u_bulge", bulge)
	m.set_shader_parameter("u_noise_freq", 1.0 / maxf(head_r * float(cfg["noise_k"]), 1.0))
	m.set_shader_parameter("u_sigma", float(cfg["sigma_k"]) / edge)
	var fade := float(st["light"])
	var lc: Dictionary = spec["light"]
	m.set_shader_parameter("u_light_pos", origin + Vector3(0.0, maxf(float(lc["min_y_m"]), float(st["head_y"]) * float(lc["y_share"])), 0.0))
	var light_col := _color3(lc["hot"]).lerp(_color3(lc["cool"]), 1.0 - fade)
	m.set_shader_parameter("u_light_col", Vector3(light_col.r, light_col.g, light_col.b) * float(cfg["light_gain"]))
	m.set_shader_parameter("u_ambient", Vector3(horizon.r, horizon.g, horizon.b) * float(cfg["ambient_k"]) + Vector3(0.02, 0.02, 0.03))


func _apply_fire(st: Dictionary, t: float) -> void:
	var cfg: Dictionary = spec["fireball"]
	var r := maxf(float(st["fb_r"]), 1.0)
	fireball.position = Vector3(0.0, float(st["head_y"]), 0.0)
	fireball.scale = Vector3(r, r, r)
	fireball.visible = float(st["fb_alpha"]) > 0.003
	_fire_mat.set_shader_parameter("u_clock", t)
	_fire_mat.set_shader_parameter("u_heat", float(st["heat"]) + float(cfg["heat_bonus"]))
	_fire_mat.set_shader_parameter("u_alpha", float(st["fb_alpha"]))
	_fire_mat.set_shader_parameter("u_noise_scale", 1.0 / maxf(float(st["head_r"]) * 0.5, 1.0))
	var hr := maxf(float(st["head_r"]) * float(cfg["halo_k"]), 1.0)
	halo.position = fireball.position
	halo.scale = Vector3(hr, hr, hr)
	halo.visible = float(st["glow_alpha"]) > 0.003
	_halo_mat.set_shader_parameter("u_heat", float(st["heat"]) + float(cfg["heat_bonus"]))
	_halo_mat.set_shader_parameter("u_alpha", float(st["glow_alpha"]) * float(cfg["halo_alpha"]))


func _apply_shock(t: float) -> void:
	var s: Dictionary = spec["shock"]
	var boom_at := float(spec["boom_at_s"])
	var r := Plan.shock_r(t, float(s["reach_m"]), boom_at)
	shock_now = r
	var h := float(s["skirt_h0_m"]) + float(s["skirt_hk"]) * r
	var passed := 1.0 - smoothstep(boom_at - float(s["fade_before_s"]), boom_at + float(s["fade_after_s"]), t)
	var lit := float(last_state["light"])
	skirt.scale = Vector3(maxf(r, 1.0), h, maxf(r, 1.0))
	skirt.position = Vector3(0.0, h * 0.5, 0.0)
	var a := float(s["skirt_alpha"]) * passed * smoothstep(0.0, 0.2, t)
	skirt.visible = a > 0.003
	_skirt_mat.set_shader_parameter("u_clock", t)
	_skirt_mat.set_shader_parameter("u_alpha", a)
	_skirt_mat.set_shader_parameter("u_fall", float(s["skirt_fall"]))
	_skirt_mat.set_shader_parameter("u_noise_len", float(s["noise_len_m"]))
	var warm := _color3(s["skirt_hot"]).lerp(_color3(s["skirt_cool"]), 1.0 - lit)
	_skirt_mat.set_shader_parameter("u_color", Vector3(warm.r, warm.g, warm.b))
	var ra := Plan.ring_alpha(t, float(s["ring_s"])) * float(s["ring_alpha"])
	var rr := maxf(r * float(s["ring_scale"]), 1.0)
	ring.scale = Vector3(rr, float(s["ring_h_m"]), rr)
	ring.position = Vector3(0.0, float(s["ring_y_m"]), 0.0)
	ring.visible = ra > 0.003
	_ring_mat.set_shader_parameter("u_clock", t)
	_ring_mat.set_shader_parameter("u_alpha", ra)
	_ring_mat.set_shader_parameter("u_noise_len", float(s["noise_len_m"]))
	var pale := _color3(s["ring_color"])
	_ring_mat.set_shader_parameter("u_color", Vector3(pale.r, pale.g, pale.b))


func _lit(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


static func _color3(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
