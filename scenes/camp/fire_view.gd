extends Node3D
## The camp fire's placeholder look (K2b), at the fire spot (y = 0): the "Fuel 2/4" counter over the
## ring, a stick laid on the stones for every fuel item put on, and once lit the flames (cones round
## the pot), sparks and a flickering light. advance() runs the flicker by hand (the scene's step), so
## nothing here depends on the frame rate and a paused scene holds still. Data: camp.walk.fire and
## camp.walk.fuel.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var fire_cfg: Dictionary = {}
var fuel_cfg: Dictionary = {}
var counter: Label3D
var light: OmniLight3D
var sparks: CPUParticles3D
var flames: Array[MeshInstance3D] = []
var sticks: Array[MeshInstance3D] = []
var burning := false

var _t := 0.0
var _logs := Node3D.new()


func setup(fire: Dictionary, fuel: Dictionary) -> void:
	name = "FireView"
	fire_cfg = fire
	fuel_cfg = fuel
	add_child(_logs)
	var look: Dictionary = fuel["counter"]
	counter = Label3D.new()
	counter.name = "Counter"
	counter.font = FONT
	counter.font_size = int(look["font_size"])
	counter.pixel_size = float(look["pixel_size"])
	counter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	counter.shaded = false
	counter.no_depth_test = true
	counter.outline_size = 12
	counter.outline_modulate = Color(0.08, 0.06, 0.1)
	counter.modulate = _color(look["color"])
	counter.position.y = float(look["height_m"])
	add_child(counter)
	set_counter(0, int(fuel["needed"]))


## The counter's text: "Fuel 2/4".
func set_counter(have: int, need: int) -> void:
	counter.text = String(fuel_cfg["counter"]["text"]).replace("{have}", str(have)).replace("{need}", str(need))


## A stick (a branch laid on the stones) of `color`; it is a log once the fire burns.
func add_stick(color: Color) -> MeshInstance3D:
	var cfg: Dictionary = fuel_cfg["stick"]
	var mesh := CylinderMesh.new()
	mesh.top_radius = float(cfg["radius_m"])
	mesh.bottom_radius = float(cfg["radius_m"])
	mesh.height = float(cfg["length_m"])
	var material := StandardMaterial3D.new()
	material.albedo_color = burning_color() if burning else color
	material.roughness = 1.0
	var stick := MeshInstance3D.new()
	stick.name = "Stick%d" % sticks.size()
	stick.mesh = mesh
	stick.material_override = material
	stick.rotation = Vector3(0.0, deg_to_rad(float(cfg["yaw_step_deg"]) * sticks.size()), PI / 2.0)
	stick.position = Vector3(0.0, float(cfg["lift_m"]) + float(cfg["radius_m"]) * 2.0 * float(sticks.size() % 3), 0.0)
	_logs.add_child(stick)
	sticks.append(stick)
	return stick


func burning_color() -> Color:
	var c: Array = fire_cfg["log_color"]
	return Color(float(c[0]), float(c[1]), float(c[2]))


## Lights it: the sticks darken to logs, the flames, sparks and light come on, the counter goes.
func ignite() -> void:
	if burning:
		return
	burning = true
	counter.visible = false
	for stick in sticks:
		(stick.material_override as StandardMaterial3D).albedo_color = burning_color()
	var flame_cfg: Dictionary = fire_cfg["flames"]
	var count := int(flame_cfg["count"])
	for i in count:
		var angle := TAU * float(i) / float(count)
		var outer := _cone(float(flame_cfg["radius_m"]), float(flame_cfg["height_m"]), _color(flame_cfg["outer_color"]))
		outer.name = "Flame%d" % i
		outer.position = Vector3(cos(angle), 0.0, sin(angle)) * float(flame_cfg["ring_m"])
		add_child(outer)
		flames.append(outer)
		var inner := _cone(float(flame_cfg["radius_m"]) * 0.55, float(flame_cfg["height_m"]) * 0.7, _color(flame_cfg["inner_color"]))
		inner.name = "Inner"
		outer.add_child(inner)
	var light_cfg: Dictionary = fire_cfg["light"]
	light = OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = _color(light_cfg["color"])
	light.light_energy = float(light_cfg["energy"])
	light.omni_range = float(light_cfg["range_m"])
	light.position.y = float(light_cfg["height_m"])
	light.shadow_enabled = false
	add_child(light)
	var spark_cfg: Dictionary = fire_cfg["sparks"]
	sparks = CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = int(spark_cfg["amount"])
	sparks.lifetime = float(spark_cfg["lifetime_s"])
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.initial_velocity_min = float(spark_cfg["rise_m"]) * 0.6
	sparks.initial_velocity_max = float(spark_cfg["rise_m"])
	sparks.gravity = Vector3.ZERO
	var bead := SphereMesh.new()
	bead.radius = float(spark_cfg["radius_m"])
	bead.height = bead.radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = _color(spark_cfg["color"])
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bead.material = material
	sparks.mesh = bead
	sparks.position.y = 0.3
	sparks.emitting = true
	add_child(sparks)
	advance(0.0)


## Runs the flicker by `delta` seconds.
func advance(delta: float) -> void:
	_t += delta
	if not burning:
		return
	var flame_cfg: Dictionary = fire_cfg["flames"]
	var wobble := float(flame_cfg["flicker"])
	for i in flames.size():
		var phase := _t * float(flame_cfg["flicker_hz"]) * TAU + float(i) * 1.7
		var scale_y := 1.0 + wobble * (0.6 * sin(phase) + 0.4 * sin(phase * 2.3 + 1.1))
		flames[i].scale = Vector3(1.0 - 0.3 * wobble * sin(phase * 1.3), scale_y, 1.0 - 0.3 * wobble * sin(phase * 1.3))
		flames[i].position.y = float(flame_cfg["height_m"]) * 0.5 * scale_y
	light.light_energy = light_energy()


## The light's energy now: its base, flickering.
func light_energy() -> float:
	var cfg: Dictionary = fire_cfg["light"]
	var phase := _t * float(cfg["flicker_hz"]) * TAU
	return float(cfg["energy"]) * (1.0 + float(cfg["flicker"]) * (0.55 * sin(phase) + 0.3 * sin(phase * 2.7 + 0.8) + 0.15 * sin(phase * 5.1 + 2.0)))


static func _cone(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node


static func _color(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))
