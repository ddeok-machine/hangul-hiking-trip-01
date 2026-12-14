extends RefCounted
## One death cutscene of the disaster scene (D3b), placeholder primitives only. Built from the
## disaster block's scene.cutscenes (a kind's numbers, the shared groups and steam recipe); the
## scene steps it with tick(delta) (a fixed-step walk by hand, no tweens), so nothing depends on
## the frame rate. The camera pushes in on the traveler from the scene's home view.
##
## Kinds (each fatal word names one in the data): "char_crack" (the head chars, orange seams crack
## open, steam, a hold, the body topples), "decapitate_roll" (the head pops off, rebounds twice,
## rolls into the crater; a blood fountain from the neck; the body stands a beat, then falls) and
## "hole_fold" (a blood burst, the belly goes and the crater glows through the gap, the head looks
## down, the upper body folds forward at the waist, the legs buckle).
##
## tick() returns the events that fell in the step: "pop", "bounce_1", "bounce_2", "roll",
## "crater", "gone", "collapse", "cracked", "topple", "hole", "fold", "drop" and finally "done".

const HitFx := preload("res://scenes/foraging/hit_fx.gd")
const SteamSound := preload("res://scenes/foraging/steam_sound.gd")
const Traveler := preload("res://scenes/foraging/traveler.gd")

const SUBSTEP := 1.0 / 60.0  ## the head's physics step

var kind := ""
var cfg: Dictionary = {}  ## the kind's numbers
var time := 0.0
var duration := 0.0
var is_done := false
var fired: Array[String] = []
## Where the camera looks now (the scene hands it to the ending, which eases the camera home).
var last_look := Vector3.ZERO
var hiss_count := 0
## char_crack: the glowing seams; decapitate_roll: the head and its state; hole_fold: the rigs.
var seams: Array[MeshInstance3D] = []
var head_rig: Node3D
var head_phase := ""  ## "", "air", "roll", "sink" or "gone"
var head_bounces := 0
var fountain_pulses := 0
var upper_rig: Node3D
var lower_rig: Node3D
var head_tilt_rig: Node3D

var _all: Dictionary
var _host: Node3D
var _view: Node3D
var _camera: Camera3D
var _gore: Dictionary
var _rng: RandomNumberGenerator
var _anchor := Vector3.ZERO
var _home_pos := Vector3.ZERO
var _home_look := Vector3.ZERO
var _crater_center := Vector3.ZERO
var _crater_radius := 1.0
var _out: Array[String] = []
var _groups: Dictionary
# char_crack
var _char_names: Array = []
var _seam_basis: Array[Basis] = []
var _glow_light: OmniLight3D
var _steam: CPUParticles3D
# decapitate_roll
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _base_basis := Basis.IDENTITY
var _spin := Basis.IDENTITY
var _scale := 1.0
var _ground_y := 0.0
var _sink_t := 0.0
var _trail_t := 0.0
var _fountain_t := 0.0
var _fountain_left := 0.0
# hole_fold
var _hole_glow: MeshInstance3D


## `kind_id` is a key of scene.cutscenes.kinds; `all_cfg` is scene.cutscenes. `ctx`: host (the
## scene, a Node3D at the origin), view (the BodyView), camera, camera_pos and camera_look (its
## home), anchor (the traveler's feet), gore (foraging.gore_placeholder), rng, crater_center and
## crater_radius.
func _init(kind_id: String, all_cfg: Dictionary, ctx: Dictionary) -> void:
	kind = kind_id
	_all = all_cfg
	_groups = all_cfg["groups"]
	cfg = all_cfg["kinds"][kind_id]
	_host = ctx["host"]
	_view = ctx["view"]
	_camera = ctx["camera"]
	_gore = ctx["gore"]
	_rng = ctx["rng"]
	_anchor = ctx["anchor"]
	_home_pos = ctx["camera_pos"]
	_home_look = ctx["camera_look"]
	_crater_center = ctx["crater_center"]
	_crater_radius = float(ctx["crater_radius"])
	last_look = _home_look
	var fall_s: float = _view.fall_seconds()
	match kind:
		"char_crack":
			_setup_char()
			duration = _char_topple_time() + fall_s + float(cfg["end_pad_s"])
		"decapitate_roll":
			duration = maxf(float(cfg["seconds"]), float(cfg["pop_at_s"]) + float(cfg["stand_beat_s"]) + fall_s)
		"hole_fold":
			duration = float(cfg["fold_at_s"]) + float(cfg["fold_s"]) + float(cfg["drop_s"]) + float(cfg["end_pad_s"])
		_:
			push_error("unknown cutscene kind '%s'" % kind)


## Advances by `delta` seconds; returns the events that fell inside it, in order.
func tick(delta: float) -> Array[String]:
	_out = []
	if is_done:
		return _out
	time += delta
	_step_camera()
	match kind:
		"char_crack":
			_tick_char()
		"decapitate_roll":
			_tick_decap(delta)
		"hole_fold":
			_tick_hole()
	if time >= duration:
		is_done = true
		if head_rig != null and head_phase != "gone":
			head_rig.visible = false  # never leaves a head lying about
		_fire("done")
	return _out


func has_fired(event: String) -> bool:
	return fired.has(event)


func _fire(event: String) -> bool:
	if fired.has(event):
		return false
	fired.append(event)
	_out.append(event)
	return true


## The camera eases from its home view to the kind's close view over camera.push_s.
func _step_camera() -> void:
	var cam: Dictionary = cfg["camera"]
	var u := smoothstep(0.0, 1.0, time / maxf(float(cam["push_s"]), 0.001))
	var to_pos := _anchor + _vec3(cam["offset"])
	var to_look := _anchor + _vec3(cam["look"])
	last_look = _home_look.lerp(to_look, u)
	_camera.look_at_from_position(_home_pos.lerp(to_pos, u), last_look)


# ---- char_crack (head) ----

func _char_topple_time() -> float:
	return float(cfg["seam_start_s"]) + float(cfg["seam_stagger_s"]) * (int(cfg["seam_count"]) - 1) + float(cfg["seam_open_s"]) + float(cfg["hold_s"])


func _char_cracked_time() -> float:
	return _char_topple_time() - float(cfg["hold_s"])


func _setup_char() -> void:
	_char_names = []
	for piece_name in _groups["head"]:
		if _view.piece_visible(piece_name):
			_char_names.append(piece_name)
	var head_at := _vec3(_view.cfg["pieces"]["head"]["at"])
	var radius := float(cfg["head_radius_m"])
	var len_range: Array = cfg["seam_len_m"]
	for i in int(cfg["seam_count"]):
		# A strip lying on the sphere's front half: its normal n, a random direction t along it.
		var n := Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.7, 0.95), _rng.randf_range(-1.0, -0.15)).normalized()
		var t := n.cross(Vector3.UP)
		if t.length() < 0.1:
			t = Vector3.RIGHT
		t = t.normalized().rotated(n, _rng.randf() * TAU)
		var box := BoxMesh.new()
		box.size = Vector3(_rng.randf_range(float(len_range[0]), float(len_range[1])), float(cfg["seam_thick_m"]), float(cfg["seam_width_m"]))
		var seam := MeshInstance3D.new()
		seam.name = "Seam%d" % i
		seam.mesh = box
		seam.material_override = glow_material(_color(cfg["seam_color"]), float(cfg["seam_energy"]))
		var basis := Basis(t, n, t.cross(n))
		seam.position = head_at + n * (radius + 0.004)
		seam.basis = basis * Basis.from_scale(Vector3(0.0001, 1.0, 1.0))
		seam.visible = false
		_view.root.add_child(seam)
		seams.append(seam)
		_seam_basis.append(basis)
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = _color(cfg["seam_color"])
	_glow_light.light_energy = 0.0
	_glow_light.omni_range = float(cfg["glow"]["range_m"])
	_glow_light.position = head_at
	_view.root.add_child(_glow_light)
	_steam = steam(_view.root, head_at + Vector3.UP * float(cfg["steam_above_m"]), _all["steam"], true)
	_steam.emitting = false


func _tick_char() -> void:
	var darken := clampf(time / maxf(float(cfg["darken_s"]), 0.001), 0.0, 1.0)
	_view.set_overlay(_char_names, _color(cfg["char_color"]), darken)
	var start := float(cfg["seam_start_s"])
	for i in seams.size():
		var u := clampf((time - start - float(cfg["seam_stagger_s"]) * i) / maxf(float(cfg["seam_open_s"]), 0.001), 0.0, 1.0)
		seams[i].visible = u > 0.0
		seams[i].basis = _seam_basis[i] * Basis.from_scale(Vector3(maxf(u, 0.0001), 1.0, 1.0))
	_glow_light.light_energy = float(cfg["glow"]["energy"]) * clampf((time - start) / maxf(_char_cracked_time() - start, 0.001), 0.0, 1.0)
	if time >= float(cfg["steam_start_s"]) and _fire("steam"):
		_steam.emitting = true
	if time >= _char_cracked_time():
		_fire("cracked")
	if time >= _char_topple_time() and _fire("topple"):
		_view.fall()


# ---- decapitate_roll (neck) ----

func _tick_decap(delta: float) -> void:
	var pop_at := float(cfg["pop_at_s"])
	if time >= pop_at and _fire("pop"):
		_pop_head()
	if head_phase != "":
		var left := delta
		while left > 0.0:
			var dt := minf(left, SUBSTEP)
			_head_step(dt)
			left -= dt
		_place_head()
		_trail_t += delta
		if _trail_t >= float(cfg["trail_interval_s"]) and head_phase != "gone":
			_trail_t = 0.0
			HitFx.blood(_host, _gore, _pos, float(cfg["trail_strength"]))
	if head_phase != "":
		_tick_fountain(delta)
	if time >= pop_at + float(cfg["stand_beat_s"]) and head_phase != "" and _fire("collapse"):
		_view.fall()


## The head and the face pieces on it leave the body as one rig in world space.
func _pop_head() -> void:
	var radius := float(cfg["head_radius_m"])
	var head_world: Vector3 = _view.root.to_global(_vec3(_view.cfg["pieces"]["head"]["at"]))
	head_rig = Node3D.new()
	head_rig.name = "HeadRig"
	_host.add_child(head_rig)
	_base_basis = _view.root.global_transform.basis.orthonormalized()
	head_rig.global_transform = Transform3D(_base_basis, head_world)
	for node in _view.group_nodes(_groups["head"]):
		node.reparent(head_rig, true)
	var cap: Dictionary = cfg["cap"]
	_view.add_cap("neck", _vec3(cap["at"]), float(cap["radius_m"]))
	HitFx.blood(_host, _gore, _view.root.to_global(_vec3(cap["at"])), float(cfg["pop_blood"]))
	_pos = head_world
	_vel = _vec3(cfg["launch"])
	head_phase = "air"
	_fountain_left = float(cfg["fountain_s"])
	_ground_y = _anchor.y + radius



func _head_step(dt: float) -> void:
	var gravity := float(cfg["gravity"])
	match head_phase:
		"air":
			_vel.y -= gravity * dt
			_pos += _vel * dt
			_spin = Basis(Vector3(1.0, 0.0, 0.3).normalized(), deg_to_rad(float(cfg["spin_deg_s"])) * dt) * _spin
			if _pos.y <= _ground_y and _vel.y < 0.0:
				_pos.y = _ground_y
				if head_bounces < int(cfg["bounce_count"]):
					head_bounces += 1
					_vel.y = -_vel.y * float(cfg["bounce"])
					_vel.x *= float(cfg["bounce_drag"])
					_vel.z *= float(cfg["bounce_drag"])
					HitFx.blood(_host, _gore, _pos, float(cfg["bounce_blood"]))
					_fire("bounce_%d" % head_bounces)
				else:
					var toward := Vector3(_crater_center.x - _pos.x, 0.0, _crater_center.z - _pos.z).normalized()
					_vel = toward * float(cfg["roll_mps"])
					head_phase = "roll"
					_fire("roll")
		"roll":
			_pos += Vector3(_vel.x, 0.0, _vel.z) * dt
			_roll_spin(dt)
			if Vector2(_pos.x - _crater_center.x, _pos.z - _crater_center.z).length() <= _crater_radius - float(cfg["edge_m"]):
				head_phase = "sink"
				_sink_t = 0.0
				steam(_host, _pos, _all["steam"], false)
				hiss_count += 1
				play_hiss(_host)
				_fire("crater")
		"sink":
			_sink_t += dt
			_pos += Vector3(_vel.x, 0.0, _vel.z) * dt
			_roll_spin(dt)
			var u := clampf(_sink_t / maxf(float(cfg["sink_s"]), 0.001), 0.0, 1.0)
			_pos.y = lerpf(_ground_y, _ground_y - float(cfg["sink_depth_m"]), u)
			_scale = lerpf(1.0, float(cfg["sink_scale"]), u)
			if u >= 1.0:
				head_phase = "gone"
				head_rig.visible = false
				_fire("gone")


## The head turns as it rolls without slipping: angular speed = speed / radius, about up x direction.
func _roll_spin(dt: float) -> void:
	var flat := Vector3(_vel.x, 0.0, _vel.z)
	if flat.length() < 0.001:
		return
	var axis := Vector3.UP.cross(flat.normalized())
	_spin = Basis(axis, flat.length() / float(cfg["head_radius_m"]) * dt) * _spin


func _place_head() -> void:
	if head_rig == null or head_phase == "gone":
		return
	head_rig.global_transform = Transform3D((_spin * _base_basis) * Basis.from_scale(Vector3.ONE * _scale), _pos)


## A blood burst from the neck cap every fountain_interval_s for fountain_s (it follows the body).
func _tick_fountain(delta: float) -> void:
	if _fountain_left <= 0.0:
		return
	var spent := minf(delta, _fountain_left)
	_fountain_left -= spent
	_fountain_t += spent
	var cap_at: Vector3 = _view.root.to_global(_vec3(cfg["cap"]["at"]))
	while _fountain_t >= float(cfg["fountain_interval_s"]):
		_fountain_t -= float(cfg["fountain_interval_s"])
		fountain_pulses += 1
		HitFx.blood(_host, _gore, cap_at, float(cfg["fountain_strength"]))


# ---- hole_fold (belly) ----

func _tick_hole() -> void:
	if time >= float(cfg["hole_at_s"]) and _fire("hole"):
		_make_hole()
	if upper_rig == null:
		return
	var look_u := clampf((time - float(cfg["look_at_s"])) / maxf(float(cfg["look_s"]), 0.001), 0.0, 1.0)
	head_tilt_rig.rotation.x = -deg_to_rad(float(cfg["head_tilt_deg"])) * smoothstep(0.0, 1.0, look_u)  # the front is -z: negative looks down
	var fold_at := float(cfg["fold_at_s"])
	var fold_u := clampf((time - fold_at) / maxf(float(cfg["fold_s"]), 0.001), 0.0, 1.0)
	upper_rig.rotation.x = -deg_to_rad(float(cfg["fold_deg"])) * fold_u * fold_u  # forward, speeding up
	if time >= fold_at and _fire("fold_start"):
		_hole_glow.visible = false  # the upper body leaves the gap
	var drop_at := fold_at + float(cfg["fold_s"])
	if time >= drop_at:
		_fire("fold")
	var drop_u := clampf((time - drop_at) / maxf(float(cfg["drop_s"]), 0.001), 0.0, 1.0)
	lower_rig.scale.y = lerpf(1.0, float(cfg["buckle_scale"]), drop_u * drop_u)
	upper_rig.position.y = float(cfg["pivot_y"]) * lower_rig.scale.y
	if time >= drop_at + float(cfg["drop_s"]) and _fire("drop"):
		HitFx.blood(_host, _gore, _view.root.to_global(Vector3(0.0, 0.2, -0.1)), float(cfg["drop_blood"]))


## The belly goes with a burst, the crater glows through the gap, and the body is cut into three
## rigs: the lower body (it buckles), the upper body (it folds at the waist) and the head (it looks).
func _make_hole() -> void:
	_view.remove_part("belly", "")
	HitFx.blood(_host, _gore, _view.joint_world("belly"), float(cfg["hole_blood"]))
	var glow_cfg: Dictionary = cfg["hole_glow"]
	var quad := BoxMesh.new()
	quad.size = _vec3(glow_cfg["size"])
	_hole_glow = MeshInstance3D.new()
	_hole_glow.name = "HoleGlow"
	_hole_glow.mesh = quad
	_hole_glow.material_override = glow_material(_color(glow_cfg["color"]), float(glow_cfg["energy"]))
	_hole_glow.position = _vec3(glow_cfg["at"])
	_view.root.add_child(_hole_glow)
	var pivot_y := float(cfg["pivot_y"])
	lower_rig = Node3D.new()
	lower_rig.name = "LowerRig"
	_view.root.add_child(lower_rig)
	for node in _view.group_nodes(_groups["lower"]):
		node.reparent(lower_rig, true)
	upper_rig = Node3D.new()
	upper_rig.name = "UpperRig"
	_view.root.add_child(upper_rig)
	upper_rig.position = Vector3(0.0, pivot_y, 0.0)
	for node in _view.group_nodes(_groups["upper"], pivot_y):
		node.reparent(upper_rig, true)
	head_tilt_rig = Node3D.new()
	head_tilt_rig.name = "HeadRig"
	_view.root.add_child(head_tilt_rig)
	head_tilt_rig.position = _vec3(cfg["head_at"])
	for node in _view.group_nodes(_groups["head"]):
		node.reparent(head_tilt_rig, true)
	head_tilt_rig.reparent(upper_rig, true)


# ---- Shared helpers (the ending uses them too) ----

## A puff of steam or smoke under `parent` at `at` (parent space), from a recipe like
## scene.cutscenes.steam. `continuous` keeps emitting; otherwise it is one shot and frees itself.
static func steam(parent: Node3D, at: Vector3, recipe: Dictionary, continuous: bool) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.name = "Steam"
	puff.amount = int(recipe["amount"])
	puff.lifetime = float(recipe["lifetime"])
	puff.one_shot = not continuous
	puff.emitting = true
	puff.explosiveness = 0.0 if continuous else 0.6
	puff.direction = Vector3.UP
	puff.spread = float(recipe["spread"])
	puff.initial_velocity_min = float(recipe["speed"][0])
	puff.initial_velocity_max = float(recipe["speed"][1])
	puff.gravity = Vector3(0.0, float(recipe["rise"]), 0.0)  # it rises
	puff.scale_amount_min = float(recipe["scale"][0])
	puff.scale_amount_max = float(recipe["scale"][1])
	var tint: Array = recipe["color"]
	puff.color = Color(float(tint[0]), float(tint[1]), float(tint[2]), float(tint[3]))
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.9))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	puff.color_ramp = fade
	var ball := SphereMesh.new()
	ball.radius = float(recipe["radius_m"])
	ball.height = 2.0 * float(recipe["radius_m"])
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	ball.material = material
	puff.mesh = ball
	if not continuous:
		var cleanup := Timer.new()
		cleanup.wait_time = float(recipe["lifetime"]) * 2.0
		cleanup.one_shot = true
		cleanup.autostart = true
		cleanup.timeout.connect(puff.queue_free)
		puff.add_child(cleanup)
	parent.add_child(puff)
	puff.position = at
	return puff


## The foraging "tsss" as a hiss. Skipped when there is no audio output (headless).
static func play_hiss(host: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var player := hiss_player()
	player.finished.connect(player.queue_free)
	host.add_child(player)
	player.play()


## The hiss's player, on the SFX bus (not yet in the tree).
static func hiss_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = "HissPlayer"
	player.stream = SteamSound.make()
	player.bus = Settings.BUS_SFX
	return player


static func glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _color(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
