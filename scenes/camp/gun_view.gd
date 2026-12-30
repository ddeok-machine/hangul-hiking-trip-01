extends Node3D
## The door gun (K6b-2), placeholder art. A helicopter swings side-on into the upper picture; in its open door a helmeted gunner
## stands behind a pintle-mounted belt-fed gun (two spade grips, a belt hanging from an ammo box). It fires the script
## gun_plan.gd worked out: a flash, a kick, a brass case and a link falling, a tracer every fifth round, dirt, chips, sparks,
## embers or blood where it lands; the travelers it hits jerk, lose their parts one by one, and fall; the bodies on the ground
## bounce and slide, bleed and spatter. It only shows: nothing here touches GameState, and a restart brings it all back.
## Everything that flies is pooled (data: ...shows.gun.caps) so it runs on the compatibility renderer and the web.
##
## `host` (camp.gd): {ids, travelers: id -> Node3D, views: id -> BodyView, seats: id -> Vector2, part_pieces: Dictionary,
## nests: part -> [parts], lying: Callable(id) -> bool, pot: Callable() -> Vector3, visitor: Callable() -> Variant (Vector2 or
## null), pose: Callable(pos: Vector3, yaw: float), rumble: Callable(strength, ms)}.

const GunPlan := preload("res://scenes/camp/gun_plan.gd")
const GunSound := preload("res://scenes/camp/gun_sound.gd")
const GunLens := preload("res://scenes/camp/gun_lens.gd")

var spec: Dictionary = {}
var host: Dictionary = {}
var fire := Vector2.ZERO
var plan: Dictionary = {}
var beat := ""
var firing := false  ## inside the fire beat, rounds are still to go
var halted := false
var fire_t := 0.0  ## seconds into the fire beat
var heli_pos := Vector3.ZERO
var heli_yaw := 0.0
var shot_log: Array[Dictionary] = []  ## {i, t, tracer, kind, at (clock), point}
var event_log: Array[Dictionary] = []  ## {t, id, kind, part, side, pieces}
var fall_log: Dictionary = {}  ## id -> seconds into the fire beat when the fall began
var flash_log: Array[float] = []  ## the fire time of every muzzle flash
var sound_log: Array[Dictionary] = []  ## {kind, t, c}: every sound started, with the fire time and the gun's own clock
var rumble_log: Array[float] = []
var shot_from_file := false  ## the shots are the data's file, not the made sound
var lens_layer: CanvasLayer
var lens  ## GunLens

var rig: Node3D
var aim: Node3D
var flash: Node3D
var gunner: Node3D
var arms: Array[MeshInstance3D] = []
var hangs: Array[MeshInstance3D] = []
var _ready_built := false
var _muzzle := Vector3.ZERO  ## the barrel's end, in the gun's own space
var _port := Vector3.ZERO
var _grips: Array[Vector3] = []
var _shoulders: Array[Vector3] = []
var _hang_base: Array[Vector3] = []

var _pools: Dictionary = {}  ## kind -> {nodes: Array[CPUParticles3D], next: int}
var _tracers: Array[Dictionary] = []  ## {node, a, b, t, dur, live}
var _cases: Array[Dictionary] = []
var _links: Array[Dictionary] = []
var _case_mm: MultiMesh
var _link_mm: MultiMesh
var _case_next := 0
var _link_next := 0
var _debris: Array[Dictionary] = []  ## {node, vel, spin, rest, live}
var _debris_next := 0
var _decals: Array[Dictionary] = []  ## {node, to, t, live}
var _decal_next := 0
var _decal_count := 0
var _sprays: Array[Dictionary] = []  ## {node, view, piece, left}
var _slides: Dictionary = {}  ## id -> {vel: Vector3, dist: float}
var _fallen: Dictionary = {}  ## id -> true once it fell in this show
var _snd: Dictionary = {}  ## kind -> AudioStreamPlayer
var _echo_q: Array[float] = []  ## the gun's clock (_clock) at which an echo goes
var _file_stream: AudioStream = null
var _rng := RandomNumberGenerator.new()  ## the picture's own dice (never the plan's)
var _clock := 0.0
var _beat_s := 0.0
var _next_shot := 0
var _flash_left := 0.0
var _kick := 0.0
var _shake := Vector2.ZERO
var _duck := 0.0
var _aim_goal := Vector3.ZERO
var _aim_cur := Vector3.ZERO
var _wander_phase := Vector3.ZERO
var _rumble_t := 0.0
var _smoke_left := 0.0
var _smoke_t := 0.0
var _landed_tinkles := 0
var _burst_on := false
var _hits_on_ground := 0
var _paused := false


## `spec_cfg` is camp.walk.threat.cutscene.shows.gun; `fire_at` the fire spot (x, z).
func setup(spec_cfg: Dictionary, fire_at: Vector2, host_calls: Dictionary) -> void:
	name = "GunView"
	spec = spec_cfg
	fire = fire_at
	host = host_calls
	_build_pools()
	_build_sound()
	lens_layer = CanvasLayer.new()
	lens_layer.name = "LensLayer"
	lens_layer.layer = int(spec["lens"]["layer"])
	add_child(lens_layer)
	lens = GunLens.new()
	lens_layer.add_child(lens)
	lens.setup(spec["lens"])
	_ready_built = true


## The rig goes on `heli` (the helicopter's node) and the script is worked out from what the bodies are now.
func begin(heli: Node3D, seed_value: int) -> void:
	clear()
	halted = false
	_rng.seed = seed_value ^ 0x5eed
	_wander_phase = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU)
	_build_rig(heli)
	var fire_cfg: Dictionary = spec["fire"]
	var targets: Array = []
	var part_pieces: Dictionary = host["part_pieces"]
	var paired := {}
	for part in part_pieces:
		paired[String(part)] = part_pieces[part] is Dictionary
	for id in host["ids"]:
		var view = host["views"][id]
		var node: Node3D = host["travelers"][id]
		var lying: bool = bool(host["lying"].call(id))
		var here := Vector2(node.global_position.x, node.global_position.z)
		if lying:
			var mid: Vector3 = view.piece("chest").global_position
			here = Vector2(mid.x, mid.z)
		var steps := GunPlan.steps_of(fire_cfg["part_order"], paired, func(part: String, side: String) -> bool: return _part_present(view, part, side))
		targets.append({"id": String(id), "lying": lying, "at": here, "steps": steps})
	var visitor: Variant = host["visitor"].call()
	var pot_at: Vector3 = host["pot"].call()
	var logs: Array = []
	for id in host["seats"]:
		logs.append(host["seats"][id])
	var pose_at: Array = spec["pose"]["at"]
	var around := {"has_visitor": visitor is Vector2, "visitor": visitor if visitor is Vector2 else Vector2.ZERO, "fire": fire,
		"pot": Vector2(pot_at.x, pot_at.z), "logs": logs, "from": fire + Vector2(float(pose_at[0]), float(pose_at[2]))}
	plan = GunPlan.build(fire_cfg, seed_value ^ int(spec["seed_salt"]), targets, around)


## True while a piece of `part` on `side` of the body `view` is still there.
func _part_present(view, part: String, side: String) -> bool:
	for piece in view.pieces_for(part, side):
		if view.piece_visible(piece):
			return true
	return false


## What the plan has to fire, in order (tests).
func shots() -> Array:
	return plan.get("shots", [])


## A beat begins.
func enter_beat(id: String, seconds: float) -> void:
	beat = id
	_beat_s = seconds
	match id:
		"swing_in":
			var look: Dictionary = spec["look_up"]
			var pieces: Array = []
			var first_view = host["views"][host["ids"][0]]
			for part in look["parts"]:
				var sides: Array = ["left", "right"] if host["part_pieces"].get(part) is Dictionary else [""]
				for side in sides:
					for piece in first_view.pieces_for(String(part), String(side)):
						pieces.append(piece)
			for tid in host["ids"]:
				if not bool(host["lying"].call(tid)):
					host["views"][tid].look_up(float(look["deg"]), float(look["seconds"]), pieces, _vec3(look["pivot"]))
		"fire":
			firing = true
			fire_t = 0.0
			_next_shot = 0
			_rumble_t = float((spec["rumble"] as Dictionary)["every_s"])
		"stop":
			firing = false
			_smoke_left = seconds
			_smoke_t = 0.0
			_burst_on = false
			_set_clatter(false)


## One tick of beat `id`, `u` (0..1) through it.
func apply(id: String, u: float, delta: float) -> void:
	if halted or not _ready_built or rig == null:
		return
	_clock += delta
	match id:
		"swing_in":
			_swing(u)
		"stop":
			_away(u)
		_:
			_hover()
	if id == "fire" and firing:
		_tick_fire(delta, u)
	if id == "stop":
		_tick_smoke(delta)
	_tick_fx(delta)


## The gun is silent from now (a skip): no more rounds, no sound.
func halt() -> void:
	halted = true
	firing = false
	_echo_q.clear()
	_set_clatter(false)
	for kind in _snd:
		(_snd[kind] as AudioStreamPlayer).stop()
	_duck = 0.0
	if flash != null:
		flash.visible = false


## Everything the gun put in the scene goes (the pools stay, empty).
func clear() -> void:
	firing = false
	beat = ""
	fire_t = 0.0
	_next_shot = 0
	_clock = 0.0
	_flash_left = 0.0
	_kick = 0.0
	_shake = Vector2.ZERO
	_duck = 0.0
	_smoke_left = 0.0
	_landed_tinkles = 0
	_burst_on = false
	_hits_on_ground = 0
	_decal_count = 0
	plan = {}
	shot_log.clear()
	event_log.clear()
	fall_log.clear()
	flash_log.clear()
	sound_log.clear()
	rumble_log.clear()
	_echo_q.clear()
	_slides.clear()
	_fallen.clear()
	_sprays.clear()
	for kind in _snd:
		(_snd[kind] as AudioStreamPlayer).stop()
	for kind in _pools:
		for node in _pools[kind]["nodes"]:
			(node as CPUParticles3D).emitting = false
	for entry in _tracers:
		entry["live"] = false
		(entry["node"] as Node3D).visible = false
	for list in [_cases, _links]:
		for entry in list:
			entry["live"] = false
	_push_instances()
	for entry in _debris:
		entry["live"] = false
		(entry["node"] as Node3D).visible = false
	for entry in _decals:
		entry["live"] = false
		(entry["node"] as Node3D).visible = false
	if lens != null:
		lens.clear()
	if rig != null and is_instance_valid(rig):
		rig.queue_free()
	rig = null
	aim = null
	flash = null
	arms.clear()
	hangs.clear()


## A menu is open (the sounds wait) or closed.
func set_paused(on: bool) -> void:
	_paused = on
	for kind in _snd:
		(_snd[kind] as AudioStreamPlayer).stream_paused = on


## The camera's shake now (h, v offsets, m): small, from the rounds that were just fired.
func shake_offset() -> Vector2:
	return _shake


## 0..1: how much the rotor is ducked under the gun now.
func duck_amount() -> float:
	return _duck


## The barrel's end, in the world.
func muzzle_world() -> Vector3:
	return aim.to_global(_muzzle) if aim != null else Vector3.ZERO


## True while the muzzle flash shows.
func flash_visible() -> bool:
	return flash != null and flash.visible


## How many of each pooled thing is live now (the caps hold).
func active_counts() -> Dictionary:
	var out := {}
	for kind in _pools:
		var n := 0
		for node in _pools[kind]["nodes"]:
			if (node as CPUParticles3D).emitting:
				n += 1
		out[kind] = n
	var tracers := 0
	for entry in _tracers:
		if bool(entry["live"]):
			tracers += 1
	out["tracers"] = tracers
	out["casings"] = _alive(_cases)
	out["links"] = _alive(_links)
	out["parts"] = _alive(_debris)
	out["decals"] = _alive(_decals)
	out["lens"] = lens.drops.size() if lens != null else 0
	out["flashes"] = 1 if flash_visible() else 0
	return out


## Every node under this one (the pools are made once: this does not grow past the caps).
func node_count() -> int:
	return _count(self)


func _count(node: Node) -> int:
	var n := 1
	for child in node.get_children():
		n += _count(child)
	return n


func _alive(list: Array) -> int:
	var n := 0
	for entry in list:
		if bool(entry["live"]):
			n += 1
	return n


# ---- Building ----

func _build_pools() -> void:
	var caps: Dictionary = spec["caps"]
	var fx: Dictionary = spec["fx"]
	for kind in fx:
		var cfg: Dictionary = fx[kind]
		var nodes: Array[CPUParticles3D] = []
		for i in int(caps[kind]):
			var drops := CPUParticles3D.new()
			drops.name = "%s%d" % [String(kind).capitalize(), i]
			drops.amount = int(cfg["amount"])
			drops.lifetime = float(cfg["lifetime_s"])
			drops.one_shot = String(kind) != "spray"
			drops.explosiveness = 0.9 if String(kind) != "spray" else 0.0
			drops.direction = Vector3.UP
			drops.spread = float(cfg["spread_deg"])
			drops.initial_velocity_min = float(cfg["speed_mps"]) * 0.5
			drops.initial_velocity_max = float(cfg["speed_mps"])
			drops.gravity = Vector3(0.0, -float(cfg["gravity"]), 0.0)
			var colour := _color4(cfg["color"])
			drops.color = colour
			var ball := SphereMesh.new()
			ball.radius = float(cfg["size_m"])
			ball.height = float(cfg["size_m"]) * 2.0
			ball.radial_segments = 6
			ball.rings = 3
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.vertex_color_use_as_albedo = true
			if colour.a < 0.99:
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ball.material = material
			drops.mesh = ball
			drops.emitting = false
			add_child(drops)
			nodes.append(drops)
		_pools[String(kind)] = {"nodes": nodes, "next": 0}
	var tracer: Dictionary = spec["tracer"]
	var size: Array = tracer["size_m"]
	for i in int(caps["tracers"]):
		var box := BoxMesh.new()
		box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
		var node := MeshInstance3D.new()
		node.name = "Tracer%d" % i
		node.mesh = box
		node.material_override = _unshaded(_color3(tracer["color"]))
		node.visible = false
		add_child(node)
		_tracers.append({"node": node, "a": Vector3.ZERO, "b": Vector3.ZERO, "t": 0.0, "dur": 0.07, "live": false})
	var casing: Dictionary = spec["casing"]
	_case_mm = _make_multi("Cases", int(caps["casings"]), casing["size_m"], casing["color"])
	_link_mm = _make_multi("Links", int(caps["links"]), casing["link_size_m"], casing["link_color"])
	for i in int(caps["casings"]):
		_cases.append({"pos": Vector3.ZERO, "vel": Vector3.ZERO, "rot": Vector3.ZERO, "spin": Vector3.ZERO, "live": false, "landed": false})
	for i in int(caps["links"]):
		_links.append({"pos": Vector3.ZERO, "vel": Vector3.ZERO, "rot": Vector3.ZERO, "spin": Vector3.ZERO, "live": false, "landed": false})
	_push_instances()
	var debris: Dictionary = spec["debris"]
	for i in int(caps["parts"]):
		var node := MeshInstance3D.new()
		node.name = "Part%d" % i
		node.visible = false
		add_child(node)
		_debris.append({"node": node, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "rest": false, "live": false, "r": float(debris["radius_m"])})
	var decals: Dictionary = spec["decals"]
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.004
	disc.radial_segments = 14
	var decal_material := _unshaded(_color3(decals["color"]))
	for i in int(caps["decals"]):
		var node := MeshInstance3D.new()
		node.name = "Decal%d" % i
		node.mesh = disc
		node.material_override = decal_material
		node.visible = false
		add_child(node)
		_decals.append({"node": node, "to": 0.1, "t": 0.0, "live": false})


func _make_multi(label: String, count: int, size: Array, colour: Array) -> MultiMesh:
	var box := BoxMesh.new()
	box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	box.material = _unshaded(_color3(colour))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = box
	multi.instance_count = count
	var holder := MultiMeshInstance3D.new()
	holder.name = label
	holder.multimesh = multi
	holder.custom_aabb = AABB(Vector3(-60.0, -5.0, -60.0), Vector3(120.0, 40.0, 120.0))
	add_child(holder)
	return multi


func _build_sound() -> void:
	var cfg: Dictionary = spec["sound"]
	var streams: Dictionary = GunSound.make(cfg)
	var voices: Dictionary = spec["caps"]["voices"]
	var path := String(cfg["shot_file"])
	shot_from_file = ResourceLoader.exists(path)
	if shot_from_file:
		_file_stream = load(path) as AudioStream
		shot_from_file = _file_stream != null
	var plans := {
		"shot": [_file_stream if shot_from_file else streams["shot"], float(cfg["shot_db"]), int(voices["shot"])],
		"echo": [_file_stream if shot_from_file else streams["echo"], float(cfg["file_echo_db"]) if shot_from_file else float(cfg["echo_db"]), int(voices["echo"])],
		"clatter": [streams["clatter"], float(cfg["clatter_db"]), 1],
		"dirt": [streams["dirt"], float(cfg["impact_db"]), int(voices["impact"])],
		"flesh": [streams["flesh"], float(cfg["impact_db"]), int(voices["impact"])],
		"metal": [streams["metal"], float(cfg["impact_db"]), int(voices["impact"])],
		"tinkle": [streams["tinkle"], float(cfg["tinkle_db"]), int(voices["tinkle"])],
	}
	for kind in plans:
		var player := AudioStreamPlayer.new()
		player.name = "Snd_" + String(kind)
		player.bus = Settings.BUS_SFX
		player.stream = plans[kind][0]
		player.volume_db = float(plans[kind][1])
		player.max_polyphony = maxi(int(plans[kind][2]), 1)
		if shot_from_file and String(kind) == "echo":
			player.pitch_scale = 0.85
		add_child(player)
		_snd[String(kind)] = player


## The gunner, the door, the gun and its belt, on the helicopter.
func _build_rig(heli: Node3D) -> void:
	var cfg: Dictionary = spec["rig"]
	rig = Node3D.new()
	rig.name = "GunRig"
	heli.add_child(rig)
	var door: Dictionary = cfg["door"]
	var panel := BoxMesh.new()
	panel.size = Vector3(float(door["size"][0]), float(door["size"][1]), 0.02)
	rig.add_child(_mesh("Door", panel, _unshaded(_color3(door["color"])), _vec3(door["at"])))
	var sill_cfg: Dictionary = cfg["sill"]
	var sill := BoxMesh.new()
	sill.size = _vec3(sill_cfg["size"])
	rig.add_child(_mesh("Sill", sill, _unshaded(_color3(sill_cfg["color"])), _vec3(sill_cfg["at"])))
	var pin: Dictionary = cfg["pintle"]
	var post := CylinderMesh.new()
	post.top_radius = float(pin["post_r"])
	post.bottom_radius = float(pin["post_r"])
	post.height = float(pin["post_h"])
	var pin_at := _vec3(pin["at"])
	rig.add_child(_mesh("Pintle", post, _unshaded(_color3(pin["color"])), pin_at - Vector3(0.0, float(pin["post_h"]) * 0.5, 0.0)))
	# the gunner
	var g: Dictionary = cfg["gunner"]
	gunner = Node3D.new()
	gunner.name = "Gunner"
	gunner.position = _vec3(g["at"])
	rig.add_child(gunner)
	var torso := CapsuleMesh.new()
	torso.radius = float(g["torso"][0])
	torso.height = float(g["torso"][1])
	gunner.add_child(_mesh("Torso", torso, _unshaded(_color3(g["suit"])), Vector3.ZERO))
	var head_at := _vec3(g["head_at"])
	var head := SphereMesh.new()
	head.radius = float(g["head_r"])
	head.height = float(g["head_r"]) * 2.0
	gunner.add_child(_mesh("Head", head, _unshaded(_color3(g["skin"])), head_at))
	var helmet := SphereMesh.new()
	helmet.radius = float(g["helmet_r"])
	helmet.height = float(g["helmet_r"]) * 2.0
	var cap := _mesh("Helmet", helmet, _unshaded(_color3(g["helmet"])), head_at + Vector3(0.0, 0.04, 0.0))
	cap.scale = Vector3(1.0, 0.85, 1.0)
	gunner.add_child(cap)
	var visor := BoxMesh.new()
	visor.size = _vec3(g["visor"])
	gunner.add_child(_mesh("Visor", visor, _unshaded(_color3(g["visor_color"])), head_at + Vector3(float(g["head_r"]) * 0.8, 0.0, 0.0)))
	_shoulders.clear()
	for s in g["shoulders"]:
		_shoulders.append(_vec3(s))
	# the gun, which turns on the pintle
	var gun: Dictionary = cfg["gun"]
	aim = Node3D.new()
	aim.name = "Aim"
	aim.position = pin_at
	rig.add_child(aim)
	var body_color := _unshaded(_color3(gun["color"]))
	var metal := _unshaded(_color3(gun["metal"]))
	var receiver := BoxMesh.new()
	receiver.size = _vec3(gun["receiver"])
	aim.add_child(_mesh("Receiver", receiver, body_color, Vector3.ZERO))
	var barrel := CylinderMesh.new()
	barrel.top_radius = float(gun["barrel"][0])
	barrel.bottom_radius = float(gun["barrel"][0])
	barrel.height = float(gun["barrel"][1])
	var barrel_node := _mesh("Barrel", barrel, metal, Vector3(0.0, 0.0, -(float(gun["receiver"][2]) * 0.5 + float(gun["barrel"][1]) * 0.5)))
	barrel_node.rotation.x = deg_to_rad(90.0)
	aim.add_child(barrel_node)
	var shroud := BoxMesh.new()
	shroud.size = Vector3(0.08, 0.08, 0.4)
	aim.add_child(_mesh("Shroud", shroud, metal, Vector3(0.0, 0.0, -(float(gun["receiver"][2]) * 0.5 + 0.2))))
	var plate := BoxMesh.new()
	plate.size = _vec3(gun["plate"])
	aim.add_child(_mesh("Backplate", plate, body_color, _vec3(gun["plate_at"])))
	_grips.clear()
	for grip_at in gun["grips"]:
		var grip := BoxMesh.new()
		grip.size = _vec3(gun["grip"])
		aim.add_child(_mesh("SpadeGrip%d" % _grips.size(), grip, body_color, _vec3(grip_at)))
		_grips.append(_vec3(grip_at))
	_muzzle = _vec3(gun["muzzle"])
	_port = _vec3(gun["port"])
	# the ammo box and the belt
	var ammo: Dictionary = cfg["ammo"]
	var box := BoxMesh.new()
	box.size = _vec3(ammo["box"])
	aim.add_child(_mesh("AmmoBox", box, _unshaded(_color3(ammo["color"])), _vec3(ammo["at"])))
	var belt_material := _unshaded(_color3(ammo["color_belt"]))
	var link := BoxMesh.new()
	link.size = _vec3(ammo["link"])
	var p0 := _vec3(ammo["belt_from"])
	var p1 := _vec3(ammo["belt_via"])
	var p2 := _vec3(ammo["belt_to"])
	var count := maxi(int(ammo["belt_count"]), 2)
	for i in count:
		var k := float(i) / float(count - 1)
		var at := p0.lerp(p1, k).lerp(p1.lerp(p2, k), k)
		aim.add_child(_mesh("Belt%d" % i, link, belt_material, at))
	hangs.clear()
	_hang_base.clear()
	var hang_from: Vector3 = _vec3(ammo["at"]) + Vector3(0.0, -float(ammo["box"][1]) * 0.5, float(ammo["box"][2]) * 0.4)
	for i in int(ammo["hang_count"]):
		var at := hang_from + Vector3(0.0, -float(ammo["link"][1]) * 1.1 * float(i + 1), 0.0)
		var seg := _mesh("Hang%d" % i, link, belt_material, at)
		aim.add_child(seg)
		hangs.append(seg)
		_hang_base.append(at)
	# the flash at the muzzle
	var f: Dictionary = cfg["flash"]
	flash = Node3D.new()
	flash.name = "Flash"
	flash.position = _muzzle
	flash.visible = false
	aim.add_child(flash)
	var size := float(f["size_m"])
	var glow := _unshaded(_color3(f["color"]))
	for dims in [Vector3(size * 0.2, size * 0.2, size), Vector3(size * 0.9, size * 0.12, size * 0.12), Vector3(size * 0.12, size * 0.9, size * 0.12)]:
		var star := BoxMesh.new()
		star.size = dims
		flash.add_child(_mesh("Star", star, glow, Vector3(0.0, 0.0, -size * 0.25) if dims.z > 0.5 * size else Vector3.ZERO))
	var core := SphereMesh.new()
	core.radius = size * 0.16
	core.height = size * 0.32
	flash.add_child(_mesh("Core", core, _unshaded(_color3(f["core"])), Vector3.ZERO))
	# the arms: two boxes from the gunner's shoulders to the grips
	for i in 2:
		var arm := BoxMesh.new()
		arm.size = Vector3(float(g["arm_t"]), 1.0, float(g["arm_t"]))
		var node := _mesh("Arm%d" % i, arm, _unshaded(_color3(g["suit"])), Vector3.ZERO)
		rig.add_child(node)
		arms.append(node)
	_aim_cur = Vector3(fire.x, 0.4, fire.y)
	_aim_goal = _aim_cur
	_apply_aim(0.0)


func _mesh(node_name: String, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	node.position = at
	return node


func _unshaded(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


# ---- The helicopter ----

func _fire3() -> Vector3:
	return Vector3(fire.x, 0.0, fire.y)


func _set_pose(pos: Vector3, yaw: float) -> void:
	heli_pos = pos
	heli_yaw = yaw
	(host["pose"] as Callable).call(pos, yaw)


func _swing(u: float) -> void:
	var p: Dictionary = spec["pose"]
	var e := smoothstep(0.0, 1.0, u)
	var from := _fire3() + _vec3(p["from"])
	var at := _fire3() + _vec3(p["at"])
	_set_pose(from.lerp(at, e), lerp_angle(deg_to_rad(float(p["from_yaw_deg"])), 0.0, e))


func _hover() -> void:
	var p: Dictionary = spec["pose"]
	var at := _fire3() + _vec3(p["at"])
	_set_pose(at + Vector3(0.0, sin(_clock * TAU * float(p["bob_hz"])) * float(p["bob_m"]), 0.0), 0.0)


## The helicopter turns away over the stop beat.
func _away(u: float) -> void:
	var p: Dictionary = spec["pose"]
	var a: Dictionary = p["away"]
	var k := smoothstep(0.0, 1.0, clampf((u - float(a["start_u"])) / maxf(1.0 - float(a["start_u"]), 0.001), 0.0, 1.0))
	var at := _fire3() + _vec3(p["at"])
	_set_pose(at + _vec3(a["move"]) * k, deg_to_rad(float(a["yaw_deg"])) * k)


# ---- Firing ----

func _tick_fire(delta: float, u: float) -> void:
	fire_t = minf(fire_t + delta, _beat_s)
	if u >= 1.0:
		fire_t = _beat_s + 0.001  # (the beat is over: the rounds still due go now)
	var list: Array = plan.get("shots", [])
	while _next_shot < list.size() and float((list[_next_shot] as Dictionary)["t"]) <= fire_t + 0.000001:
		_fire_shot(list[_next_shot])
		_next_shot += 1
	var in_burst := false
	for b in plan.get("bursts", []):
		if fire_t >= float(b["start"]) - 0.000001 and fire_t < float(b["end"]):
			in_burst = true
	if in_burst != _burst_on:
		_burst_on = in_burst
		_set_clatter(in_burst)
	if in_burst:
		_rumble_t += delta
		var every := float(spec["rumble"]["every_s"])
		if _rumble_t >= every:
			_rumble_t = 0.0
			_rumble(float(spec["rumble"]["strength"]), int(spec["rumble"]["ms"]))


func _fire_shot(shot: Dictionary) -> void:
	var muzzle := muzzle_world()
	var impact := _impact_of(shot, muzzle)
	var point: Vector3 = impact["point"]
	_aim_goal = point
	# the gun: a flash, a kick, a crack with its thump, its echo, a case and a link, the clatter under it
	_flash_left = float(spec["rig"]["flash"]["show_s"])
	flash.visible = true
	var scale_jitter := _rng.randf_range(0.8, 1.2)
	flash.scale = Vector3.ONE * scale_jitter
	flash.rotation.z = _rng.randf() * TAU
	flash_log.append(fire_t)
	_kick = 1.0
	_play("shot")
	_echo_q.append(_clock + float(spec["sound"]["echo_delay_s"]))
	_eject()
	var amp := float(spec["shake"]["amp_m"])
	_shake += Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * amp
	_shake = _shake.limit_length(amp * 2.0)
	if bool(shot["tracer"]):
		_spawn_tracer(muzzle, point)
	var entry := {"i": int(shot["i"]), "t": float(shot["t"]), "tracer": bool(shot["tracer"]), "kind": String(shot["kind"]), "at": fire_t, "point": point, "target": String(shot["target"])}
	shot_log.append(entry)
	# where it lands
	match String(impact["fx"]):
		"flesh":
			_hit(shot, point, (point - muzzle).normalized())
		_:
			_emit(String(impact["fx"]), point, Vector3.UP)
			_play(String(impact["sound"]))


## Where a round lands and what it does there: {point, fx, sound}.
func _impact_of(shot: Dictionary, muzzle: Vector3) -> Dictionary:
	var kind := String(shot["kind"])
	if kind == "walk" or kind == "miss":
		var at: Vector2 = shot["at"]
		var miss := String(shot["miss"])
		match miss:
			"log":
				return {"point": Vector3(at.x, float(spec["decals"]["log_top_m"]), at.y), "fx": "chip", "sound": "dirt"}
			"pot":
				var pot_at: Vector3 = host["pot"].call()
				return {"point": Vector3(pot_at.x, pot_at.y + 0.25, pot_at.z), "fx": "spark", "sound": "metal"}
			"fire":
				return {"point": Vector3(at.x, 0.35, at.y), "fx": "ember", "sound": "dirt"}
		return {"point": Vector3(at.x, 0.0, at.y), "fx": "dirt", "sound": "dirt"}
	var id := String(shot["target"])
	var view = host["views"][id]
	var jitter: Vector3 = shot["jitter"]
	var point: Vector3
	match kind:
		"part":
			var pieces: Array = view.pieces_for(String(shot["part"]), String(shot["side"]))
			point = view.joint_world(String(pieces[0])) if not pieces.is_empty() else view.root.to_global(Vector3(0.0, 1.0, 0.0))
		"hole":
			var spots: Array = spec["fire"]["holes"]["spots"]
			point = view.root.to_global(_vec3(spots[int(absf(jitter.x) * 0.999 * spots.size()) % spots.size()]))
		_:
			var names: Array = spec["fire"]["hit_pieces"]
			var piece_name := String(names[int(absf(jitter.x) * 0.999 * names.size()) % names.size()])
			point = (view.piece(piece_name) as Node3D).global_position if view.has_piece(piece_name) else view.root.to_global(Vector3(0.0, 1.0, 0.0))
	return {"point": point + jitter * 0.03, "fx": "flesh", "sound": "flesh"}


## A round hits traveler `shot.target` at `point`, coming along `dir`.
func _hit(shot: Dictionary, point: Vector3, dir: Vector3) -> void:
	var id := String(shot["target"])
	var view = host["views"][id]
	var cfg: Dictionary = spec["fire"]
	var kind := String(shot["kind"])
	var down: bool = bool(host["lying"].call(id)) or _fallen.has(id)
	_emit("blood", point, (dir + Vector3.UP * 0.6).normalized())
	_play("flesh")
	if down:
		view.hop(float(cfg["hop_mps"]))
		_slide(id, dir)
		_hits_on_ground += 1
		_blood_on_ground(id)
	else:
		view.jerk(dir, float(cfg["jerk_deg"]))
	_lens_chance()
	match kind:
		"part":
			var taken := _take_part(view, String(shot["part"]), String(shot["side"]), dir, point)
			event_log.append({"t": fire_t, "id": id, "kind": kind, "part": String(shot["part"]), "side": String(shot["side"]), "pieces": taken})
		"hole":
			var spots: Array = cfg["holes"]["spots"]
			var jitter: Vector3 = shot["jitter"]
			var spot := _vec3(spots[int(absf(jitter.y) * 0.999 * spots.size()) % spots.size()])
			view.add_hole(spot, float(cfg["holes"]["radius_m"]), _color3(cfg["holes"]["color"]), int(cfg["holes"]["cap"]))
			_emit("blood", point, (dir + Vector3.UP * 0.4).normalized())
			event_log.append({"t": fire_t, "id": id, "kind": kind, "part": "", "side": "", "pieces": []})
		"fall":
			if not _fallen.has(id):
				_fallen[id] = true
				fall_log[id] = fire_t
				view.fall()
				view.look_down()
				view.hop(float(cfg["fall_hop_mps"]))
				_rumble(float(spec["rumble"]["fall_strength"]), int(spec["rumble"]["fall_ms"]))
			event_log.append({"t": fire_t, "id": id, "kind": kind, "part": "", "side": "", "pieces": []})


## The pieces of `part` on `side` come off and fly; the cut gets a stump that sprays. The names of the pieces.
func _take_part(view, part: String, side: String, dir: Vector3, point: Vector3) -> Array:
	var gone: Array = []
	for piece in view.pieces_for(part, side):
		if view.piece_visible(piece):
			_spawn_debris(view.piece(piece), dir)
	var names: Array[String] = view.remove_part(part, side)
	for piece in names:
		gone.append(piece)
		if view.add_stump(piece) != null:
			_start_spray(view, piece)
		_emit("blood", view.joint_world(piece), (dir + Vector3.UP * 0.7).normalized())
	for nested in host["nests"].get(part, []):
		for piece in view.pieces_for(String(nested), side):
			view.remove_stump(piece)
	if point != Vector3.ZERO:
		_blood_spatter(point)
	return gone


func _slide(id: String, dir: Vector3) -> void:
	var cfg: Dictionary = spec["fire"]["slide"]
	var entry: Dictionary = _slides.get(id, {"vel": Vector3.ZERO, "dist": 0.0})
	if float(entry["dist"]) < float(cfg["max_m"]):
		entry["vel"] = (entry["vel"] as Vector3) + Vector3(dir.x, 0.0, dir.z).normalized() * float(cfg["mps"])
	_slides[id] = entry


func _eject() -> void:
	var cfg: Dictionary = spec["casing"]
	var from := aim.to_global(_port)
	var out := heli_basis_z() * _rng.randf_range(float(cfg["speed_mps"][0]), float(cfg["speed_mps"][1]))
	var up := Vector3(0.0, _rng.randf_range(0.2, 1.0), 0.0)
	var spin := Vector3(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-12.0, 12.0), _rng.randf_range(-12.0, 12.0))
	_cases[_case_next] = {"pos": from, "vel": out + up, "rot": Vector3.ZERO, "spin": spin, "live": true, "landed": false}
	_case_next = (_case_next + 1) % _cases.size()
	_links[_link_next] = {"pos": from + Vector3(0.0, -0.05, 0.0), "vel": out * 0.6 + Vector3(0.0, -0.3, 0.0), "rot": Vector3.ZERO, "spin": spin * 0.6, "live": true, "landed": false}
	_link_next = (_link_next + 1) % _links.size()


## The side of the helicopter the camera sees, in the world (where the cases fly).
func heli_basis_z() -> Vector3:
	return Vector3(sin(heli_yaw), 0.0, cos(heli_yaw))


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	for entry in _tracers:
		if not bool(entry["live"]):
			entry["a"] = from
			entry["b"] = to
			entry["t"] = 0.0
			entry["dur"] = maxf(float(spec["tracer"]["seconds"]), 0.001)
			entry["live"] = true
			(entry["node"] as Node3D).visible = true
			return


# ---- Effects ----

## One of `kind`'s pooled bursts goes off at `at`, spraying along `dir` (the oldest is cut short when all are busy).
func _emit(kind: String, at: Vector3, dir: Vector3) -> void:
	if not _pools.has(kind):
		return
	var pool: Dictionary = _pools[kind]
	var nodes: Array = pool["nodes"]
	var node: CPUParticles3D = nodes[int(pool["next"])]
	pool["next"] = (int(pool["next"]) + 1) % nodes.size()
	node.global_position = at
	node.direction = dir
	node.restart()
	node.emitting = true


func _start_spray(view, piece: String) -> void:
	var pool: Dictionary = _pools["spray"]
	var nodes: Array = pool["nodes"]
	var node: CPUParticles3D = nodes[int(pool["next"])]
	pool["next"] = (int(pool["next"]) + 1) % nodes.size()
	for i in range(_sprays.size() - 1, -1, -1):
		if _sprays[i]["node"] == node:
			_sprays.remove_at(i)
	node.global_position = view.joint_world(piece)
	node.direction = Vector3.UP
	node.restart()
	node.emitting = true
	_sprays.append({"node": node, "view": view, "piece": piece, "left": float(spec["fx"]["spray"]["seconds"])})


func _spawn_debris(piece: MeshInstance3D, dir: Vector3) -> void:
	var cfg: Dictionary = spec["debris"]
	var entry: Dictionary = _debris[_debris_next]
	_debris_next = (_debris_next + 1) % _debris.size()
	var node: MeshInstance3D = entry["node"]
	node.mesh = piece.mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = (piece.material_override as StandardMaterial3D).albedo_color
	material.roughness = 1.0
	node.material_override = material
	node.global_transform = piece.global_transform
	node.visible = true
	var away := Vector3(dir.x, 0.0, dir.z)
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	var speed := _rng.randf_range(float(cfg["speed_mps"][0]), float(cfg["speed_mps"][1]))
	entry["vel"] = away * speed + Vector3(_rng.randf_range(-1.0, 1.0), float(cfg["up_mps"]) * _rng.randf_range(0.6, 1.2), _rng.randf_range(-1.0, 1.0))
	entry["spin"] = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * float(cfg["spin"])
	entry["rest"] = false
	entry["live"] = true


## A pool or a spatter of blood where bodies lie (and, for the seated, on the log they sit on).
func _blood_on_ground(id: String) -> void:
	var cfg: Dictionary = spec["decals"]
	if _hits_on_ground % int(cfg["every_hits"]) != 0:
		return
	var view = host["views"][id]
	var mid: Vector3 = view.piece("chest").global_position
	var r: Array = cfg["pool_m"]
	_decal(Vector3(mid.x, 0.0, mid.z) + Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.3, 0.3)), _rng.randf_range(float(r[0]), float(r[1])))


func _blood_spatter(point: Vector3) -> void:
	var cfg: Dictionary = spec["decals"]
	var r: Array = cfg["spatter_m"]
	var near := float(cfg["near_m"])
	var at := Vector3(point.x + _rng.randf_range(-near, near), 0.0, point.z + _rng.randf_range(-near, near))
	_decal(at, _rng.randf_range(float(r[0]), float(r[1])))
	for id in host["seats"]:  # (and the log: the seat of whoever is hit, up where they sit)
		var seat: Vector2 = host["seats"][id]
		if Vector2(point.x, point.z).distance_to(seat) < near * 1.5:
			var on := Vector3(seat.x + _rng.randf_range(-0.3, 0.3), float(cfg["log_top_m"]), seat.y + _rng.randf_range(-0.12, 0.12))
			_decal(on, _rng.randf_range(float(r[0]), float(r[1])) * 0.6)


func _decal(at: Vector3, radius: float) -> void:
	var entry: Dictionary = _decals[_decal_next]
	_decal_next = (_decal_next + 1) % _decals.size()
	var node: MeshInstance3D = entry["node"]
	_decal_count += 1
	node.position = Vector3(at.x, at.y + 0.006 + float(_decal_count % 24) * 0.0003, at.z)
	node.scale = Vector3(0.01, 1.0, 0.01)
	node.visible = true
	entry["to"] = radius
	entry["t"] = 0.0
	entry["live"] = true


## A drop on the lens, now and then, in the last seconds.
func _lens_chance() -> void:
	var cfg: Dictionary = spec["lens"]
	if fire_t < float(cfg["after_s"]) or _rng.randf() >= float(cfg["chance"]):
		return
	var size: Array = cfg["size"]
	lens.add(Vector2(_rng.randf_range(0.1, 0.9), _rng.randf_range(0.06, 0.45)), _rng.randf_range(float(size[0]), float(size[1])))


func _rumble(strength: float, ms: int) -> void:
	rumble_log.append(fire_t)
	(host["rumble"] as Callable).call(strength, ms)


func _set_clatter(on: bool) -> void:
	var player: AudioStreamPlayer = _snd["clatter"]
	if on:
		sound_log.append({"kind": "clatter", "t": fire_t, "c": _clock})
		if not Music.skips_playback():
			player.play()
	else:
		player.stop()


func _play(kind: String) -> void:
	sound_log.append({"kind": kind, "t": fire_t, "c": _clock})
	if Music.skips_playback() or halted:
		return
	(_snd[kind] as AudioStreamPlayer).play()


func _tick_smoke(delta: float) -> void:
	if _smoke_left <= 0.0:
		return
	_smoke_left -= delta
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.2
		_emit("smoke", muzzle_world(), Vector3.UP)


## Every moving thing by `delta`.
func _tick_fx(delta: float) -> void:
	var fire_cfg: Dictionary = spec["fire"]
	# the flash and the kick
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			flash.visible = false
	var kick: Dictionary = fire_cfg["kick"]
	_kick = maxf(_kick - float(kick["decay"]) * delta * _kick, 0.0) if _kick > 0.001 else 0.0
	_apply_aim(delta)
	while not _echo_q.is_empty() and _echo_q[0] <= _clock + 0.000001:  # (the mountain's echo, a little later than the round)
		_echo_q.pop_front()
		_play("echo")
	# the camera's shake dies down
	_shake *= exp(-float(spec["shake"]["decay"]) * delta)
	# the rotor ducks while the gun fires
	_duck = move_toward(_duck, 1.0 if (firing and _burst_on) else 0.0, float(spec["duck_rate"]) * delta)
	_tick_tracers(delta)
	_tick_cases(delta)
	_tick_debris(delta)
	_tick_decals(delta)
	_tick_sprays(delta)
	_tick_slides(delta)
	if lens != null:
		lens.tick(delta)
	for i in hangs.size():  # (the belt's loose end swings with the gun)
		hangs[i].position = _hang_base[i] + Vector3(sin(_clock * 4.0 + float(i)) * 0.01, 0.0, _kick * 0.02 * float(i + 1))
	_arms()


func _apply_aim(delta: float) -> void:
	if aim == null:
		return
	var cfg: Dictionary = spec["fire"]["aim"]
	var wander := float(cfg["wander_m"])
	var hz: Array = cfg["wander_hz"]
	var off := Vector3(sin(_clock * TAU * float(hz[0]) + _wander_phase.x), sin(_clock * TAU * float(hz[1]) + _wander_phase.y) * 0.5, sin(_clock * TAU * float(hz[2]) + _wander_phase.z)) * wander
	var rate := 1.0 - exp(-float(cfg["rate"]) * delta) if delta > 0.0 else 1.0
	_aim_cur = _aim_cur.lerp(_aim_goal + off, rate)
	var from := aim.global_position
	if from.distance_to(_aim_cur) > 0.05:
		aim.look_at(_aim_cur, Vector3.UP)
	var kick: Dictionary = spec["fire"]["kick"]
	aim.position = _vec3(spec["rig"]["pintle"]["at"]) + (aim.basis * Vector3(0.0, 0.0, float(kick["back_m"]) * _kick))
	aim.rotation.x += deg_to_rad(float(kick["pitch_deg"])) * _kick


func _arms() -> void:
	if gunner == null or arms.size() < 2:
		return
	var sway := float(spec["rig"]["gunner"]["sway_m"])
	gunner.position = _vec3(spec["rig"]["gunner"]["at"]) + Vector3(sin(_clock * 1.7) * sway, 0.0, cos(_clock * 1.3) * sway) + Vector3(0.0, 0.0, 0.0)
	for i in 2:
		_link(arms[i], gunner.to_global(_shoulders[i]), aim.to_global(_grips[i]))


func _link(node: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.01:
		return
	var y := d / length
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	node.global_transform = Transform3D(Basis(x, y * length, z), (a + b) * 0.5)


func _tick_tracers(delta: float) -> void:
	for entry in _tracers:
		if not bool(entry["live"]):
			continue
		entry["t"] = float(entry["t"]) + delta
		var u: float = float(entry["t"]) / float(entry["dur"])
		var node: Node3D = entry["node"]
		if u >= 1.0:
			entry["live"] = false
			node.visible = false
			continue
		var a: Vector3 = entry["a"]
		var b: Vector3 = entry["b"]
		var length := a.distance_to(b)
		if length < 0.05:
			node.visible = false
			continue
		var dir := (b - a) / length
		var head := a.lerp(b, u)
		var half := float(spec["tracer"]["size_m"][2]) * 0.5
		node.global_position = head - dir * minf(half, head.distance_to(a))
		node.look_at(node.global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)


func _tick_cases(delta: float) -> void:
	var cfg: Dictionary = spec["casing"]
	for list in [_cases, _links]:
		for entry in list:
			if not bool(entry["live"]):
				continue
			var vel: Vector3 = entry["vel"]
			vel.y -= float(cfg["gravity"]) * delta
			var pos: Vector3 = (entry["pos"] as Vector3) + vel * delta
			if pos.y <= 0.02 and vel.y < 0.0:
				pos.y = 0.02
				if not bool(entry["landed"]):
					entry["landed"] = true
					if not firing and beat == "stop" and _landed_tinkles < int(cfg["tinkle_max"]):
						_landed_tinkles += 1
						_play("tinkle")
				vel = Vector3(vel.x * 0.4, -vel.y * float(cfg["bounce"]), vel.z * 0.4)
				if absf(vel.y) < 0.4:
					vel = Vector3.ZERO
					entry["spin"] = Vector3.ZERO
			entry["vel"] = vel
			entry["pos"] = pos
			entry["rot"] = (entry["rot"] as Vector3) + (entry["spin"] as Vector3) * delta
	_push_instances()


func _push_instances() -> void:
	if _case_mm == null:
		return
	for i in _cases.size():
		var entry: Dictionary = _cases[i]
		_case_mm.set_instance_transform(i, Transform3D(Basis.from_euler(entry["rot"]), entry["pos"]) if bool(entry["live"]) else Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))
	for i in _links.size():
		var entry: Dictionary = _links[i]
		_link_mm.set_instance_transform(i, Transform3D(Basis.from_euler(entry["rot"]), entry["pos"]) if bool(entry["live"]) else Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))


func _tick_debris(delta: float) -> void:
	var cfg: Dictionary = spec["debris"]
	for entry in _debris:
		if not bool(entry["live"]) or bool(entry["rest"]):
			continue
		var node: Node3D = entry["node"]
		var vel: Vector3 = entry["vel"]
		vel.y -= float(cfg["gravity"]) * delta
		node.global_position += vel * delta
		node.rotation += (entry["spin"] as Vector3) * delta
		if node.global_position.y <= float(entry["r"]) and vel.y < 0.0:
			node.global_position.y = float(entry["r"])
			vel = Vector3(vel.x * 0.55, -vel.y * float(cfg["bounce"]), vel.z * 0.55)
			entry["spin"] = (entry["spin"] as Vector3) * 0.5
			if absf(vel.y) < 0.6:
				vel = Vector3.ZERO
				entry["rest"] = true
		entry["vel"] = vel


func _tick_decals(delta: float) -> void:
	for entry in _decals:
		if not bool(entry["live"]) or float(entry["t"]) >= 1.0:
			continue
		entry["t"] = minf(float(entry["t"]) + delta / maxf(float(spec["decals"]["grow_s"]), 0.001), 1.0)
		var r: float = lerpf(0.01, float(entry["to"]), smoothstep(0.0, 1.0, float(entry["t"])))
		(entry["node"] as Node3D).scale = Vector3(r, 1.0, r)


func _tick_sprays(delta: float) -> void:
	for entry in _sprays.duplicate():
		entry["left"] = float(entry["left"]) - delta
		var node: CPUParticles3D = entry["node"]
		if float(entry["left"]) <= 0.0:
			node.emitting = false
			_sprays.erase(entry)
		else:
			var body = entry["view"]
			node.global_position = body.joint_world(String(entry["piece"]))


func _tick_slides(delta: float) -> void:
	var cfg: Dictionary = spec["fire"]["slide"]
	for id in _slides:
		var entry: Dictionary = _slides[id]
		var vel: Vector3 = entry["vel"]
		if vel.length() < 0.01:
			continue
		var step := vel * delta
		(host["travelers"][id] as Node3D).global_position += step
		entry["dist"] = float(entry["dist"]) + step.length()
		entry["vel"] = Vector3.ZERO if float(entry["dist"]) >= float(cfg["max_m"]) else vel * exp(-float(cfg["friction"]) * delta)


# ---- small things ----

static func _color3(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _color4(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
