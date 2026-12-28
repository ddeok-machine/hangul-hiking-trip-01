extends RefCounted
## The shared cutscene player (K6b-1): a list of beats played one after the other, some of them speaking a line,
## then a fade. No nodes, no mountain names, no language: whoever plays it (the camp) shows the beats and the lines.
##
##   Cutscene.new(config, lines, length)  config: {fade_s, skip: {after_s, hold_s}}; lines: id -> {ko, en};
##                                        length: Callable(line_id) -> seconds of that line's voice file (0 or less:
##                                        no file, the beat's own seconds)
##   start(beats)                         beats: [{id, s, line?}]. A beat with a line speaks it; the voice file's length,
##                                        when there is one, sets that beat's seconds.
##   advance(delta)                       the clock; the caller stops calling it while a menu is open
##   hold(delta, down)                    a skip key's hold: skips to the fade after hold_s, once after_s have passed
##   skip()                               to the fade at once (false before after_s, or when it is on already)
##
## Signals: beat_started(id, seconds), line_started(line, seconds), line_ended(line), fade_started, finished.

signal beat_started(id: String, seconds: float)
signal line_started(line: Dictionary, seconds: float)
signal line_ended(line: Dictionary)
signal fade_started
signal finished

const IDLE := "idle"
const PLAYING := "playing"
const FADING := "fading"
const DONE := "done"

var state := IDLE
var elapsed := 0.0  ## seconds of the beats so far (the fade is not counted)
var beats: Array[Dictionary] = []  ## {id, s, at, line?}: s is the beat's seconds as they came out (a voice file's length included)
var index := -1
var beat_t := 0.0
var line: Dictionary = {}  ## the line on show: {id, ko, en} ({} between lines)
var skipped := false
var hold_t := 0.0  ## seconds a skip key has been held (only once skipping is allowed)
var fade_t := 0.0

var _cfg: Dictionary
var _lines: Dictionary
var _length: Callable


func _init(config: Dictionary, lines: Dictionary, length := Callable()) -> void:
	_cfg = config
	_lines = lines
	_length = length


## Begins the show. False if one is on.
func start(list: Array) -> bool:
	if state == PLAYING or state == FADING:
		return false
	beats.clear()
	var at := 0.0
	for entry in list:
		var seconds := float(entry["s"])
		var beat := {"id": String(entry["id"]), "s": seconds, "at": at}
		if entry.has("line"):
			beat["line"] = String(entry["line"])
			var file_s := float(_length.call(String(entry["line"]))) if _length.is_valid() else 0.0
			if file_s > 0.0:
				beat["s"] = file_s
		at += float(beat["s"])
		beats.append(beat)
	elapsed = 0.0
	hold_t = 0.0
	fade_t = 0.0
	skipped = false
	line = {}
	state = PLAYING
	index = -1
	_next_beat()
	return true


## The seconds the beats take in all.
func total_s() -> float:
	var last: Dictionary = beats[beats.size() - 1] if not beats.is_empty() else {}
	return float(last["at"]) + float(last["s"]) if not last.is_empty() else 0.0


func fade_s() -> float:
	return maxf(float(_cfg["fade_s"]), 0.001)


func beat_id() -> String:
	return String(beats[index]["id"]) if state == PLAYING and index >= 0 and index < beats.size() else ""


func beat_seconds() -> float:
	return float(beats[index]["s"]) if state == PLAYING and index >= 0 and index < beats.size() else 0.0


## 0..1 through the beat on now.
func beat_u() -> float:
	return clampf(beat_t / maxf(beat_seconds(), 0.001), 0.0, 1.0) if state == PLAYING else (1.0 if state != IDLE else 0.0)


## 0 while the beats play, then 0..1 through the fade, 1 once it is over.
func fade_u() -> float:
	if state == FADING:
		return clampf(fade_t / fade_s(), 0.0, 1.0)
	return 1.0 if state == DONE else 0.0


func is_on() -> bool:
	return state == PLAYING or state == FADING


## True while skipping is allowed: the beats play and after_s of them have passed.
func can_skip() -> bool:
	return state == PLAYING and elapsed >= float(_cfg["skip"]["after_s"]) - 0.0001


func advance(delta: float) -> void:
	var left := maxf(delta, 0.0)
	var guard := 0
	while left > 0.0 and guard < 200:
		guard += 1
		match state:
			PLAYING:
				var step := minf(left, beat_seconds() - beat_t)
				beat_t += step
				elapsed += step
				left -= step
				if beat_t >= beat_seconds() - 0.00001:
					_end_beat()
					if index + 1 < beats.size():
						_next_beat()
					else:
						_begin_fade()
			FADING:
				var step := minf(left, fade_s() - fade_t)
				fade_t += step
				left -= step
				if fade_t >= fade_s() - 0.00001:
					state = DONE
					finished.emit()
			_:
				return


## A skip key is held (`down`) for `delta` more seconds: after hold_s of it (counted once after_s have passed) the show
## skips to the fade. True when this call skipped it.
func hold(delta: float, down: bool) -> bool:
	if not can_skip() or not down:
		hold_t = 0.0
		return false
	hold_t += maxf(delta, 0.0)
	if hold_t >= float(_cfg["skip"]["hold_s"]) - 0.0001:
		return skip()
	return false


## To the fade at once. False before after_s of the show, or when the fade is on already.
func skip() -> bool:
	if not can_skip():
		return false
	skipped = true
	_end_beat()
	_begin_fade()
	return true


func _next_beat() -> void:
	index += 1
	beat_t = 0.0
	var beat: Dictionary = beats[index]
	beat_started.emit(String(beat["id"]), float(beat["s"]))
	if beat.has("line"):
		var text: Dictionary = _lines.get(String(beat["line"]), {})
		line = {"id": String(beat["line"]), "ko": String(text.get("ko", "")), "en": String(text.get("en", ""))}
		line_started.emit(line, float(beat["s"]))


func _end_beat() -> void:
	if not line.is_empty():
		var ended := line
		line = {}
		line_ended.emit(ended)


func _begin_fade() -> void:
	state = FADING
	hold_t = 0.0
	fade_t = 0.0
	fade_started.emit()
