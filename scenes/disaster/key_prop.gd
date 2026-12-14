extends Node3D
## The hotel key lying on the rim's rock (D5; data: disaster.scene.win.key): a placeholder gold ring
## and shaft that turns and pulses its glow. `advance()` moves it; the scene frees it when it is taken.

var cfg: Dictionary = {}
var material: StandardMaterial3D
var energy := 0.0  ## the glow now
var _t := 0.0


func setup(key_config: Dictionary) -> void:
	name = "HotelKey"
	cfg = key_config
	var c: Array = cfg["color"]
	var color := Color(float(c[0]), float(c[1]), float(c[2]))
	material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	var ring_mesh := TorusMesh.new()
	ring_mesh.outer_radius = float(cfg["ring_radius_m"])
	ring_mesh.inner_radius = float(cfg["ring_radius_m"]) * 0.55
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = ring_mesh
	ring.material_override = material
	add_child(ring)
	var size: Array = cfg["shaft"]
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	var shaft := MeshInstance3D.new()
	shaft.name = "Shaft"
	shaft.mesh = shaft_mesh
	shaft.material_override = material
	shaft.position = Vector3(float(size[0]) * 0.5 + float(cfg["ring_radius_m"]) * 0.8, 0.0, 0.0)
	add_child(shaft)
	advance(0.0)


func advance(delta: float) -> void:
	_t += delta
	var pulse := 0.5 + 0.5 * sin(_t * float(cfg["glint_hz"]) * TAU)
	energy = lerpf(float(cfg["energy_low"]), float(cfg["energy_high"]), pulse)
	material.emission_energy_multiplier = energy
	rotation_degrees.y = float(cfg["spin_deg_s"]) * _t
