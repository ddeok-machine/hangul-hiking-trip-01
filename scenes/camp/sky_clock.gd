extends RefCounted
## The camp's sky clock with no nodes (K2b): 0 at dusk, 1 at full night, `duration_s` of clock time
## apart. It starts when told to (the fire is lit) and then runs only when advance() is called, so
## whoever stops calling it (a menu is open) stops the sky. `speed` multiplies the delta (the dev aid
## --debug-sky=N). At 1 it emits `full` once and stays at 1. Data: camp.walk.sky.
##
## state() blends the keyframes at the clock's value: a colour array [r, g, b] becomes a Color, a
## number stays a number; every key of the keyframes but "t" is in the result.

signal full

var duration_s := 600.0
var speed := 1.0
var elapsed := 0.0
var running := false

var _keys: Array = []
var _fired := false


func _init(config: Dictionary) -> void:
	duration_s = float(config["duration_s"])
	_keys = (config["keyframes"] as Array).duplicate()


func start() -> void:
	running = true


## The clock's value, 0 (dusk) to 1 (full night).
func value() -> float:
	return clampf(elapsed / duration_s, 0.0, 1.0)


func is_full() -> bool:
	return elapsed >= duration_s


func advance(delta: float) -> void:
	if not running or is_full():
		return
	elapsed = minf(elapsed + delta * speed, duration_s)
	if is_full() and not _fired:
		_fired = true
		full.emit()


## Every keyframe field blended at clock value `at` (the clock's own value if left out).
func state(at := -1.0) -> Dictionary:
	var t := value() if at < 0.0 else clampf(at, 0.0, 1.0)
	var low: Dictionary = _keys[0]
	var high: Dictionary = _keys[_keys.size() - 1]
	for i in _keys.size() - 1:
		if t >= float(_keys[i]["t"]) and t <= float(_keys[i + 1]["t"]):
			low = _keys[i]
			high = _keys[i + 1]
			break
	var span := float(high["t"]) - float(low["t"])
	var u := 0.0 if span <= 0.0 else clampf((t - float(low["t"])) / span, 0.0, 1.0)
	var out := {}
	for key in low:
		if key == "t":
			continue
		if low[key] is Array:
			out[key] = _color(low[key]).lerp(_color(high[key]), u)
		else:
			out[key] = lerpf(float(low[key]), float(high[key]), u)
	return out


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
