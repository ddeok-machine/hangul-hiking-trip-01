extends RefCounted
## How long the camp fire burns, with no nodes (K3b). The fire holds `left` seconds of burning; every
## fuel item put on gives `fuel_s` of them, at most `max_fuel` x `fuel_s` at once (more is refused and
## the fuel is kept). It runs down only when advance() is called, so whoever stops calling it (a menu
## is open) stops the fire. `speed` multiplies the delta (the dev aid --debug-burn=N).
## `warned` is emitted once as it runs down to `warn_s`, `out` once when it reaches 0. Data: camp.walk.burn.
##
##   light(fuel_count)     the fire starts with that much fuel
##   can_feed() / feed(n)  one more fuel (false: the fire would hold more than the cap)
##   extinguish()          put out at once (the helicopter, the camp's put_out)
##   fraction()            0..1 of the cap

signal warned
signal out

var fuel_s := 75.0
var max_fuel := 8
var warn_s := 30.0
var speed := 1.0
var left := 0.0
var running := false

var _warned := false


func _init(config: Dictionary) -> void:
	fuel_s = float(config["fuel_s"])
	max_fuel = int(config["max_fuel"])
	warn_s = float(config["warn_s"])


## The most seconds the fire may hold.
func max_s() -> float:
	return fuel_s * float(max_fuel)


## The fire starts with `fuel_count` fuel (capped).
func light(fuel_count: int) -> void:
	left = minf(float(fuel_count) * fuel_s, max_s())
	running = left > 0.0
	_warned = left <= warn_s


func is_burning() -> bool:
	return running and left > 0.0


## True if one more fuel fits (the fire is burning and would not hold more than the cap).
func can_feed(count := 1) -> bool:
	return is_burning() and left + fuel_s * float(count) <= max_s() + 0.0001


## `count` more fuel. False (nothing changes) if they don't fit.
func feed(count := 1) -> bool:
	if not can_feed(count):
		return false
	left += fuel_s * float(count)
	if left > warn_s:
		_warned = false
	return true


func advance(delta: float) -> void:
	if not running or delta <= 0.0:
		return
	left = maxf(left - delta * speed, 0.0)
	if left > 0.0 and left <= warn_s and not _warned:
		_warned = true
		warned.emit()
	if left <= 0.0:
		running = false
		out.emit()


## Out at once, without the `out` signal (the caller does what it does).
func extinguish() -> void:
	left = 0.0
	running = false
	_warned = false


func reset() -> void:
	extinguish()


func fraction() -> float:
	return clampf(left / max_s(), 0.0, 1.0)


## The seconds left as "m:ss".
func clock_text() -> String:
	var whole := int(ceil(left))
	return "%d:%02d" % [whole / 60, whole % 60]
