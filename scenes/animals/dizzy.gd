extends RefCounted
## The 막걸리's dizziness (Prompt 9g-i; data: animals.seller.dizzy), with no nodes.
## A drinker is dizzy for `seconds`; drinking again refreshes it to the full time. While dizzy
## a traveler's walking gets a gentle sideways drift (the walk's own direction turned 90 degrees,
## swinging both ways) and, for the controlled traveler, the camera sways a little. Nothing is
## inverted; grabs and spelling are untouched. The caller says when the clock may run (the hidden
## scene timer's rule: not in menus, the backpack or the shop).
##
##   start(id) / is_dizzy(id) / left_of(id)
##   tick(delta, playing)
##   drift(heading) -> Vector2    m/s to add to a walking traveler facing `heading`
##   sway() -> Vector2            the camera offset (h, v) in m while the controlled traveler is dizzy

var config: Dictionary = {}
## Traveler id -> seconds left (> 0).
var left: Dictionary = {}
var clock := 0.0


func _init(dizzy_config: Dictionary) -> void:
	config = dizzy_config


## Dizzy for the full time (a second drink refreshes it).
func start(id: String) -> void:
	left[id] = float(config["seconds"])


func is_dizzy(id: String) -> bool:
	return left.has(id)


func left_of(id: String) -> float:
	return float(left.get(id, 0.0))


func tick(delta: float, playing: bool) -> void:
	if not playing or left.is_empty():
		return
	clock += delta
	for id in left.keys():
		left[id] = float(left[id]) - delta
		if float(left[id]) <= 0.0:
			left.erase(id)


func drift(heading: Vector2) -> Vector2:
	if heading.is_zero_approx():
		return Vector2.ZERO
	var side := Vector2(-heading.y, heading.x).normalized()
	return side * float(config["drift_mps"]) * sin(TAU * float(config["drift_hz"]) * clock)


func sway() -> Vector2:
	var hz := float(config["sway_hz"])
	return Vector2(sin(TAU * hz * clock), 0.6 * cos(TAU * hz * 1.3 * clock)) * float(config["sway_m"])
