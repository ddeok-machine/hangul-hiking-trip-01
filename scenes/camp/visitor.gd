extends RefCounted
## The camp's visitor (K4b): who comes to the fire once per run, plays her lines one at a time and leaves
## by one of two exits. The act only: no nodes, no mountain names, no language. Everything (ids, seconds,
## poses, what is given and when) comes from the data block `camp.walk.visitor` passed in.
##
##   Visitor.new(config, exit, length)   exit "a" or "b"; length: Callable(line_id) -> seconds of the
##                                       voice file of that line (0 or less: none, the data's seconds)
##   start(wait := -1.0)                 the fire was lit for the first time: she comes after `wait` seconds
##                                       (-1: the data's wait_s). Once only.
##   advance(delta)                      the act's clock; the camp calls it only while the fire burns and
##                                       no menu or panel is open (so the wait and the act stop with them)
##   can_skip() / skip()                 leave by exit A at once; the scrap and any acorns not yet given are given
##   take_scrap()                        exit B: the scrap lying beside her is taken
##
## Signals: arrived, line_started(line, seconds), line_ended(line), pose_changed(pose, seconds),
## acorns_spilled(item, count), scrap_handed, scrap_dropped, skipped, departed. The acorns and the scrap are given
## once each, whatever happens (a skip at any line included).

signal arrived
signal line_started(line: Dictionary, seconds: float)
signal line_ended(line: Dictionary)
signal pose_changed(pose: String, seconds: float)
signal acorns_spilled(item: String, count: int)
signal scrap_handed
signal scrap_dropped
signal skipped
signal departed

const IDLE := "idle"  ## the fire has not been lit yet
const WAITING := "waiting"  ## lit; she is not here yet
const ACT := "act"  ## she is here and the lines play
const LEAVING := "leaving"  ## skipped: she wanders off
const ASLEEP := "asleep"  ## exit B is over: she lies there for the rest of the scene
const GONE := "gone"  ## she has left

var state := IDLE
var exit := "a"
var seq: Array = []  ## the lines of the act: the main ones, then the exit's
var index := -1
var line: Dictionary = {}  ## the line on show ({} between lines and when there is none)
var line_seconds := 0.0
var line_left := 0.0
var pose := ""
var wait_left := 0.0
var elapsed := 0.0  ## seconds of the act itself (from her arrival)
var acorns_given := false
var scrap_given := false
var scrap_lying := false  ## exit B: the scrap lies beside her
var scrap_left := 0.0
var scrap_dropped_once := false
var skipped_once := false
var started_lines: Array[String] = []  ## ids of the lines that began, in order

var _cfg: Dictionary
var _length: Callable
var _drop_left := -1.0  ## seconds until the scrap drops (exit B), -1 when none is pending
var _leave_left := 0.0


func _init(config: Dictionary, exit_: String, length := Callable()) -> void:
	_cfg = config
	exit = exit_ if exit_ == "b" else "a"
	_length = length


## True while the act is on: she is here, the lines run, nobody has skipped.
func is_acting() -> bool:
	return state == ACT


## Starts the wait. False if it was started before.
func start(wait := -1.0) -> bool:
	if state != IDLE:
		return false
	seq = (_cfg["lines"] as Array).duplicate(true)
	seq.append_array((_cfg["exits"][exit] as Array).duplicate(true))
	wait_left = float(_cfg["wait_s"]) if wait < 0.0 else wait
	state = WAITING
	return true


func advance(delta: float) -> void:
	var left := maxf(delta, 0.0)
	var guard := 0
	while left > 0.0 and guard < 200:
		guard += 1
		match state:
			WAITING:
				var step := minf(left, wait_left)
				wait_left -= step
				left -= step
				if wait_left <= 0.0:
					_arrive()
			ACT:
				var step := minf(left, line_left)
				if _drop_left >= 0.0:
					step = minf(step, _drop_left)
				if scrap_lying:
					step = minf(step, scrap_left)
				line_left -= step
				elapsed += step
				left -= step
				_tick_scrap(step)
				if _drop_left >= 0.0:
					_drop_left -= step
					if _drop_left <= 0.0:
						_drop_scrap()
				if state == ACT and line_left <= 0.0:
					_end_line()
			LEAVING:
				var step := minf(left, _leave_left)
				_leave_left -= step
				left -= step
				if _leave_left <= 0.0:
					_go()
			ASLEEP:
				var step := minf(left, scrap_left) if scrap_lying else left
				left -= step
				_tick_scrap(step)
				if not scrap_lying:
					left = 0.0
			_:
				return


## Skipping is possible while she plays, until the scrap has dropped (after that she is asleep on the ground).
func can_skip() -> bool:
	return state == ACT and not scrap_dropped_once


## She leaves by exit A at once: whatever is not yet given is given, the line on show goes. False if it cannot be done.
func skip() -> bool:
	if not can_skip():
		return false
	skipped_once = true
	_drop_left = -1.0
	_give_acorns()
	_give_scrap()
	var was := line
	line = {}
	state = LEAVING
	_leave_left = float(_cfg["leave_s"])
	if not was.is_empty():
		line_ended.emit(was)
	_set_pose("leave", _leave_left)
	skipped.emit()
	return true


## She is removed (a restart): nothing more happens, nothing is given any more.
func dismiss() -> void:
	state = GONE
	line = {}
	scrap_lying = false
	_drop_left = -1.0
	acorns_given = true
	scrap_given = true


## The scrap beside her is taken (by a player). False if it does not lie there.
func take_scrap() -> bool:
	if not scrap_lying:
		return false
	_give_scrap()
	return true


# ---- Inside ----

func _arrive() -> void:
	state = ACT
	index = -1
	arrived.emit()
	_next_line()


func _next_line() -> void:
	index += 1
	if index >= seq.size():
		_finish()
		return
	_start_line(index)


func _start_line(i: int) -> void:
	var entry: Dictionary = seq[i]
	var id := String(entry["id"])
	if id == String(_cfg["acorns"]["before"]):
		_give_acorns()
	line = entry
	var seconds := float(entry["seconds"])
	if _length.is_valid():
		var voiced := float(_length.call(id))
		if voiced > 0.0:
			seconds = voiced
	line_seconds = seconds
	line_left = seconds
	started_lines.append(id)
	_set_pose(String(entry["pose"]), seconds)
	line_started.emit(entry, seconds)
	if id == String(_cfg["scrap"]["hand_at"]):
		_give_scrap()
	if id == String(_cfg["scrap"]["drop_at"]):
		_drop_left = minf(float(_cfg["scrap"]["after_s"]), seconds)


func _end_line() -> void:
	if _drop_left >= 0.0:  # (the line was shorter than the drop's time)
		_drop_scrap()
	var was := line
	line = {}
	line_ended.emit(was)
	_next_line()


func _finish() -> void:
	line = {}
	if exit == "a":
		_go()
	else:
		state = ASLEEP
		if not scrap_dropped_once:
			_drop_scrap()


func _go() -> void:
	state = GONE
	line = {}
	departed.emit()


func _set_pose(name: String, seconds: float) -> void:
	pose = name
	pose_changed.emit(name, seconds)


func _give_acorns() -> void:
	if acorns_given:
		return
	acorns_given = true
	acorns_spilled.emit(String(_cfg["acorns"]["item"]), int(_cfg["acorns"]["count"]))


func _give_scrap() -> void:
	if scrap_given:
		return
	scrap_given = true
	scrap_lying = false
	scrap_handed.emit()


func _drop_scrap() -> void:
	_drop_left = -1.0
	if scrap_dropped_once or scrap_given:
		return
	scrap_dropped_once = true
	scrap_lying = true
	scrap_left = float(_cfg["scrap"]["take_s"])
	_set_pose("lie", 0.8)
	scrap_dropped.emit()


func _tick_scrap(step: float) -> void:
	if not scrap_lying:
		return
	scrap_left -= step
	if scrap_left <= 0.0:
		_give_scrap()
