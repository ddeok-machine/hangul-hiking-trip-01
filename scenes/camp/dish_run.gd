extends RefCounted
## One dish being cooked, with no nodes and no mountain names: everything comes from the camp
## block passed in. The caller passes the state in too: the Inventory the items are taken from,
## the cookware ids the camp has, and a tool belt (anything with count(item_id)).
##
##   DishRun.new(camp, recipe_id, inventory, cookware, tool_belt)
##   start() -> {ok, reason, missing}      checks the recipe, the cookware and the tools; enters step 1
##   step() -> Dictionary                  the current step's data ({} when idle or finished)
##   step_info() -> Dictionary             {index, type, or_types, items_left, missing_slots, phase}
##   add_item(item_id) -> {ok, reason, used, wrong}
##                                         only an item of camp.ingredients, held, not yet used in this
##                                         dish. A step that names its items refuses any other item and
##                                         keeps it. A missing part takes its guess, right or wrong.
##   act() -> {ok, reason}                 a step without a gauge (grating) is done
##   begin_gauge(type := "") -> {ok, reason}   a gauge step (or_type picks which); starts its gauge
##   tick(delta) / freeze() / resume()     the running gauge
##   finish_step() -> {ok, reason, quality}    takes the step off the fire; the gauge says how it went
##   result                                {} until the last step is done, then {status, item, recipe,
##                                         completed, wrong_missing, steps}; the item is already in the
##                                         inventory. status: "charcoal" (any charred step), "plain" (any
##                                         raw or slightly burnt step, or a wrong missing part), "full".
##                                         completed: the missing part was guessed right (for the notebook).
##                                         right_items: the items that were right in it (K4a).
##   DishRun.new(..., known_missing): a completed recipe (K4a): its missing part takes only what is right.
##   abandon()                             stops the run; what was added stays used up

const GaugeScript := preload("res://scenes/camp/gauge.gd")
const CampData := preload("res://scenes/camp/camp_data.gd")

const IDLE := "idle"
const ITEMS := "items"  # the step still wants items
const READY := "ready"  # items are in; act() or begin_gauge() is next
const GAUGE := "gauge"  # a gauge is running (or frozen)
const FINISHED := "finished"
const ABANDONED := "abandoned"

var recipe_id := ""
var phase := IDLE
var step_index := 0
var gauge = null  # the running gauge (gauge.gd) or null
var result := {}

var _camp: Dictionary
var _recipe: Dictionary
var _inventory
var _cookware: Array
var _tools
var _added: Array = []  # items given to the current step
var _guess: Array = []  # items put in the missing part of the current step
var _used: Array = []  # every item taken for this dish
var _done: Array = []  # [{type, quality}]
var _wrong_missing := false
var _right_missing := false
var _right_items: Array = []  # what went in the missing part when it was right
var _action_type := ""
var _known_missing := false  # the recipe was completed before: its missing part counts as given


## `known_missing`: the recipe's missing part is known (K4a): only what it takes goes in, anything else
## is refused and kept.
func _init(camp: Dictionary, recipe_id_: String, inventory, cookware: Array, tool_belt, known_missing := false) -> void:
	_known_missing = known_missing
	_camp = camp
	recipe_id = recipe_id_
	_recipe = CampData.recipe(camp, recipe_id_)
	_inventory = inventory
	_cookware = cookware
	_tools = tool_belt


## What each cookware setup of the recipe still lacks: [{cookware: [...], tools: [...]}].
func lacking() -> Array:
	var out: Array = []
	for setup in _recipe.get("setups", []):
		var lack := {"cookware": [], "tools": []}
		for c in setup.get("cookware", []):
			if not _cookware.has(c):
				lack["cookware"].append(c)
		for t in setup.get("tools", []):
			if _tools == null or int(_tools.count(t)) < 1:
				lack["tools"].append(t)
		out.append(lack)
	return out


func start() -> Dictionary:
	if phase != IDLE:
		return _no("already_started")
	if _recipe.is_empty() or (_recipe.get("steps", []) as Array).is_empty():
		return _no("unknown_recipe")
	var lack := lacking()
	for entry in lack:
		if entry["cookware"].is_empty() and entry["tools"].is_empty():
			_enter_step(0)
			return {"ok": true, "reason": "", "missing": []}
	var out := _no("missing_gear")
	out["missing"] = lack
	return out


func step() -> Dictionary:
	if phase == IDLE or phase == FINISHED or phase == ABANDONED:
		return {}
	return _recipe["steps"][step_index]


func step_info() -> Dictionary:
	var s := step()
	if s.is_empty():
		return {}
	var types: Array = [String(s["type"])]
	if s.has("or_type"):
		types.append(String(s["or_type"]))
	var left: Array = []
	for id in s.get("items", []):
		if not _added.has(id):
			left.append(id)
	return {"index": step_index, "type": String(s["type"]), "or_types": types, "items_left": left, "missing_slots": _slots_left(s), "phase": phase}


func add_item(item_id: String) -> Dictionary:
	if phase != ITEMS:
		return _item_no("not_adding")
	if not CampData.is_ingredient(_camp, item_id):
		return _item_no("not_ingredient")
	if _used.has(item_id):
		return _item_no("already_used")
	if _inventory.count(item_id) < 1:
		return _item_no("not_held")
	var s := step()
	var required: Array = s.get("items", [])
	var as_guess := false
	if not required.has(item_id):
		if _slots_left(s) < 1:
			return _item_no("wrong_item")
		if _known_missing and not CampData.missing_items(_camp, recipe_id).has(item_id):
			return _item_no("wrong_item")  # a known part: only what it takes, anything else stays in the bag
		as_guess = true
	if not _inventory.remove(item_id):
		return _item_no("not_held")
	_used.append(item_id)
	if as_guess:
		_guess.append(item_id)
	else:
		_added.append(item_id)
	var wrong := false
	if _items_complete(s):
		wrong = _judge_missing(s)
		_after_items(s)
	return {"ok": true, "reason": "", "used": true, "wrong": wrong}


func act() -> Dictionary:
	if phase != READY:
		return _no("not_ready")
	if _gauge_type(String(step()["type"])):
		return _no("needs_gauge")
	_action_type = String(step()["type"])
	_complete("done")
	return {"ok": true, "reason": ""}


func begin_gauge(type := "") -> Dictionary:
	if phase != READY:
		return _no("not_ready")
	var s := step()
	var t := type if type != "" else String(s["type"])
	if t != String(s["type"]) and t != String(s.get("or_type", "")):
		return _no("wrong_type")
	if not _gauge_type(t):
		return _no("no_gauge")
	gauge = GaugeScript.new(CampData.gauge_config(_camp, s, t))
	_action_type = t
	phase = GAUGE
	return {"ok": true, "reason": ""}


func tick(delta: float) -> void:
	if gauge != null:
		gauge.advance(delta)


func freeze() -> void:
	if gauge != null:
		gauge.freeze()


func resume() -> void:
	if gauge != null:
		gauge.resume()


func finish_step() -> Dictionary:
	if phase != GAUGE:
		return _no("no_gauge_running")
	var quality: String = gauge.state()
	_complete(quality)
	return {"ok": true, "reason": "", "quality": quality}


func abandon() -> void:
	if phase != FINISHED:
		phase = ABANDONED
		gauge = null


# ---- inside ----

func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


func _item_no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "used": false, "wrong": false}


func _gauge_type(type: String) -> bool:
	return bool(_camp.get("step_types", {}).get(type, {}).get("gauge", false))


func _slots_left(s: Dictionary) -> int:
	if not s.has("missing"):
		return 0
	var m: Dictionary = s["missing"]
	return (1 if m.has("any") else (m["all"] as Array).size()) - _guess.size()


func _items_complete(s: Dictionary) -> bool:
	return _added.size() >= (s.get("items", []) as Array).size() and _slots_left(s) <= 0


func _judge_missing(s: Dictionary) -> bool:
	if not s.has("missing"):
		return false
	var m: Dictionary = s["missing"]
	var right := true
	if m.has("any"):
		right = (m["any"] as Array).has(_guess[0])
	else:
		for id in m["all"]:
			right = right and _guess.has(id)
	_right_missing = _right_missing or right
	if right:
		_right_items.append_array(_guess)
	_wrong_missing = _wrong_missing or not right
	return not right


func _enter_step(i: int) -> void:
	step_index = i
	_added = []
	_guess = []
	gauge = null
	_action_type = ""
	if i >= (_recipe["steps"] as Array).size():
		_finish()
		return
	var s: Dictionary = _recipe["steps"][i]
	phase = ITEMS if (not (s.get("items", []) as Array).is_empty() or s.has("missing")) else READY
	if phase == READY and String(s["type"]) == "add":
		phase = ITEMS  # an add step with nothing to add (bad data) can't be done: validation catches it


func _after_items(s: Dictionary) -> void:
	if String(s["type"]) == "add" and not s.has("or_type"):
		_action_type = "add"
		_complete("done")
	else:
		phase = READY


func _complete(quality: String) -> void:
	_done.append({"type": _action_type, "quality": quality})
	_enter_step(step_index + 1)


func _finish() -> void:
	var qualities: Array = []
	for entry in _done:
		qualities.append(entry["quality"])
	var status := "full"
	if qualities.has(GaugeScript.CHARRED):
		status = "charcoal"
	elif qualities.has(GaugeScript.RAW) or qualities.has(GaugeScript.SLIGHTLY_BURNT) or _wrong_missing:
		status = "plain"
	var item := String(_camp.get("charcoal", "")) if status == "charcoal" else String(_recipe["items"]["plain" if status == "plain" else "full"])
	_inventory.add(item)
	result = {"status": status, "item": item, "recipe": recipe_id, "completed": _right_missing, "right_items": _right_items.duplicate(), "wrong_missing": _wrong_missing, "steps": _done.duplicate(true)}
	phase = FINISHED
