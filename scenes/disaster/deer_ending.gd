extends RefCounted
## What follows a death cutscene or a slump in the disaster scene (D3b, solo): the ash thickens,
## the white deer emerges from the smoke, leaps and eats the traveler, the screen dims (the death
## beat) and the scene asks to restart. Built from scene.ending and the foraging monster.
##
## D4-ii (co-op): `ctx.mirror` -1 makes the deer come from the right (the outer side of P2);
## `ctx.extra` lists more bodies eaten in the same bite (both travelers down or dead); `ctx.live`,
## a standing traveler, makes it the partner ending: after the bite the deer turns on them, lunges
## and tears them apart (scene.ending.partner), the body falls, and only then the death beat.
##
## Reused from foraging: Deer (the placeholder white deer), KillTimeline (the leap, the bite and
## the aftermath; its second hit is ignored, there is one bite), HitFx.blood / color /
## make_dim / dim_alpha and gore.death_beat (the dim and its length).
##
## tick() returns the events of the step: "deer" (it appears), "leap", "eaten", then with a live
## traveler "lunge", "tear" (one piece torn off), "dead" (the head is gone, the body falls), and
## "beat" (the dim starts) and "restart" (the beat is over).

const Deer := preload("res://scenes/foraging/deer.gd")
const KillTimeline := preload("res://scenes/foraging/kill_timeline.gd")
const HitFx := preload("res://scenes/foraging/hit_fx.gd")
const Cutscene := preload("res://scenes/disaster/cutscene.gd")

var cfg: Dictionary = {}  ## scene.ending
var monster: Dictionary = {}  ## foraging.monster
var time := 0.0
## "ash" (smoke and thickening ash), "emerge" (the deer walks out), "kill" (leap, bite, chew),
## then with a live traveler "turn", "lunge", "tear" and "drop"; "beat" (the dim) or "done".
var phase := "ash"
var deer: Node3D
var kill: RefCounted
var eaten := false
var ash_rect: ColorRect
var dim: ColorRect
var smoke: CPUParticles3D
## The partner ending: the parts torn off the live traveler, in order ("arm:left", "head"), and
## the ones skipped because they were gone already.
var torn: Array[String] = []
var skipped: Array[String] = []

var _host: Node3D
var _view: Node3D
var _camera: Camera3D
var _gore: Dictionary
var _anchor := Vector3.ZERO
var _mirror := 1.0
var _extra: Array = []
var _live: Dictionary = {}
var _partner: Dictionary = {}
var _from_pos := Vector3.ZERO
var _from_look := Vector3.ZERO
var _home_pos := Vector3.ZERO
var _home_look := Vector3.ZERO
var _beat_left := -1.0
var _chew_t := 0.0
var _out: Array[String] = []
var _phase_t := 0.0
var _turn_yaw := 0.0
var _lunge_from := Vector3.ZERO
var _tear_i := 0
var _tear_wait := 0.0


## `ctx`: host, view (the BodyView), camera, anchor (the traveler's feet), gore, camera_from_pos /
## camera_from_look (where the camera is now), camera_pos / camera_look (its home); optional
## mirror, extra ([{view, anchor}]) and live ({view, anchor, pool: Callable(at: Vector3)}).
func _init(ending_cfg: Dictionary, monster_cfg: Dictionary, ctx: Dictionary) -> void:
	cfg = ending_cfg
	monster = monster_cfg
	_host = ctx["host"]
	_view = ctx["view"]
	_camera = ctx["camera"]
	_gore = ctx["gore"]
	_anchor = ctx["anchor"]
	_mirror = float(ctx.get("mirror", 1.0))
	_extra = ctx.get("extra", [])
	_live = ctx.get("live", {})
	_partner = cfg.get("partner", {})
	_from_pos = ctx["camera_from_pos"]
	_from_look = ctx["camera_from_look"]
	_home_pos = ctx["camera_pos"]
	_home_look = ctx["camera_look"]
	var layer := CanvasLayer.new()
	layer.name = "Ash"
	layer.layer = int(cfg["ash"]["layer"])
	ash_rect = ColorRect.new()
	ash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tint: Array = cfg["ash"]["color"]
	ash_rect.color = Color(float(tint[0]), float(tint[1]), float(tint[2]), 0.0)
	layer.add_child(ash_rect)
	_host.add_child(layer)
	smoke = Cutscene.steam(_host, _deer_from(), cfg["smoke"], true)
	kill = KillTimeline.new(monster)


func has_live() -> bool:
	return not _live.is_empty()


func tick(delta: float) -> Array[String]:
	_out = []
	if phase == "done":
		return _out
	time += delta
	_step_camera()
	ash_rect.color.a = float(cfg["ash"]["alpha"]) * smoothstep(0.0, 1.0, time / maxf(float(cfg["ash"]["seconds"]), 0.001))
	match phase:
		"ash":
			if time >= float(cfg["deer_at_s"]):
				phase = "emerge"
				deer = Deer.new()
				deer.setup(monster)
				_host.add_child(deer)
				_place_emerging()
				_out.append("deer")
		"emerge":
			_place_emerging()
			if time >= float(cfg["deer_at_s"]) + float(cfg["emerge_s"]):
				phase = "kill"
				kill.start()
				_out.append("leap")
				_place_deer()
		"kill":
			for event in kill.tick(delta):
				match event:
					"hit_0":
						_eat()
					"done":
						if has_live():
							_begin_turn()
						else:
							_begin_beat()
			if phase == "kill":
				_place_deer()
		"turn":
			_chew(delta)
			_phase_t += delta
			var u := clampf(_phase_t / maxf(float(_partner["turn_s"]), 0.001), 0.0, 1.0)
			deer.rotation.y = lerp_angle(_turn_yaw, _live_yaw(deer.global_position), smoothstep(0.0, 1.0, u))
			if u >= 1.0:
				phase = "lunge"
				_phase_t = 0.0
				_lunge_from = deer.global_position
		"lunge":
			_phase_t += delta
			var u := clampf(_phase_t / maxf(float(_partner["lunge_s"]), 0.001), 0.0, 1.0)
			var lift := 4.0 * u * (1.0 - u) * float(_partner["lunge_arc_m"])
			deer.global_position = _lunge_from.lerp(_live_landing(), u) + Vector3(0.0, lift, 0.0)
			deer.rotation.y = _live_yaw(deer.global_position)
			if u >= 1.0:
				phase = "tear"
				_tear_wait = 0.0
				_out.append("lunge")
				_step_tear(0.0)
		"tear":
			_step_tear(delta)
		"drop":
			_phase_t += delta
			deer.rotation.x = 0.0
			if _phase_t >= (_live["view"] as Node3D).fall_seconds() + float(_partner["drop_hold_s"]):
				_begin_beat()
		"beat":
			_chew(delta)
			_beat_left -= delta
			dim.color.a = HitFx.dim_alpha(_gore, _beat_left)
			if _beat_left <= 0.0:
				phase = "done"
				_out.append("restart")
	return _out


func _begin_beat() -> void:
	phase = "beat"
	dim = HitFx.make_dim(_host)
	_beat_left = float(_gore["death_beat"])
	_out.append("beat")


## The camera goes from where the cutscene left it back to the scene's home view.
func _step_camera() -> void:
	var u := smoothstep(0.0, 1.0, time / maxf(float(cfg["camera_back_s"]), 0.001))
	_camera.look_at_from_position(_from_pos.lerp(_home_pos, u), _from_look.lerp(_home_look, u))


func _deer_from() -> Vector3:
	var from := _vec3(cfg["deer_from"])
	return _anchor + Vector3(from.x * _mirror, from.y, from.z)


## Where the deer lands: `standoff` metres toward the side it came from (like foraging).
func landing() -> Vector3:
	return _anchor + Vector3(-float(monster["standoff"]) * _mirror, 0.0, 0.0)


## It walks out of the smoke: from deer_from + emerge_back to deer_from, facing the landing.
func _place_emerging() -> void:
	var u := clampf((time - float(cfg["deer_at_s"])) / maxf(float(cfg["emerge_s"]), 0.001), 0.0, 1.0)
	var back := _vec3(cfg["emerge_back"])
	var from := _deer_from() + Vector3(back.x * _mirror, back.y, back.z)
	_set_deer(from.lerp(_deer_from(), u), landing() - _deer_from(), 0.0)


## The leap onto the traveler (an arc, like the foraging kill), then it stays and chews.
func _place_deer() -> void:
	var progress: float = kill.leap_progress()
	var from := _deer_from()
	var lift := 4.0 * progress * (1.0 - progress) * float(monster["arc_height"])
	_set_deer(from.lerp(landing(), progress) + Vector3(0.0, lift, 0.0), landing() - from, 0.0)
	if eaten:
		_chew(0.0)


func _set_deer(at: Vector3, heading: Vector3, pitch: float) -> void:
	deer.global_position = at
	deer.rotation = Vector3(pitch, atan2(-heading.x, -heading.z), 0.0)


## Its head dips and rises while it eats (the deer faces -z; a negative turn about x bows).
func _chew(delta: float) -> void:
	_chew_t += delta
	var dip := 0.5 + 0.5 * sin(_chew_t * float(cfg["chew_hz"]) * TAU)
	deer.rotation.x = -deg_to_rad(float(cfg["chew_deg"])) * dip


## The bite: a big blood burst, the red flash, and the body is gone (eaten); the pools stay. Any
## other body (`extra`: both travelers down or dead) goes in the same bite.
func _eat() -> void:
	eaten = true
	HitFx.blood(_host, _gore, _anchor + Vector3(0.0, float(cfg["bite_height_m"]), 0.0), float(monster["burst_strength"]))
	_view.flash(HitFx.color(_gore, "tint_color"), float(monster["tint_seconds"]))
	_view.root.visible = false
	for other in _extra:
		var view: Node3D = other["view"]
		HitFx.blood(_host, _gore, (other["anchor"] as Vector3) + Vector3(0.0, float(cfg["bite_height_m"]), 0.0), float(monster["burst_strength"]))
		view.flash(HitFx.color(_gore, "tint_color"), float(monster["tint_seconds"]))
		view.root.visible = false
	_out.append("eaten")


# ---- The partner ending: the live traveler ----

## Where the deer stands to tear the live traveler: lunge_standoff_m from them, toward the eaten one.
func _live_landing() -> Vector3:
	var at: Vector3 = _live["anchor"]
	var toward := signf(_anchor.x - at.x)
	return at + Vector3(float(_partner["lunge_standoff_m"]) * (toward if toward != 0.0 else -1.0), 0.0, 0.0)


## The yaw that faces the live traveler from `from`.
func _live_yaw(from: Vector3) -> float:
	var heading: Vector3 = (_live["anchor"] as Vector3) - from
	return atan2(-heading.x, -heading.z)


func _begin_turn() -> void:
	phase = "turn"
	_phase_t = 0.0
	_turn_yaw = deer.rotation.y


## Every tear_s seconds the next piece of the live traveler goes, in the data's order; a piece that
## is already gone costs no time. After the last one the body falls.
func _step_tear(delta: float) -> void:
	_tear_wait -= delta
	var tears: Array = _partner["tears"]
	var interval := maxf(float(_partner["tear_s"]), 0.001)
	deer.rotation.x = -deg_to_rad(float(_partner["tear_dip_deg"])) * clampf(_tear_wait / interval, 0.0, 1.0)
	while _tear_wait <= 0.0 and _tear_i < tears.size():
		var entry: Dictionary = tears[_tear_i]
		_tear_i += 1
		if _tear(entry):
			_tear_wait += interval
			break
	if _tear_wait <= 0.0 and _tear_i >= tears.size():
		phase = "drop"
		_phase_t = 0.0
		(_live["view"] as Node3D).fall()
		_out.append("dead")


## Tears one part (and what is nested in it) off the live body: the pieces vanish, a stump caps the
## cut, blood bursts and a pool stays (as D3a does for a lost part). False if it was gone already.
func _tear(entry: Dictionary) -> bool:
	var view: Node3D = _live["view"]
	var part := String(entry["part"])
	var side := String(entry["side"])
	var label := part if side == "" else "%s:%s" % [part, side]
	var shown: Array[String] = []
	for piece_name in view.pieces_for(part, side):
		if view.piece_visible(piece_name):
			shown.append(piece_name)
	if shown.is_empty():
		skipped.append(label)
		return false
	view.remove_part(part, side)
	for nested in entry.get("with", []):
		view.remove_part(String(nested), side)
	for piece_name in shown:
		view.add_stump(piece_name)
	var at: Vector3 = view.joint_world(shown[0])
	HitFx.blood(_host, _gore, at, float(_partner["tear_blood"]))
	(_live["pool"] as Callable).call(at)
	torn.append(label)
	_out.append("tear")
	return true


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
