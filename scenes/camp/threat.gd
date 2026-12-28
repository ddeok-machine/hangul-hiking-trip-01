extends RefCounted
## The searchlight helicopter's clock and states, with no nodes and no mountain names (K6a; data: camp.walk.threat).
## Another mountain may use something else in its place.
##
## From start() a pass begins every interval_s (+- vary_s, seeded) and runs pass_s. The clock runs through a pass but
## a new one never begins while one is on, and min_gap_s is the least rest after one. A pass is a SWEEP with
## sweep_chance (seeded; the first never is, unless debug_every is set: then every pass is, and they come exactly
## debug_every apart). A plain pass only crosses (PASS, then it is gone). A sweep crosses for pass_s - creep_s and then
## CREEPs for creep_s: the beam creeps down to the camp. At its end the beam rests on the fire:
##   a fire that is `exposed` (lit and not covered) is SPOTTED: count_left runs down from countdown_s; at 0 with the
##   fire still exposed it is CAUGHT (and stays so until reset()); hide() during SPOTTED makes the helicopter LEAVE after
##   leave_s;
##   anything else and the helicopter CIRCLEs for circle_s and goes.
## `exposed` is given to advance() every time: this class does not know what the fire is. Every pass ends with `left`.
## The clock runs only when advance() is called, so whoever stops calling it (a menu is open) stops the helicopter.

signal pass_started(sweep: bool)
signal creep_started
signal spotted
signal missed  ## the beam rested on a fire nobody could see: the helicopter circles
signal caught
signal left  ## the helicopter is gone

const IDLE := "idle"
const PASS := "pass"
const CREEP := "creep"
const SPOTTED := "spotted"
const CIRCLE := "circle"
const LEAVE := "leave"
const CAUGHT := "caught"

var phase := IDLE
var phase_t := 0.0  ## seconds in the phase
var pass_t := 0.0  ## seconds since the pass began
var sweep := false
var dir := 1.0  ## which way it crosses: 1 or -1 (seeded)
var lane := 0.0  ## -1..1: how far off the middle line it crosses (seeded)
var passes := 0  ## passes begun
var sweeps := 0  ## sweeps among them
var count_left := 0.0  ## SPOTTED: seconds until the fire is caught
var next_in := 0.0  ## seconds until the next pass may begin
var running := false

var _cfg: Dictionary
var _seed := 0
var _rng := RandomNumberGenerator.new()
var _debug_every := 0.0


## `cfg` is camp.walk.threat; `seed_value` the camp's seed (the helicopter's draws are its own, mixed with the data's
## seed_salt); `debug_every` > 0: --debug-threat=N.
func _init(cfg: Dictionary, seed_value: int, debug_every := 0.0) -> void:
	_cfg = cfg
	_seed = seed_value
	_debug_every = debug_every
	_rng.seed = _seed * 7919 + int(cfg["seed_salt"])


## The first lighting: the first pass comes an interval from now.
func start() -> void:
	if running:
		return
	running = true
	next_in = _draw_interval()


## Everything but the seed is as new (Restart scene): no pass, no clock, the draws begin again.
func reset() -> void:
	phase = IDLE
	phase_t = 0.0
	pass_t = 0.0
	sweep = false
	passes = 0
	sweeps = 0
	count_left = 0.0
	next_in = 0.0
	running = false
	_rng.seed = _seed * 7919 + int(_cfg["seed_salt"])


func is_busy() -> bool:
	return phase != IDLE


## Dev aid (K6b-1, --debug-punish): the helicopter hangs over the camp as if it had caught the fire. No signal, nothing
## counted; the clock stands still from here until reset().
func force_caught() -> void:
	if phase != CAUGHT:
		_enter(CAUGHT)


## True while the beam creeps or rests on the fire waiting to be hidden or to catch: the alert is on.
func is_sweep_live() -> bool:
	return phase == CREEP or phase == SPOTTED


func pass_s() -> float:
	return float(_cfg["pass_s"])


func creep_s() -> float:
	return float(_cfg["creep_s"])


func circle_s() -> float:
	return float(_cfg["circle_s"])


func leave_s() -> float:
	return float(_cfg["leave_s"])


## 0..1 through the crossing part of a sweep (before the creep); 1 afterwards.
func approach_u() -> float:
	if phase == PASS:
		return clampf(pass_t / maxf(pass_s() - creep_s(), 0.001), 0.0, 1.0)
	return 1.0 if phase != IDLE else 0.0


## 0..1 through the creep; 0 before it, 1 after.
func creep_u() -> float:
	if phase == CREEP:
		return clampf(phase_t / maxf(creep_s(), 0.001), 0.0, 1.0)
	return 1.0 if phase in [SPOTTED, CIRCLE, LEAVE, CAUGHT] else 0.0


## How loud the rotor is, 0..1: a plain pass swells to pass_peak and fades; a sweep's grows through the crossing and the
## creep to 1 and stays there while the helicopter hovers; it fades as the helicopter goes. 0 when none is about.
func loudness() -> float:
	var peak := float(_cfg["sound"]["pass_peak"])
	match phase:
		PASS:
			if not sweep:
				return peak * sin(PI * clampf(pass_t / pass_s(), 0.0, 1.0))
			return lerpf(0.25, 0.75, approach_u())
		CREEP:
			return lerpf(0.75, 1.0, creep_u())
		SPOTTED, CAUGHT:
			return 1.0
		CIRCLE:
			return 1.0 - smoothstep(0.55, 1.0, phase_t / maxf(float(_cfg["circle_s"]), 0.001))
		LEAVE:
			return 1.0 - smoothstep(0.55, 1.0, phase_t / maxf(float(_cfg["leave_s"]), 0.001))
	return 0.0


## The fire was hidden (covered or put out) while it was spotted: the helicopter leaves after leave_s. False if it was
## not spotted (nothing changes: the beam looks again when it arrives).
func hide() -> bool:
	if phase != SPOTTED:
		return false
	_enter(LEAVE)
	return true


## One tick. `exposed`: the fire is lit and not covered.
func advance(delta: float, exposed: bool) -> void:
	if not running or delta <= 0.0 or phase == CAUGHT:
		return
	next_in -= delta
	phase_t += delta
	if phase != IDLE:
		pass_t += delta
	match phase:
		IDLE:
			if next_in <= 0.0:
				_begin_pass()
		PASS:
			if sweep and phase_t >= pass_s() - creep_s():
				_enter(CREEP)
				creep_started.emit()
			elif not sweep and phase_t >= pass_s():
				_finish()
		CREEP:
			if phase_t >= creep_s():
				if exposed:
					count_left = float(_cfg["countdown_s"])
					_enter(SPOTTED)
					spotted.emit()
				else:
					_enter(CIRCLE)
					missed.emit()
		SPOTTED:
			count_left = maxf(count_left - delta, 0.0)
			if count_left <= 0.0:
				if exposed:
					_enter(CAUGHT)
					caught.emit()
				else:
					_enter(LEAVE)  # (hidden by something that did not say so)
		CIRCLE:
			if phase_t >= float(_cfg["circle_s"]):
				_finish()
		LEAVE:
			if phase_t >= float(_cfg["leave_s"]):
				_finish()


func _enter(next: String) -> void:
	phase = next
	phase_t = 0.0


func _begin_pass() -> void:
	passes += 1
	# (the draws come in this order whatever they decide, so a seed always gives the same helicopter)
	var roll := _rng.randf()
	var side := _rng.randf()
	var off := _rng.randf()
	sweep = _debug_every > 0.0 or (passes > 1 and roll < float(_cfg["sweep_chance"]))
	dir = 1.0 if side < 0.5 else -1.0
	lane = off * 2.0 - 1.0
	if sweep:
		sweeps += 1
	pass_t = 0.0
	next_in = _draw_interval()
	_enter(PASS)
	pass_started.emit(sweep)


func _finish() -> void:
	sweep = false
	count_left = 0.0
	next_in = maxf(next_in, float(_cfg["min_gap_s"]))
	_enter(IDLE)
	pass_t = 0.0
	left.emit()


## Seconds to the next pass: interval_s +- vary_s, or exactly the debug interval.
func _draw_interval() -> float:
	var jitter := _rng.randf() * 2.0 - 1.0
	if _debug_every > 0.0:
		return _debug_every
	return float(_cfg["interval_s"]) + jitter * float(_cfg["vary_s"])
