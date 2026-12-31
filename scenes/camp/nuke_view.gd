extends Node3D
## The nuclear bomb on the camp (K6b-3), placeholder art. It runs the third punishment beat by beat (data: camp.walk.threat.cutscene
## .shows.nuke): an air-raid siren and the helicopter that turns its light off and flees; the travelers look at each other and then up
## while the line plays and the siren sinks under it; a dark finned bomb falls out of the night sky while the camera tips up to it and
## back; ONE white flash that fades slowly, the sound cut to silence; two black skeletons against the glare that hang, break apart and
## fly up with the log seats, the pot and the embers; a cut to the distant view (nuke_far.gd: its own camera and set) where the boom
## comes late. It only shows: nothing here touches GameState, and a restart brings it all back. Everything that moves is a function of
## the show's own clock (nuke_plan.gd), which only apply() advances: while a menu is open nothing is ticked, so everything stands still.
## Nothing here uses particles or TIME; what flies is a small pool (data: ...nuke.caps).
##
## `host` (camp.gd): {ids, travelers: id -> Node3D, views: id -> BodyView, camera: Camera3D, heli: Callable() -> Node3D,
## pose: Callable(pos, yaw), light: Callable(on), gone: Callable(on), voice_stop: Callable(), visitor: Callable(hidden),
## debris: Callable() -> Array[Node3D], lying: Callable(id) -> bool, sky: Callable() -> {stars, horizon}, rumble: Callable(strength, ms),
## restore_camera: Callable()}.

const Plan := preload("res://scenes/camp/nuke_plan.gd")
const Sound := preload("res://scenes/camp/nuke_sound.gd")
const Skeleton := preload("res://scenes/camp/nuke_skeleton.gd")
const Far := preload("res://scenes/camp/nuke_far.gd")
const SfxFiles := preload("res://scenes/camp/sfx_files.gd")

static var _made: Dictionary = {}  ## the made sounds, kept: they are the same every time

var spec: Dictionary = {}
var host: Dictionary = {}
var sfx: Dictionary = {}
var fire := Vector2.ZERO
var beat := ""
var halted := false
var broken := false  ## the skeletons have broken apart
var far: Node3D  ## the distant set (null unless it is on)
var clock := 0.0  ## the show's own seconds (what apply() was given)
var flash_count := 0  ## white flashes begun
var flash_log: Array[float] = []  ## the white level from the flash on: 1 first, then only falling
var bright_log: Array[float] = []  ## how bright the picture is from the flash on (the white over the glare)
var glare_log: Array[float] = []
var event_log: Array[Dictionary] = []  ## {t (clock), what}
var sound_log: Array[Dictionary] = []  ## {kind, t}
var rumble_log: Array[float] = []
var skeletons: Dictionary = {}  ## id -> Array[Dictionary] {node, piece, parts}
var tilt_deg := 0.0  ## how far the camera is tipped up now
var boom_at_clock := -1.0
var flee_m := 0.0  ## how far the helicopter has gone
var overlay_layer: CanvasLayer
var overlay: ColorRect
var bomb: Node3D
var dome: MeshInstance3D
var glare_light: OmniLight3D

var _snd: Dictionary = {}  ## kind -> AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _beat_s := 0.0
var _siren_clock0 := 0.0
var _heli0 := Vector3.ZERO
var _heli_yaw0 := 0.0
var _flee_dir := Vector3.ZERO
var _light_off := false
var _yaw0: Dictionary = {}  ## id -> the way they sat
var _looked_up := false
var _since_flash := 0.0
var _flash_beat_s := 0.0
var _cam_base := Vector3.ZERO
var _hidden: Array[Dictionary] = []  ## {node, was}: what the skeletons replaced
var _flight: Array[Dictionary] = []  ## {node, p0, v0, axis, w, q0}
var _debris: Array[Node3D] = []  ## the copies that fly
var _debris_src: Array[Dictionary] = []  ## {node, was}
var _embers: Array[MeshInstance3D] = []
var _ember_fly: Array[Dictionary] = []
var _mesh_cache: Dictionary = {}
var _bone_material: StandardMaterial3D
var _visitor_hidden := false
var _boom_done := false
var _cam_known := false
var _paused := false
var _pieces_hidden := false


## `spec_cfg` is camp.walk.threat.cutscene.shows.nuke; `fire_at` the fire spot (x, z); `sfx_cfg` camp.walk.threat.sfx.
func setup(spec_cfg: Dictionary, fire_at: Vector2, host_calls: Dictionary, sfx_cfg: Dictionary) -> void:
	name = "NukeView"
	spec = spec_cfg
	fire = fire_at
	host = host_calls
	sfx = sfx_cfg
	_build_sound()
	overlay_layer = CanvasLayer.new()
	overlay_layer.name = "FlashLayer"
	overlay_layer.layer = int((spec["flash"] as Dictionary)["layer"])
	add_child(overlay_layer)
	overlay = ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var white: Array = (spec["flash"] as Dictionary)["color"]
	overlay.color = Color(float(white[0]), float(white[1]), float(white[2]), 0.0)
	overlay.visible = false
	overlay_layer.add_child(overlay)
	_build_bomb()


## The show begins: everything of an earlier one is gone, the seats and the camera are noted.
func begin(seed_value: int) -> void:
	clear()
	halted = false
	_rng.seed = seed_value ^ int(spec["seed_salt"])
	_cam_base = (host["camera"] as Camera3D).rotation
	_cam_known = true
	for id in host["ids"]:
		_yaw0[String(id)] = (host["travelers"][id] as Node3D).rotation.y


## A beat begins.
func enter_beat(id: String, seconds: float) -> void:
	beat = id
	_beat_s = seconds
	match id:
		"siren":
			_siren_clock0 = clock
			var heli: Node3D = host["heli"].call()
			_heli0 = heli.global_position
			_heli_yaw0 = heli.rotation.y
			var dir := _vec3((spec["heli"] as Dictionary)["flee_dir"]).normalized()
			_flee_dir = dir
			_play("siren")
			_log("siren")
		"speak":
			_look_up()
		"bomb":
			_stop("siren")
			bomb.visible = true
			_play("whistle")
			_log("bomb")
		"flash":
			_begin_flash()
		"distant":
			_cut_to_far()


## One tick of beat `id`, `u` (0..1) through it.
func apply(id: String, u: float, delta: float) -> void:
	if halted:
		return
	clock += delta
	match id:
		"siren":
			_tick_heli()
			_tick_look()
			_set_siren(Plan.siren_db(0.0, float(spec["sound"]["siren_db"]), float(spec["sound"]["siren_low_db"]), float(spec["sound"]["siren_silent_db"])))
		"speak":
			_tick_heli()
			_set_siren(Plan.siren_db(u, float(spec["sound"]["siren_db"]), float(spec["sound"]["siren_low_db"]), float(spec["sound"]["siren_silent_db"])))
		"bomb":
			_tick_bomb(u)
		"flash", "bones":
			_tick_flash(id, u)
		"distant":
			_tick_far(u)


## The show falls silent from now (a skip): no sound, nothing more happens.
func halt() -> void:
	halted = true
	for kind in _snd:
		(_snd[kind] as AudioStreamPlayer).stop()


## A menu is open (the sounds wait) or closed.
func set_paused(on: bool) -> void:
	_paused = on
	for kind in _snd:
		(_snd[kind] as AudioStreamPlayer).stream_paused = on


## Everything the show put in the scene goes and what it hid comes back (the sounds stay built).
func clear() -> void:
	beat = ""
	halted = false
	broken = false
	clock = 0.0
	flash_count = 0
	flash_log.clear()
	bright_log.clear()
	glare_log.clear()
	event_log.clear()
	sound_log.clear()
	rumble_log.clear()
	tilt_deg = 0.0
	boom_at_clock = -1.0
	flee_m = 0.0
	_light_off = false
	_looked_up = false
	_since_flash = 0.0
	_boom_done = false
	for kind in _snd:
		(_snd[kind] as AudioStreamPlayer).stop()
	if bomb != null:
		bomb.visible = false
	if overlay != null:
		overlay.visible = false
		overlay.color.a = 0.0
	_drop_near()
	for entry in _hidden:
		if is_instance_valid(entry["node"]):
			(entry["node"] as Node3D).visible = bool(entry["was"])
	_hidden.clear()
	_pieces_hidden = false
	for entry in _debris_src:
		if is_instance_valid(entry["node"]):
			(entry["node"] as Node3D).visible = bool(entry["was"])
	_debris_src.clear()
	if _visitor_hidden and host.has("visitor"):
		host["visitor"].call(false)
	_visitor_hidden = false
	if far != null and is_instance_valid(far):
		far.release()
	far = null
	if not host.is_empty():
		if _cam_known:
			(host["camera"] as Camera3D).rotation = _cam_base
			for id in _yaw0:
				if host["travelers"].has(id):
					(host["travelers"][id] as Node3D).rotation.y = float(_yaw0[id])  # (they sit the way they sat)
		host["light"].call(true)
		host["gone"].call(false)
		if host.has("clear_pose"):
			host["clear_pose"].call()


# ---- What the camp asks ----

## How many dB the rotor is under its usual loudness while the helicopter flees (0 until it does).
func rotor_db() -> float:
	var h: Dictionary = spec["heli"]
	return Plan.flee_db(flee_m, float(h["db_per_m"]), float(h["floor_db"]))


## True once the helicopter has gone (its rotor is off).
func rotor_gone() -> bool:
	return flee_m >= float((spec["heli"] as Dictionary)["gone_m"]) or beat in ["bomb", "flash", "bones", "distant"]


## The white over the picture now (0..1).
func flash_level() -> float:
	return overlay.color.a if overlay != null and overlay.visible else 0.0


## True while the distant set exists.
func far_on() -> bool:
	return far != null and is_instance_valid(far)


## How many of each thing is live now (the caps hold).
func active_counts() -> Dictionary:
	var bones := 0
	for id in skeletons:
		bones += Skeleton.parts_of(skeletons[id])
	var embers := 0
	for entry in _ember_fly:
		if (entry["node"] as Node3D).visible:
			embers += 1
	return {"bones": bones, "debris": _debris.size(), "embers": embers, "lights": (1 if glare_light != null and glare_light.visible else 0) + (1 if far_on() else 0),
		"flashes": 1 if overlay != null and overlay.visible else 0, "far_nodes": (far as Node).get_child_count() if far_on() else 0}


## Every node of the show now (the near ones and the distant ones), for the tests.
func node_count() -> int:
	return _count(self)


func _count(node: Node) -> int:
	var n := 1
	for child in node.get_children():
		n += _count(child)
	return n


# ---- The warning ----

func _tick_heli() -> void:
	var h: Dictionary = spec["heli"]
	var since := clock - _siren_clock0
	if since >= float(h["light_off_s"]) and not _light_off:
		_light_off = true
		host["light"].call(false)
		_log("light_off")
	var run := maxf(since - float(h["light_off_s"]), 0.0)
	flee_m = float(h["flee_mps"]) * run
	var turn := smoothstep(0.0, 1.0, clampf(run / maxf(float(h["turn_s"]), 0.001), 0.0, 1.0))
	var yaw := atan2(-_flee_dir.z, _flee_dir.x)
	host["pose"].call(_heli0 + _flee_dir * flee_m, lerp_angle(_heli_yaw0, yaw, turn))


## The travelers who sit look at each other (the way their partner is from them), after each_at_s of the siren.
func _tick_look() -> void:
	var look: Dictionary = spec["look"]
	var u := smoothstep(0.0, 1.0, clampf((clock - _siren_clock0 - float(look["each_at_s"])) / maxf(float(look["each_s"]), 0.001), 0.0, 1.0))
	if u > 0.0 and not _has_event("look_each"):
		_log("look_each")
	for id in host["ids"]:
		if bool(host["lying"].call(id)):
			continue
		var partner := _other(String(id))
		var here: Vector3 = (host["travelers"][id] as Node3D).global_position
		var there: Vector3 = (host["travelers"][partner] as Node3D).global_position
		var toward := Vector2(there.x - here.x, there.z - here.z)
		if toward.length() < 0.01:
			continue
		var sitter: Node3D = host["travelers"][id]
		sitter.rotation.y = lerp_angle(float(_yaw0[String(id)]), atan2(-toward.x, -toward.y), u)


## And up: the head tips back (those who can).
func _look_up() -> void:
	if _looked_up:
		return
	_looked_up = true
	_log("look_up")
	var look: Dictionary = (spec["look"] as Dictionary)["up"]
	var pieces: Array = []
	var first_view = host["views"][host["ids"][0]]
	for part in look["parts"]:
		var sides: Array = ["left", "right"] if host["part_pieces"].get(part) is Dictionary else [""]
		for side in sides:
			for piece in first_view.pieces_for(String(part), String(side)):
				pieces.append(piece)
	for id in host["ids"]:
		if not bool(host["lying"].call(id)):
			host["views"][id].look_up(float(look["deg"]), float(look["seconds"]), pieces, _vec3(look["pivot"]))


# ---- The bomb ----

func _tick_bomb(u: float) -> void:
	var b: Dictionary = spec["bomb"]
	var from := _over_fire(_vec3(b["from"]))
	var to := _over_fire(_vec3(b["to"]))
	var power := float(b["ease"])
	var at := Plan.bomb_pos(u, from, to, power)
	var ahead := Plan.bomb_pos(minf(u + 0.02, 1.0), from, to, power)
	var dir := (ahead - at)
	if dir.length() < 0.0001:
		dir = (to - from)
	bomb.global_transform = Transform3D(Basis.looking_at(dir.normalized()) * Basis(Vector3(0.0, 0.0, 1.0), TAU * float(b["roll_hz"]) * u * _beat_s), at)
	tilt_deg = Plan.tilt_deg(u * _beat_s, _beat_s, float(b["tilt_deg"]), float(b["tilt_in_s"]), float(b["tilt_back_s"]))
	var cam: Camera3D = host["camera"]
	cam.rotation = Vector3(_cam_base.x + deg_to_rad(tilt_deg), _cam_base.y, _cam_base.z)


func _build_bomb() -> void:
	var b: Dictionary = spec["bomb"]
	var body: Dictionary = b["body"]
	var r := float(body["radius_m"])
	var length := float(body["length_m"])
	bomb = Node3D.new()
	bomb.name = "Bomb"
	bomb.visible = false
	add_child(bomb)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = _color3(body["color"])
	metal.metallic = 0.5
	metal.roughness = 0.45
	var capsule := CapsuleMesh.new()
	capsule.radius = r
	capsule.height = length
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = capsule
	shell.material_override = metal
	shell.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	bomb.add_child(shell)
	var tail_len := float(body["tail_m"])
	var cone := CylinderMesh.new()
	cone.top_radius = r * 0.4
	cone.bottom_radius = r
	cone.height = tail_len
	cone.radial_segments = 14
	var tail := MeshInstance3D.new()
	tail.name = "Tail"
	tail.mesh = cone
	tail.material_override = metal
	tail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	tail.position = Vector3(0.0, 0.0, length * 0.5 + tail_len * 0.5 - r * 0.5)
	bomb.add_child(tail)
	var fin: Array = body["fin_m"]
	var fin_mesh := BoxMesh.new()
	fin_mesh.size = Vector3(float(fin[0]), float(fin[1]), float(fin[2]))
	for i in 4:
		var holder := Node3D.new()
		holder.name = "Fin%d" % i
		holder.rotation_degrees = Vector3(0.0, 0.0, 90.0 * float(i))
		bomb.add_child(holder)
		var blade := MeshInstance3D.new()
		blade.mesh = fin_mesh
		blade.material_override = metal
		blade.position = Vector3(0.0, r + float(fin[1]) * 0.35, length * 0.5 + tail_len * 0.5 - float(fin[2]) * 0.2)
		holder.add_child(blade)
	var band := StandardMaterial3D.new()
	band.albedo_color = _color3(body["band_color"])
	band.roughness = 0.8
	var ring := CylinderMesh.new()
	ring.top_radius = r * 1.01
	ring.bottom_radius = r * 1.01
	ring.height = float(body["band_m"])
	ring.radial_segments = 14
	for z in body["band_z_m"]:
		var stripe := MeshInstance3D.new()
		stripe.mesh = ring
		stripe.material_override = band
		stripe.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		stripe.position = Vector3(0.0, 0.0, float(z))
		bomb.add_child(stripe)
	var lamp := SphereMesh.new()
	lamp.radius = float(body["lamp_m"])
	lamp.height = float(body["lamp_m"]) * 2.0
	lamp.radial_segments = 8
	lamp.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = _color3(body["lamp_color"])
	var bulb := MeshInstance3D.new()
	bulb.name = "Lamp"
	bulb.mesh = lamp
	bulb.material_override = glow
	bulb.position = Vector3(0.0, 0.0, length * 0.5 + tail_len)
	bomb.add_child(bulb)


# ---- The flash ----

func _begin_flash() -> void:
	_flash_beat_s = _beat_s
	_since_flash = 0.0
	flash_count += 1
	for kind in _snd:  # the sound cuts to silence
		(_snd[kind] as AudioStreamPlayer).stop()
	host["voice_stop"].call()
	_log("flash")
	_log("silence")
	bomb.visible = false
	host["gone"].call(true)
	host["visitor"].call(true)
	_visitor_hidden = true
	(host["camera"] as Camera3D).rotation = _cam_base
	tilt_deg = 0.0
	flash_log.clear()
	bright_log.clear()
	glare_log.clear()
	flash_log.append(1.0)
	bright_log.append(1.0)
	glare_log.append(1.0)
	overlay.visible = true
	overlay.color.a = 1.0
	_build_skeletons()
	_build_glare()
	_set_glare(1.0)


func _tick_flash(id: String, u: float) -> void:
	var f: Dictionary = spec["flash"]
	var since := u * _beat_s if id == "flash" else _flash_beat_s + u * _beat_s
	_since_flash = since
	var white := Plan.flash_level(since, float(f["fade_s"]))
	var glare := Plan.glare_level(since, float(f["glare_s"]))
	overlay.color.a = white
	overlay.visible = white > 0.0005
	_set_glare(glare)
	flash_log.append(white)
	glare_log.append(glare)
	bright_log.append(Plan.brightness(since, float(f["fade_s"]), float(f["glare_s"])))
	var sk: Dictionary = spec["skeleton"]
	if not broken and since >= float(sk["break_s"]):
		_break_apart()
	if not broken:
		for ident in skeletons:
			for entry in skeletons[ident]:
				Skeleton.sync(entry, host["views"][ident])
	else:
		_fly(since - float(sk["break_s"]))


func _build_glare() -> void:
	if dome != null:
		return
	var f: Dictionary = spec["flash"]
	var sphere := SphereMesh.new()
	sphere.radius = float(f["dome_r_m"])
	sphere.height = float(f["dome_r_m"]) * 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_FRONT
	material.albedo_color = _color3(f["glare_color"])
	dome = MeshInstance3D.new()
	dome.name = "Glare"
	dome.mesh = sphere
	dome.material_override = material
	dome.position = Vector3(fire.x, 0.0, fire.y)
	add_child(dome)
	var lc: Dictionary = f["light"]
	glare_light = OmniLight3D.new()
	glare_light.name = "GlareLight"
	glare_light.omni_range = float(lc["range_m"])
	glare_light.light_color = _color3(lc["color"])
	glare_light.shadow_enabled = false
	glare_light.position = Vector3(fire.x, 0.0, fire.y) + _vec3(lc["at"])
	add_child(glare_light)


func _set_glare(level: float) -> void:
	if dome == null:
		return
	var f: Dictionary = spec["flash"]
	var base := _color3(f["glare_color"])
	(dome.material_override as StandardMaterial3D).albedo_color = Color(base.r * level, base.g * level, base.b * level)
	dome.visible = level > 0.0005
	glare_light.light_energy = float((f["light"] as Dictionary)["energy"]) * level
	glare_light.visible = level > 0.0005


# ---- The skeletons ----

func _build_skeletons() -> void:
	var sk: Dictionary = spec["skeleton"]
	if _bone_material == null:
		_bone_material = StandardMaterial3D.new()
		_bone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bone_material.albedo_color = _color3(sk["color"])
		_bone_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var budget := int((spec["caps"] as Dictionary)["bones"])
	var left := budget
	for id in host["ids"]:
		var view = host["views"][id]
		var made: Array[Dictionary] = Skeleton.build(view, sk, _bone_material, _mesh_cache, left)
		left -= Skeleton.parts_of(made)
		skeletons[String(id)] = made
		var keep: Array[Node] = []
		for entry in made:
			keep.append(entry["node"])
		for child in view.root.get_children():  # what the skeleton replaces: every piece, stump and spurt of the body
			if child is Node3D and not keep.has(child):
				_hide(child)
		for child in view.get_children():
			if child != view.root and child is Node3D:
				_hide(child)
	_pieces_hidden = true
	_log("skeleton")


func _hide(node: Node3D) -> void:
	_hidden.append({"node": node, "was": node.visible})
	node.visible = false


## The bones leave their bodies: up and out from the burst, spinning; the seats, the pot and the embers go with them.
func _break_apart() -> void:
	broken = true
	_log("break")
	var sk: Dictionary = spec["skeleton"]
	var centre := Vector3(fire.x, 0.0, fire.y) + _vec3(sk["burst_at"])
	for id in skeletons:
		for entry in skeletons[id]:
			var node: Node3D = entry["node"]
			node.reparent(self, true)
			_launch(node, centre, sk["up_mps"], sk["out_mps"], sk["spin"], float(sk["gravity"]))
	var debris: Array = host["debris"].call()
	var caps: Dictionary = spec["caps"]
	for src in debris:
		if _debris.size() >= int(caps["debris"]):
			break
		var copy := (src as Node3D).duplicate() as Node3D
		add_child(copy)
		copy.global_transform = (src as Node3D).global_transform
		_debris_src.append({"node": src, "was": (src as Node3D).visible})
		(src as Node3D).visible = false
		_debris.append(copy)
		var d: Dictionary = spec["debris"]
		_launch(copy, centre, d["up_mps"], d["out_mps"], d["spin"], float(sk["gravity"]))
	_launch_embers(centre)


func _launch(node: Node3D, centre: Vector3, up: Array, out: Array, spin: Array, gravity: float) -> void:
	var at := node.global_position
	var away := Vector3(at.x - centre.x, 0.0, at.z - centre.z)
	if away.length() < 0.05:
		away = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
	away = away.normalized() * _rng.randf_range(float(out[0]), float(out[1]))
	var axis := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
	if axis.length() < 0.1:
		axis = Vector3.UP
	_flight.append({"node": node, "p0": at, "v0": away + Vector3(0.0, _rng.randf_range(float(up[0]), float(up[1])), 0.0),
		"axis": axis.normalized(), "w": _rng.randf_range(float(spin[0]), float(spin[1])) * (1.0 if _rng.randf() < 0.5 else -1.0),
		"q0": node.global_transform.basis, "g": gravity})


func _launch_embers(centre: Vector3) -> void:
	var e: Dictionary = spec["embers"]
	if _embers.is_empty():
		var mesh := SphereMesh.new()
		mesh.radius = float(e["size_m"])
		mesh.height = float(e["size_m"]) * 2.0
		mesh.radial_segments = 6
		mesh.rings = 3
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = _color3(e["color"])
		for i in mini(int(e["count"]), int((spec["caps"] as Dictionary)["embers"])):
			var node := MeshInstance3D.new()
			node.name = "Ember%d" % i
			node.mesh = mesh
			node.material_override = material
			node.visible = false
			add_child(node)
			_embers.append(node)
	_ember_fly.clear()
	for node in _embers:
		node.global_position = Vector3(fire.x, 0.25, fire.y) + Vector3(_rng.randf_range(-0.4, 0.4), 0.0, _rng.randf_range(-0.4, 0.4))
		node.visible = true
		var away := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized() * _rng.randf_range(float((e["out_mps"] as Array)[0]), float((e["out_mps"] as Array)[1]))
		_ember_fly.append({"node": node, "p0": node.global_position, "v0": away + Vector3(0.0, _rng.randf_range(float((e["up_mps"] as Array)[0]), float((e["up_mps"] as Array)[1])), 0.0)})


## Where everything that flies is `t` seconds after the break (a closed form: the same at any step).
func _fly(t: float) -> void:
	var tt := maxf(t, 0.0)
	for entry in _flight:
		var node: Node3D = entry["node"]
		if not is_instance_valid(node):
			continue
		var g := float(entry["g"])
		var p := (entry["p0"] as Vector3) + (entry["v0"] as Vector3) * tt + Vector3(0.0, -0.5 * g * tt * tt, 0.0)
		node.global_transform = Transform3D(Basis(entry["axis"], float(entry["w"]) * tt) * (entry["q0"] as Basis), p)
	var e: Dictionary = spec["embers"]
	for entry in _ember_fly:
		var node: Node3D = entry["node"]
		var g := float(e["gravity"])
		node.global_position = (entry["p0"] as Vector3) + (entry["v0"] as Vector3) * tt + Vector3(0.0, -0.5 * g * tt * tt, 0.0)


## The bones, debris and glare are freed (the cut, or a restart).
func _drop_near() -> void:
	for id in skeletons:
		for entry in skeletons[id]:
			if is_instance_valid(entry["node"]):
				(entry["node"] as Node).queue_free()
	skeletons.clear()
	_flight.clear()
	for node in _debris:
		if is_instance_valid(node):
			node.queue_free()
	_debris.clear()
	for node in _embers:
		node.visible = false
	_ember_fly.clear()
	if dome != null:
		dome.queue_free()
		dome = null
	if glare_light != null:
		glare_light.queue_free()
		glare_light = null
	if overlay != null:
		overlay.visible = false


# ---- The distant view ----

func _cut_to_far() -> void:
	_log("cut")
	_drop_near()
	overlay.visible = false
	(host["camera"] as Camera3D).rotation = _cam_base
	var far_spec: Dictionary = (spec["far"] as Dictionary).duplicate(true)
	far_spec["seconds"] = _beat_s
	far = Far.new()
	add_child(far)
	far.setup(far_spec, {"sky": host["sky"], "caps": spec["caps"], "restore_camera": host["restore_camera"]}, _vec3(far_spec["origin_m"]))
	far.begin()
	_boom_done = false
	_log("far_begin")


func _tick_far(u: float) -> void:
	if not far_on():
		return
	var t := u * _beat_s
	var f: Dictionary = spec["far"]
	var boom_at := float(f["boom_at_s"])
	var since := t - boom_at
	if not _boom_done and since >= 0.0:
		_boom_done = true
		boom_at_clock = clock
		_play("boom")
		_log("boom")
	var sh: Dictionary = spec["shake"]
	var lights := 1.0 if since < 0.0 else Plan.lights_level(since, f["lights"])
	far.apply(t, Plan.shake(since, float(sh["amp_deg"]), float(sh["decay_s"])), lights)
	if _boom_done and since < float((spec["rumble"] as Dictionary)["seconds"]):
		var r: Dictionary = spec["rumble"]
		var due := int(floor(since / maxf(float(r["every_s"]), 0.01)))
		if due >= rumble_log.size():
			var strength := float(r["strength"]) * (1.0 - clampf(since / float(r["seconds"]), 0.0, 1.0) * float(r["fade"]))
			rumble_log.append(strength)
			host["rumble"].call(strength, int(r["ms"]))
	if since >= float(f["lights"][f["lights"].size() - 1][0]) and not _has_event("lights_out"):
		_log("lights_out")


# ---- Sound ----

func _build_sound() -> void:
	var s: Dictionary = spec["sound"]
	_snd["siren"] = _make_player("Siren", SfxFiles.stream("siren", sfx, Callable(self, "_made_siren"), true), float(s["siren_db"]))
	_snd["whistle"] = _make_player("Whistle", SfxFiles.stream("bomb_fall", sfx, Callable(self, "_made_whistle")), float(s["whistle_db"]))
	_snd["boom"] = _make_player("Boom", SfxFiles.stream("nuke_boom", sfx, Callable(self, "_made_boom")), float(s["boom_db"]))


func _made_siren() -> AudioStream:
	return _cached("siren")


func _made_whistle() -> AudioStream:
	return _cached("whistle")


func _made_boom() -> AudioStream:
	return _cached("boom")


## A made sound, built the first time and kept (they are the same every time for the same data).
func _cached(key: String) -> AudioStream:
	var s: Dictionary = spec["sound"]
	var tag := "%s%s" % [key, str(s.hash())]
	if not _made.has(tag):
		match key:
			"siren":
				_made[tag] = Sound.make_siren(s)
			"whistle":
				_made[tag] = Sound.make_whistle(s)
			_:
				_made[tag] = Sound.make_boom(s)
	return _made[tag]


func _make_player(node_name: String, stream: AudioStream, db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = Settings.BUS_SFX
	player.stream = stream
	player.volume_db = db
	add_child(player)
	return player


func _play(kind: String) -> void:
	var player: AudioStreamPlayer = _snd[kind]
	sound_log.append({"kind": kind, "t": clock})
	if not Music.skips_playback():
		player.play()
	player.stream_paused = _paused


func _stop(kind: String) -> void:
	(_snd[kind] as AudioStreamPlayer).stop()


func _set_siren(db: float) -> void:
	(_snd["siren"] as AudioStreamPlayer).volume_db = db


# ---- Small things ----

func _log(what: String) -> void:
	event_log.append({"t": clock, "what": what})


func _has_event(what: String) -> bool:
	for e in event_log:
		if String(e["what"]) == what:
			return true
	return false


func _other(id: String) -> String:
	for other in host["ids"]:
		if String(other) != id:
			return String(other)
	return id


func _over_fire(offset: Vector3) -> Vector3:
	return Vector3(fire.x + offset.x, offset.y, fire.y + offset.z)


static func _color3(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
