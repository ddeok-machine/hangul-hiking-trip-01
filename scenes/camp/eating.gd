extends RefCounted
## Eating a dish, with no nodes and no mountain names: the camp block and the state are passed in.
## `state` is what holds the travelers (GameState, or anything with heart_units, carried_of,
## set_carried, restore_part, heal, revive, is_downed, max_units); `inventory` is the bag the dish
## is taken from.
##
##   Eating.eat(camp, state, traveler, item_id, inventory, part := "", side := "", rules := {}) -> Dictionary
##   Eating.options(camp, state, traveler, item_id) -> {options, blocked}
##   Eating.revives(camp, item_id) -> bool   (K5b: a dead traveler may take it)
##
## eat() returns {ok, reason, ...}. A refusal keeps the dish. On success: {ok: true, reason: "",
## traveler, item, recipe, full, units_added, hearts_before, hearts_after, restored (null or
## {part, side}), blocked ([{part, side, blocked_by}] lost parts of this dish that must wait for
## another), revived (a dead traveler stood up), effect}.
##
## A full dish restores ONE part on one side. part_choice "auto": the first of the dish's parts
## (data order) that is lost and can grow back, left side first. part_choice "player": the `part`
## and `side` given (a paired part with no side takes the first side that can grow back); with
## none given and something to grow back the eat is refused ("choice_needed", options listed).
## A plain dish gives hearts only. A dead traveler (death_cause set) takes only a full dish whose
## recipe has revives: it clears the death, restores the fatal part (none for bleed_out) and
## gives its units; the other lost parts stay lost.
##
## K5a: `rules` (the camp passes both; the rest of the game and the K1 checks pass none):
##   refuse_unneeded  a traveler at full hearts, with nothing the dish could regrow (a full dish: none of
##                    its parts lost, or growable only as a blocked one's wait; a plain dish: never),
##                    is refused ("not_needed") and the dish is kept
##   defer_choice     a full dish whose part the player would choose (part_choice "player"), with no part
##                    given: if the eater lost anything it is refused ("choice_todo") and kept; with
##                    nothing lost it gives hearts only (the choosing itself comes later)
## A refusal keeps the dish, the hearts and the body exactly as they were.

const CampData := preload("res://scenes/camp/camp_data.gd")


static func eat(camp: Dictionary, state, traveler: String, item_id: String, inventory, part := "", side := "", rules := {}) -> Dictionary:
	var rid := CampData.recipe_of_item(camp, item_id)
	if rid == "":
		return _no("not_a_dish")
	if inventory.count(item_id) < 1:
		return _no("not_held")
	var recipe: Dictionary = CampData.recipe(camp, rid)
	var full := CampData.is_full_item(camp, item_id)
	var carried: Dictionary = state.carried_of(traveler)
	var dead := String(carried.get("death_cause", "")) != ""
	var units := int(recipe["units"])
	var before := int(state.heart_units.get(traveler, 0))
	var out := {"ok": true, "reason": "", "traveler": traveler, "item": item_id, "recipe": rid, "full": full, "units_added": 0,
		"hearts_before": before, "hearts_after": before, "restored": null, "blocked": [], "revived": false, "effect": String(recipe.get("effect", ""))}
	if dead:
		if not (full and bool(recipe.get("revives", false))):
			return _no("dead_needs_full_revive")
		inventory.remove(item_id)
		var cause := String(carried["death_cause"])
		var lost: Dictionary = carried["lost"]
		state.set_carried(traveler, lost, "")
		if cause != "bleed_out" and lost.has(cause):
			var sides: Array = lost[cause]
			var fatal_side: String = String(sides[0])
			if state.restore_part(traveler, cause, fatal_side):
				out["restored"] = {"part": cause, "side": fatal_side}
		out["revived"] = bool(state.revive(traveler, units))
		out["hearts_after"] = int(state.heart_units.get(traveler, 0))
		out["units_added"] = out["hearts_after"] - before
		return out
	var found := options(camp, state, traveler, item_id)
	out["blocked"] = found["blocked"]
	if bool(rules.get("refuse_unneeded", false)) and before >= int(state.max_units()):
		var could: bool = full and not ((found["options"] as Array).is_empty() and (found["blocked"] as Array).is_empty())
		if not could:
			var unneeded := _no("not_needed")
			unneeded["blocked"] = found["blocked"]
			return unneeded
	if bool(rules.get("defer_choice", false)) and full and String(recipe["part_choice"]) == "player" and part == "" and side == "" and not (state.carried_of(traveler)["lost"] as Dictionary).is_empty():
		var later := _no("choice_todo")
		later["options"] = found["options"]
		later["blocked"] = found["blocked"]
		return later
	var pick: Dictionary = {}
	if full:
		if String(recipe["part_choice"]) == "player":
			if part != "" or side != "":
				pick = _chosen(found["options"], part, side)
				if pick.is_empty():
					var refused := _no("part_not_available")
					refused["options"] = found["options"]
					refused["blocked"] = found["blocked"]
					return refused
			elif not (found["options"] as Array).is_empty():
				var asked := _no("choice_needed")
				asked["options"] = found["options"]
				asked["blocked"] = found["blocked"]
				return asked
		elif not (found["options"] as Array).is_empty():
			pick = found["options"][0]
	inventory.remove(item_id)
	if bool(state.is_downed(traveler)):
		state.revive(traveler, units)
	else:
		state.heal(traveler, units)
	out["hearts_after"] = int(state.heart_units.get(traveler, 0))
	out["units_added"] = out["hearts_after"] - before
	if not pick.is_empty() and state.restore_part(traveler, String(pick["part"]), String(pick["side"])):
		out["restored"] = {"part": pick["part"], "side": pick["side"]}
	return out


## K5b: true if a dead traveler can take this item: a FULL dish whose recipe revives (never a plain one).
static func revives(camp: Dictionary, item_id: String) -> bool:
	var rid := CampData.recipe_of_item(camp, item_id)
	return rid != "" and CampData.is_full_item(camp, item_id) and bool(CampData.recipe(camp, rid).get("revives", false))


## What a full dish of this item could regrow now: {options: [{part, side}] in the order auto takes
## them, blocked: [{part, side, blocked_by}]}. Parts come from the recipe, or every lost part for "any".
static func options(camp: Dictionary, state, traveler: String, item_id: String) -> Dictionary:
	var rid := CampData.recipe_of_item(camp, item_id)
	var found := {"options": [], "blocked": []}
	if rid == "":
		return found
	var lost: Dictionary = state.carried_of(traveler)["lost"]
	var parts: Variant = CampData.recipe(camp, rid).get("parts", [])
	var list: Array = lost.keys() if parts is String else parts
	for part in list:
		var gone: Array = lost.get(part, [])
		for side in CampData.SIDE_ORDER:
			if not gone.has(side):
				continue
			var need := CampData.blocked_by(camp, lost, String(part), side)
			if need == "":
				found["options"].append({"part": part, "side": side})
			else:
				found["blocked"].append({"part": part, "side": side, "blocked_by": need})
	return found


static func _chosen(opts: Array, part: String, side: String) -> Dictionary:
	for entry in opts:
		if entry["part"] == part and (side == "" or entry["side"] == side):
			return entry
	return {}


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
