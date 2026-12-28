extends Node
## Everything that survives between scenes: hearts, backpack, tools, choices.
##
## Rules (Hallasan Roadmap §0, §6):
## - Hearts are stored in half-units (rules.json half_units_per_heart; 1 heart = 2 units),
##   so half-heart damage and healing are exact integers. Display only converts to hearts.
## - Full hearts only at the start of the hike. Healing exists only through items that
##   decoy plants can give (half a heart or a whole heart); those items are not built yet.
##   The scene-start snapshot rule still applies.
## - A traveler at 0 hearts is DOWNED, not dead; a downed traveler can be revived with a
##   healing item (scenes/foraging/revive.gd). The scene ends only when BOTH are downed
##   (travelers_died), or when the stuck-countdown monster kills both outright.
## - Death restarts the current scene with the hearts held at its start.
## - DDEOK (the currency) is the backpack item "ddeok", so it carries over with the backpack.
## - Fernanda's backpack (`inventory`) is restored with the hearts: a death or a
##   restart puts back exactly what it held when the scene began. A new hike starts
##   it with the starting kit (rules.json starting_kit: the 수첩).

const InventoryScript := preload("res://scripts/inventory.gd")
const ToolBeltScript := preload("res://scripts/tool_belt.gd")

## new_hike() has set the state of a new hike (a scene throws away what lies on its ground).
signal hike_started
## `units` is the traveler's new total in half-units, not hearts.
signal hearts_changed(traveler: String, units: int)
## A traveler just reached 0 hearts (still alive in the story: they can be revived).
signal traveler_downed(traveler: String, injury: String)
## A downed traveler stood up again with `units` half-units.
signal traveler_revived(traveler: String, units: int)
## Both travelers are downed: the scene is over. `dead` is the one that went down last.
signal travelers_died(dead: String, survivor: String, injury: String)

const TRAVELERS: Array[String] = ["nestor", "fernanda"]

var game_id: String = "hallasan"
var difficulty: String = "soso"
var controlled: String = "fernanda"  # who the solo player controls
var two_player: bool = false

var heart_units: Dictionary = {}  # traveler -> half-units
var current_scene: String = ""
## Fernanda's backpack. One instance for the whole run (HUDs stay connected to it).
var inventory := InventoryScript.new()
## The breakable tools (Prompt 9c), each its own instance; kept and restored with the backpack.
var tools := ToolBeltScript.new()
## Scenes whose starting tools were already handed out this hike (scene id -> true), so a
## Restart scene does not hand them out twice. A new hike clears it.
var kits_given: Dictionary = {}

## One-time guide prompts already shown (prompt id -> true). Survives a scene restart; a new
## hike clears it.
var guide_seen: Dictionary = {}

var _scene_start_units: Dictionary = {}
var _scene_start_controlled: String = "fernanda"
var _scene_start_inventory: Dictionary = {}
var _scene_start_tools: Dictionary = {}
## The bank handed to the next scene: {"units", "inventory", "tools", "target"}, or {}.
## Stored when a scene ends (store_pending_bank) and applied by the next scene's
## begin_scene(), which makes it that scene's start snapshot. Until then the current
## scene's own start snapshot is untouched, so a Restart scene still returns to it.
var pending_bank: Dictionary = {}
## K0b: what each traveler carries on the body, as plain data (no objects):
## {traveler: {"lost": {part: [sides]}, "death_cause": String}}. `lost` uses the English part keys
## of the disaster data; a paired part lists "left" and/or "right", a single part [""]; a nested
## loss (arm and its hand, leg and foot, jaw with tooth and tongue) is listed on its own.
## death_cause is "" while alive, else the fatal part key or "bleed_out". A dead traveler has 0 hearts.
## Written when a scene hands on (store_pending_bank), applied by begin_scene like the rest of the
## bank, and part of the scene-start snapshot. Read and change it with carried_of / set_carried /
## restore_part. Always copies, never references.
var carried: Dictionary = whole_carried()
var _scene_start_carried: Dictionary = {}
## K2a: a seed a scene rolled this hike (scene id -> int), so a Restart scene lays the same scene out
## again (the camp's pot stays under the same rock). A new hike clears it.
var scene_seeds: Dictionary = {}
## K4a: the recipes whose missing part was guessed right (recipe id -> the item ids that worked). Gained in
## a scene like the backpack: a restart or a death in the scene loses them, leaving the scene keeps them
## (the bank carries them), a new hike clears them.
var recipes_done: Dictionary = {}
## K6a: how many times the helicopter has caught the travelers' fire in the scene they are in. It lives through Restart
## scene (a fresh arrival of the scene is the same scene again), and goes when the scene is left or a new hike starts.
var threat_caught := 0
var _scene_start_recipes_done: Dictionary = {}


func _ready() -> void:
	new_hike()


## Whole hearts a traveler starts with.
func max_hearts() -> int:
	return int(Content.rules.get("hearts_per_traveler", 5))


func units_per_heart() -> int:
	return int(Content.rules.get("half_units_per_heart", 2))


func max_units() -> int:
	return max_hearts() * units_per_heart()


## Whole hearts left (rounded down); pair with has_half() for display.
@warning_ignore("integer_division")
func whole_hearts(traveler: String) -> int:
	return int(heart_units.get(traveler, 0)) / units_per_heart()


## True when the remainder after whole hearts is a partial heart.
func has_half(traveler: String) -> bool:
	return int(heart_units.get(traveler, 0)) % units_per_heart() != 0


## Hearts as a float, for display only. Never use it for rules.
func hearts_for_display(traveler: String) -> float:
	return float(heart_units.get(traveler, 0)) / float(units_per_heart())


func partner_of(traveler: String) -> String:
	return "fernanda" if traveler == "nestor" else "nestor"


## Start of the hike: the only time hearts are full.
func new_hike() -> void:
	for t in TRAVELERS:
		heart_units[t] = max_units()
	inventory.clear()
	tools.clear()
	kits_given.clear()
	guide_seen.clear()
	scene_seeds.clear()
	recipes_done.clear()
	threat_caught = 0
	for entry in Content.starting_kit():  # the 수첩: in every scene-start snapshot, so never lost
		inventory.add(entry["item"], entry["count"])
	current_scene = ""
	pending_bank = {}
	carried = whole_carried()
	begin_scene("")
	hike_started.emit()


## Snapshots hearts and the backpack so restart_scene() can restore them.
## If a pending bank is waiting for exactly this scene, it is applied first, so it
## becomes the scene's start snapshot.
func begin_scene(scene_id: String) -> void:
	if not pending_bank.is_empty() and scene_id == String(pending_bank["target"]):
		_apply_pending_bank()
	if scene_id != current_scene:  # (a restart begins the same scene again: its count stays)
		threat_caught = 0
	current_scene = scene_id
	_scene_start_units = heart_units.duplicate()
	_scene_start_controlled = controlled
	_scene_start_inventory = inventory.snapshot()
	_scene_start_tools = tools.snapshot()
	_scene_start_carried = carried.duplicate(true)
	_scene_start_recipes_done = recipes_done.duplicate(true)
	# Saving goes here later (progress save per scene).


## The current scene is ending: keeps what the travelers carry out, for `target_id`
## (the next scene's id). Nothing live changes. `carried_state` is what they carry on the body
## (the shape of `carried`); empty means what GameState carries now. A dead traveler banks 0 hearts.
func store_pending_bank(target_id: String, carried_state: Dictionary = {}) -> void:
	var out := (carried_state if not carried_state.is_empty() else carried).duplicate(true)
	var units := heart_units.duplicate()
	for t in TRAVELERS:
		if not out.has(t):
			out[t] = _whole_traveler()
		if String(out[t].get("death_cause", "")) != "":
			units[t] = 0
	pending_bank = {"units": units, "inventory": inventory.snapshot(), "tools": tools.snapshot(), "carried": out, "recipes_done": recipes_done.duplicate(true), "target": target_id}


## Nobody lost anything, nobody dead.
static func _whole_traveler() -> Dictionary:
	return {"lost": {}, "death_cause": ""}


static func whole_carried() -> Dictionary:
	return {"nestor": _whole_traveler(), "fernanda": _whole_traveler()}


## A copy of what `traveler` carries: {"lost": {part: [sides]}, "death_cause": String}.
func carried_of(traveler: String) -> Dictionary:
	return (carried.get(traveler, _whole_traveler()) as Dictionary).duplicate(true)


## Sets what `traveler` carries (copied in). A death_cause also sets their hearts to 0.
func set_carried(traveler: String, lost: Dictionary, death_cause: String) -> void:
	carried[traveler] = {"lost": lost.duplicate(true), "death_cause": death_cause}
	if death_cause != "" and int(heart_units.get(traveler, 0)) != 0:
		heart_units[traveler] = 0
		hearts_changed.emit(traveler, 0)


## Gives one lost part back (healing): `side` is "left", "right" or "" for a single part. A part
## whose last side comes back is dropped from the list. False if it was not lost.
func restore_part(traveler: String, part: String, side: String = "") -> bool:
	var lost: Dictionary = carried[traveler]["lost"]
	if not lost.has(part) or not (lost[part] as Array).has(side):
		return false
	(lost[part] as Array).erase(side)
	if (lost[part] as Array).is_empty():
		lost.erase(part)
	return true


## A scene that starts the hike over from whole, living travelers (the eruption).
func clear_carried() -> void:
	carried = whole_carried()


func has_pending_bank() -> bool:
	return not pending_bank.is_empty()


## Throws the pending bank away (Restart scene from the end of a scene).
func discard_pending_bank() -> void:
	pending_bank = {}


func _apply_pending_bank() -> void:
	var bank := pending_bank
	pending_bank = {}
	heart_units = bank["units"].duplicate()
	inventory.restore(bank["inventory"])
	if bank.has("tools"):
		tools.restore(bank["tools"])
	if bank.has("carried"):
		carried = (bank["carried"] as Dictionary).duplicate(true)
	if bank.has("recipes_done"):
		recipes_done = (bank["recipes_done"] as Dictionary).duplicate(true)
	for t in TRAVELERS:
		hearts_changed.emit(t, heart_units[t])


## Re-takes the tool part of the scene-start snapshot (a scene that hands out starting tools
## after begin_scene() calls this, so a restart gives them back).
func snapshot_tools_start() -> void:
	_scene_start_tools = tools.snapshot()


## Death → restart the current scene with what they had when it began.
func restart_scene() -> void:
	heart_units = _scene_start_units.duplicate()
	controlled = _scene_start_controlled  # a revive may have handed control to the partner
	inventory.restore(_scene_start_inventory)
	tools.restore(_scene_start_tools)
	carried = _scene_start_carried.duplicate(true)
	recipes_done = _scene_start_recipes_done.duplicate(true)
	for t in TRAVELERS:
		hearts_changed.emit(t, heart_units[t])


## What the pause menu's Quit screen does. The tests replace both functions, so nothing ever
## really quits or changes scene there.
var main_menu_fn: Callable = _change_scene  ## called with the main menu scene's path
var quit_fn: Callable = _quit_game


## Pause menu, Quit, Exit to Main Menu: unpauses, a new hike (the state a new game has; progress is
## lost) and the main menu scene (data/series/main_menu.json).
func exit_to_main_menu() -> void:
	get_tree().paused = false
	new_hike()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/series/main_menu.json"))
	main_menu_fn.call(String((parsed as Dictionary).get("main_menu_scene", "")) if parsed is Dictionary else "")


## Pause menu, Quit, Quit to Desktop.
func quit_to_desktop() -> void:
	get_tree().paused = false
	quit_fn.call()


func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)


func _quit_game() -> void:
	get_tree().quit()


## A wrong or too-slow answer: exactly one whole heart. Returns true if this hit killed them both.
func damage(traveler: String, injury: String) -> bool:
	return damage_units(traveler, units_per_heart(), injury)


## Lowers a traveler by `units` half-units (floor 0). A traveler reaching 0 is downed
## (traveler_downed); when that downs both, travelers_died fires once. A downed traveler takes
## no further damage. Returns true if both travelers are downed afterwards (the scene is over).
func damage_units(traveler: String, units: int, injury: String = "") -> bool:
	if is_downed(traveler):
		return all_downed()  # nothing more to take; the end was announced once
	heart_units[traveler] = max(0, int(heart_units[traveler]) - units)
	hearts_changed.emit(traveler, heart_units[traveler])
	if units > 0:
		Vibration.rumble(0.6, 250, Vibration.device_for(traveler))  # a hit
	if heart_units[traveler] == 0:
		Vibration.rumble(1.0, 600, Vibration.device_for(traveler))  # going downed
		traveler_downed.emit(traveler, injury)
		if all_downed():
			travelers_died.emit(traveler, partner_of(traveler), injury)
	return all_downed()


## Raises a traveler by `units` half-units, capped at max. The downed can't be healed this
## way (revive() stands them up).
func heal(traveler: String, units: int) -> void:
	if is_downed(traveler):
		return
	heart_units[traveler] = min(max_units(), int(heart_units[traveler]) + units)
	hearts_changed.emit(traveler, heart_units[traveler])


## Stands a downed traveler up with `units` half-units (at least 1, at most max). False if
## they were not downed, or are dead (K2a: a death_cause is for good, nothing revives it).
func revive(traveler: String, units: int) -> bool:
	if not is_downed(traveler) or is_dead(traveler):
		return false
	heart_units[traveler] = clampi(units, 1, max_units())
	hearts_changed.emit(traveler, heart_units[traveler])
	traveler_revived.emit(traveler, heart_units[traveler])
	Vibration.rumble(0.5, 350, Vibration.device_for(traveler))  # a revive completing
	return true


## K4a: the recipe's missing part was guessed right. Only the first time counts: true then, false if it
## was done already. `items` are the item ids that worked.
func complete_recipe(recipe_id: String, items: Array) -> bool:
	if recipes_done.has(recipe_id):
		return false
	recipes_done[recipe_id] = items.duplicate()
	return true


func is_recipe_done(recipe_id: String) -> bool:
	return recipes_done.has(recipe_id)


## The item ids that worked in a completed recipe ([] if it is not).
func recipe_done_items(recipe_id: String) -> Array:
	return (recipes_done.get(recipe_id, []) as Array).duplicate()


## K2a: the traveler carries a death_cause (a corpse). Dead is for good; downed is not.
func is_dead(traveler: String) -> bool:
	return String((carried.get(traveler, {}) as Dictionary).get("death_cause", "")) != ""


## Hearts above 0.
func is_alive(traveler: String) -> bool:
	return int(heart_units.get(traveler, 0)) > 0


## At 0 hearts: lying down, waiting for a revive.
func is_downed(traveler: String) -> bool:
	return int(heart_units.get(traveler, 0)) <= 0


func all_downed() -> bool:
	for t in TRAVELERS:
		if not is_downed(t):
			return false
	return true


func time_limit(word: String) -> float:
	var d: Dictionary = Content.rules["difficulty"][difficulty]
	var base := float(Content.rules.get("base_seconds_per_syllable", 6.0))
	return base * word.length() * float(d["time_scale"])


# Saving (progress, series save, carry-over code) is not built yet.
