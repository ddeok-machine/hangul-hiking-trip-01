extends RefCounted
## One traveler's body in a disaster scene: which parts are still attached. Built from a
## mountain's `disaster` block. Paired parts have a left and a right side; a single part has
## one unnamed side (""). Hearts are not kept here: damage stays with GameState.

const LEFT := "left"
const RIGHT := "right"
const SINGLE := ""

var _rng: RandomNumberGenerator
## part id -> its word entry from the data.
var _defs := {}
## part id -> the sides still attached (["left", "right"], [""] or []).
var _sides := {}


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_rng = rng
	for word in config.get("words", []):
		var part := String(word["part"])
		_defs[part] = word
		_sides[part] = [LEFT, RIGHT] if bool(word.get("paired", false)) else [SINGLE]


## Every part id this body has (attached or not).
func parts() -> Array:
	return _defs.keys()


## True while any side of `part` is still attached.
func is_available(part: String) -> bool:
	return not _sides.get(part, []).is_empty()


## The sides of `part` still attached: "left"/"right" for a paired part, "" for a single one.
func sides_left(part: String) -> Array:
	return _sides.get(part, []).duplicate()


func is_fatal(part: String) -> bool:
	return bool(_defs.get(part, {}).get("fatal", false))


## Takes `part`: one random remaining side of a paired part, or the whole single part, then
## every part nested in it on the same side (an unpaired nest goes whole). Returns
## {"removed": [{"part", "side"}, ...], "dead": bool}; dead when a fatal part was taken.
## A part already gone removes nothing.
func hit(part: String) -> Dictionary:
	var removed: Array = []
	var sides: Array = _sides.get(part, [])
	if sides.is_empty():
		return {"removed": removed, "dead": false}
	var side: String = sides[_rng.randi_range(0, sides.size() - 1)]
	_take(part, side, removed)
	return {"removed": removed, "dead": is_fatal(part)}


func _take(part: String, side: String, removed: Array) -> void:
	var sides: Array = _sides.get(part, [])
	if not sides.has(side):
		return
	sides.erase(side)
	removed.append({"part": part, "side": side})
	for nest in _defs[part].get("nests", []):
		var nest_id := String(nest)
		if not _sides.has(nest_id):
			continue
		var nest_sides: Array = _sides[nest_id]
		if nest_sides.has(side):
			_take(nest_id, side, removed)
		else:
			# A paired nest of a single part, or a single nest of a paired part: all of it goes.
			for s in nest_sides.duplicate():
				_take(nest_id, s, removed)
