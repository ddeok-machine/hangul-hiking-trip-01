extends RefCounted
## What follows a death cutscene or a slump in the disaster scene (D3b, solo): the ash thickens,
## the white deer emerges from the smoke, leaps and eats the traveler, the screen dims (the death
## beat) and the scene asks to restart. Built from scene.ending and the foraging monster.
##
## Reused from foraging: Deer (the placeholder white deer), KillTimeline (the leap, the bite and
## the aftermath; its second hit is ignored, there is one traveler), HitFx.blood / color /
## make_dim / dim_alpha and gore.death_beat (the dim and its length).
##
## tick() returns the events of the step: "deer" (it appears), "leap", "eaten", "beat" (the dim
## starts) and "restart" (the beat is over).

const Deer := preload("res://scenes/foraging/deer.gd")
const KillTimeline := preload("res://scenes/foraging/kill_timeline.gd")
const HitFx := preload("res://scenes/foraging/hit_fx.gd")
const Cutscene := preload("res://scenes/disaster/cutscene.gd")

var cfg: Dictionary = {}  ## scene.ending
var monster: Dictionary = {}  ## foraging.monster
var time := 0.0
## "ash" (smoke and thickening ash), "emerge" (the deer walks out), "kill" (leap, bite, chew),
## "beat" (the dim) or "done".
var phase := "ash"
var deer: Node3D
var kill: RefCounted
var eaten := false
var ash_rect: ColorRect
var dim: ColorRect
var smoke: CPUParticles3D

var _host: Node3D
var _view: Node3D
var _camera: Camera3D
var _gore: Dictionary
var _anchor := Vector3.ZERO
var _from_pos := Vector3.ZERO
var _from_look := Vector3.ZERO
var _home_pos := Vector3.ZERO
var _home_look := Vector3.ZERO
var _beat_left := -1.0
var _chew_t := 0.0
var _out: Array[String] = []


## `ctx`: host, view (the BodyView), camera, anchor (the traveler's feet), gore, camera_from_pos /
## camera_from_look (where the camera is now), camera_pos / camera_look (its home).
func _init(ending_cfg: Dictionary, monster_cfg: Dictionary, ctx: Dictionary) -> void:
	cfg = ending_cfg
	monster = monster_cfg
	_host = ctx["host"]
	_view = ctx["view"]
	_camera = ctx["camera"]
	_gore = ctx["gore"]
	_anchor = ctx["anchor"]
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
						phase = "beat"
						dim = HitFx.make_dim(_host)
						_beat_left = float(_gore["death_beat"])
						_out.append("beat")
			_place_deer()
		"beat":
			_chew(delta)
			_beat_left -= delta
			dim.color.a = HitFx.dim_alpha(_gore, _beat_left)
			if _beat_left <= 0.0:
				phase = "done"
				_out.append("restart")
	return _out


## The camera goes from where the cutscene left it back to the scene's home view.
func _step_camera() -> void:
	var u := smoothstep(0.0, 1.0, time / maxf(float(cfg["camera_back_s"]), 0.001))
	_camera.look_at_from_position(_from_pos.lerp(_home_pos, u), _from_look.lerp(_home_look, u))


func _deer_from() -> Vector3:
	return _anchor + _vec3(cfg["deer_from"])


## Where the deer lands: `standoff` metres toward the side it came from (like foraging).
func landing() -> Vector3:
	return _anchor + Vector3(-float(monster["standoff"]), 0.0, 0.0)


## It walks out of the smoke: from deer_from + emerge_back to deer_from, facing the landing.
func _place_emerging() -> void:
	var u := clampf((time - float(cfg["deer_at_s"])) / maxf(float(cfg["emerge_s"]), 0.001), 0.0, 1.0)
	var from := _deer_from() + _vec3(cfg["emerge_back"])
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


## The bite: a big blood burst, the red flash, and the body is gone (eaten); the pools stay.
func _eat() -> void:
	eaten = true
	HitFx.blood(_host, _gore, _anchor + Vector3(0.0, float(cfg["bite_height_m"]), 0.0), float(monster["burst_strength"]))
	_view.flash(HitFx.color(_gore, "tint_color"), float(monster["tint_seconds"]))
	_view.root.visible = false
	_out.append("eaten")


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
