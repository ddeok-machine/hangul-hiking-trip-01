extends RefCounted
## A cooking gauge, no nodes: seconds of cooking, and what the dish is by now. Thresholds come
## from data (camp.gauge, or a step's own gauge): raw before `done_at`, done from `done_at`,
## slightly burnt from `slightly_burnt_at`, charred from `charred_at`. A gauge without the two
## burn thresholds never burns: past done_at it stays done (steep).
##
##   advance(delta)   adds seconds unless frozen
##   freeze() / resume()
##   state() -> String   RAW, DONE, SLIGHTLY_BURNT or CHARRED
##   seconds             what has been cooked so far

const RAW := "raw"
const DONE := "done"
const SLIGHTLY_BURNT := "slightly_burnt"
const CHARRED := "charred"

var seconds := 0.0
var frozen := false
var _done_at := 0.0
var _burnt_at := -1.0
var _charred_at := -1.0


func _init(config: Dictionary) -> void:
	_done_at = float(config.get("done_at", 0.0))
	if config.has("slightly_burnt_at") and config.has("charred_at"):
		_burnt_at = float(config["slightly_burnt_at"])
		_charred_at = float(config["charred_at"])


func burns() -> bool:
	return _charred_at >= 0.0


## A negative delta is ignored. Nothing moves while frozen.
func advance(delta: float) -> void:
	if not frozen and delta > 0.0:
		seconds += delta


func freeze() -> void:
	frozen = true


func resume() -> void:
	frozen = false


func state() -> String:
	if burns():
		if seconds >= _charred_at:
			return CHARRED
		if seconds >= _burnt_at:
			return SLIGHTLY_BURNT
	return DONE if seconds >= _done_at else RAW
