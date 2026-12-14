extends RefCounted
## The eruption's look over the scene (D5; data: disaster.scene.eruption), with no nodes. Phases
## start at a share of the words done; each has a look (sky and ash colour, crater glow, ash density,
## camera shake). `update()` picks the phase for the progress and eases the current look towards it
## over blend_s; `settle_to()` eases it to any look (the win's calm) and `advance()` only moves time.
## The scene reads `look` and puts it on the sky, the ash, the crater and the camera. Look only: it
## never touches a timer.
##
## A look is {"sky": Color, "ash": Color, "glow": float, "ash_density": float, "shake_m": float}.

var phases: Array[Dictionary] = []  ## [{"id", "from", "look"}], by "from"
var blend_s := 1.5
var index := 0  ## the phase the look is heading for
var look: Dictionary = {}  ## the look now
var settled := false  ## true after settle_to(): the phases no longer pick the target

var _from_look: Dictionary = {}
var _to_look: Dictionary = {}
var _t := 1.0
var _seconds := 1.0


func _init(config: Dictionary) -> void:
	blend_s = float(config["blend_s"])
	for entry in config["phases"]:
		phases.append({"id": String(entry["id"]), "from": float(entry["from"]), "look": look_from(entry)})
	phases.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])
	look = (phases[0]["look"] as Dictionary).duplicate()
	_from_look = look
	_to_look = look


## A look from a data entry (the phase's own keys).
static func look_from(entry: Dictionary) -> Dictionary:
	return {
		"sky": _color(entry["sky"]), "ash": _color(entry["ash"]), "glow": float(entry["glow"]),
		"ash_density": float(entry["ash_density"]), "shake_m": float(entry["shake_m"]),
	}


## The index of the phase `progress` (0..1) is in: the last whose "from" it has reached.
func index_for(progress: float) -> int:
	var found := 0
	for i in phases.size():
		if progress + 0.000001 >= float(phases[i]["from"]):
			found = i
	return found


func phase_id() -> String:
	return String(phases[index]["id"])


## Moves towards the phase `progress` is in, then lets `delta` seconds pass. Does nothing to the
## target once settle_to() has been called.
func update(progress: float, delta: float) -> void:
	if not settled:
		var wanted := index_for(progress)
		if wanted != index:
			index = wanted
			_start(phases[index]["look"], blend_s)
	advance(delta)


## Eases to `target` (a look) over `seconds`, whatever the progress says from now on.
func settle_to(target: Dictionary, seconds: float) -> void:
	settled = true
	_start(target, seconds)


func advance(delta: float) -> void:
	if _t >= 1.0:
		return
	_t = minf(_t + delta / _seconds, 1.0)
	look = _mix(_from_look, _to_look, _t)


## True while the look is still moving to its target.
func blending() -> bool:
	return _t < 1.0


func _start(target: Dictionary, seconds: float) -> void:
	_from_look = look.duplicate()
	_to_look = target.duplicate()
	_seconds = maxf(seconds, 0.001)
	_t = 0.0


static func _mix(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	return {
		"sky": (a["sky"] as Color).lerp(b["sky"], u), "ash": (a["ash"] as Color).lerp(b["ash"], u),
		"glow": lerpf(float(a["glow"]), float(b["glow"]), u),
		"ash_density": lerpf(float(a["ash_density"]), float(b["ash_density"]), u),
		"shake_m": lerpf(float(a["shake_m"]), float(b["shake_m"]), u),
	}


static func _color(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))
