extends RefCounted
## Reading and checking a mountain's `camp` block (data/mountains/<id>.json). Static helpers over
## the block passed in: nothing here knows a mountain, a recipe or an item by name.

const SIDE_ORDER: Array[String] = ["left", "right", ""]


## The camp block of a mountain ({} if it has none).
static func of_mountain(mountain_id: String) -> Dictionary:
	return Content.mountain(mountain_id).get("camp", {})


static func recipe(camp: Dictionary, recipe_id: String) -> Dictionary:
	return camp.get("recipes", {}).get(recipe_id, {})


static func is_ingredient(camp: Dictionary, item_id: String) -> bool:
	return (camp.get("ingredients", []) as Array).has(item_id)


## The recipe id a dish item belongs to ("" if it is not a dish of this camp's recipes).
static func recipe_of_item(camp: Dictionary, item_id: String) -> String:
	for id in camp.get("recipes", {}):
		var items: Dictionary = camp["recipes"][id].get("items", {})
		if items.get("full", "") == item_id or items.get("plain", "") == item_id:
			return String(id)
	return ""


## True for the full dish item of a recipe, false for its plain one or a non-dish.
static func is_full_item(camp: Dictionary, item_id: String) -> bool:
	var id := recipe_of_item(camp, item_id)
	return id != "" and camp["recipes"][id]["items"]["full"] == item_id


## K4a: note id -> the recipe ids it teaches (camp.note_links; the keys starting with "_" are comments).
static func note_links(camp: Dictionary) -> Dictionary:
	var out := {}
	var links: Dictionary = camp.get("note_links", {})
	for note_id in links:
		if not String(note_id).begins_with("_"):
			out[String(note_id)] = links[note_id]
	return out


## The note that teaches `recipe_id` ("" if none).
static func note_of_recipe(camp: Dictionary, recipe_id: String) -> String:
	var links := note_links(camp)
	for note_id in links:
		if (links[note_id] as Array).has(recipe_id):
			return String(note_id)
	return ""


## The recipes the notes in `held` (note ids) teach, in the order of camp.recipes.
static func known_recipes(camp: Dictionary, held: Array) -> Array:
	var out: Array = []
	for id in camp.get("recipes", {}):
		if held.has(note_of_recipe(camp, String(id))):
			out.append(String(id))
	return out


## True if a step of the recipe leaves a part out for the player to guess.
static func has_missing(camp: Dictionary, recipe_id: String) -> bool:
	for step in recipe(camp, recipe_id).get("steps", []):
		if step.has("missing"):
			return true
	return false


## The items the missing parts of a recipe take (the right guesses, every step's together).
static func missing_items(camp: Dictionary, recipe_id: String) -> Array:
	var out: Array = []
	for step in recipe(camp, recipe_id).get("steps", []):
		if step.has("missing"):
			out.append_array(step["missing"].get("any", step["missing"].get("all", [])))
	return out


## The gauge config of a step: the step's own gauge over its type's. {} for a step with no gauge.
static func gauge_config(camp: Dictionary, step: Dictionary, type: String) -> Dictionary:
	if not bool(camp.get("step_types", {}).get(type, {}).get("gauge", false)):
		return {}
	var config: Dictionary = (camp.get("gauge", {}).get(type, {}) as Dictionary).duplicate()
	if step.has("gauge") and String(step.get("type", "")) == type:
		config.merge(step["gauge"], true)
	return config


## The part a lost `part` on `side` is waiting for (the part that must be back first), or "".
static func blocked_by(camp: Dictionary, lost: Dictionary, part: String, side: String) -> String:
	var need := String(camp.get("regrowth", {}).get(part, {}).get("needs", ""))
	if need == "":
		return ""
	var gone: Array = lost.get(need, [])
	if gone.is_empty():
		return ""
	if gone.has(side) or side == "" or gone.has(""):
		return need
	return ""


## Every body part id of the parts a recipe can regrow (the string "any" gives `all_parts`).
static func recipe_parts(camp: Dictionary, recipe_id: String, all_parts: Array) -> Array:
	var parts: Variant = recipe(camp, recipe_id).get("parts", [])
	return all_parts.duplicate() if parts is String and parts == "any" else (parts as Array).duplicate()


## Every problem found in `camp` as text; [] when the block is fine. `items` is Content.items-like
## (id -> definition), `part_ids` the body parts of the mountain's disaster data.
static func problems(camp: Dictionary, items: Dictionary, part_ids: Array) -> Array:
	var out: Array = []
	var step_types: Dictionary = camp.get("step_types", {})
	var cookware: Array = camp.get("cookware", [])
	for type in step_types:
		var def: Dictionary = step_types[type]
		if bool(def.get("gauge", false)) and not (camp.get("gauge", {}) as Dictionary).has(type):
			out.append("step type '%s' has a gauge but no thresholds" % type)
		elif bool(def.get("gauge", false)):
			out.append_array(_gauge_problems(camp["gauge"][type], bool(def.get("burns", false)), "gauge '%s'" % type))
	var ingredients: Array = camp.get("ingredients", [])
	for id in ingredients:
		if not items.has(id):
			out.append("ingredient '%s' is not an item" % id)
	if not items.has(String(camp.get("charcoal", ""))):
		out.append("charcoal is not an item")
	for part in camp.get("regrowth", {}):
		if not part_ids.has(part) or not part_ids.has(String(camp["regrowth"][part].get("needs", ""))):
			out.append("regrowth '%s' names an unknown part" % part)
	if camp.get("recipes", {}).is_empty():
		out.append("no recipes")
	for rid in camp.get("recipes", {}):
		out.append_array(_recipe_problems(camp, String(rid), items, part_ids, step_types, cookware, ingredients))
	if camp.has("note_links"):
		var links := note_links(camp)
		for note_id in links:
			if not items.has(note_id):
				out.append("note link '%s' is not an item" % note_id)
			for rid in links[note_id]:
				if not camp.get("recipes", {}).has(rid):
					out.append("note '%s' teaches an unknown recipe '%s'" % [note_id, rid])
		for rid in camp.get("recipes", {}):
			var teachers := 0
			for note_id in links:
				teachers += (links[note_id] as Array).count(rid)
			if teachers != 1:
				out.append("%s: %d notes teach it (want exactly 1)" % [rid, teachers])
	return out


static func _gauge_problems(config: Dictionary, burns: bool, label: String) -> Array:
	var out: Array = []
	if float(config.get("done_at", 0.0)) <= 0.0:
		out.append("%s needs a done_at above 0" % label)
	if burns:
		var done := float(config.get("done_at", 0.0))
		var burnt := float(config.get("slightly_burnt_at", -1.0))
		var charred := float(config.get("charred_at", -1.0))
		if not (done < burnt and burnt < charred):
			out.append("%s needs done_at < slightly_burnt_at < charred_at" % label)
	elif config.has("slightly_burnt_at") or config.has("charred_at"):
		out.append("%s never burns, so it has no burn thresholds" % label)
	return out


static func _recipe_problems(camp: Dictionary, rid: String, items: Dictionary, part_ids: Array, step_types: Dictionary, cookware: Array, ingredients: Array) -> Array:
	var out: Array = []
	var r: Dictionary = camp["recipes"][rid]
	var steps: Array = r.get("steps", [])
	if steps.size() < 2 or steps.size() > 4:
		out.append("%s: %d steps (want 2 to 4)" % [rid, steps.size()])
	var named: Array = []  # the items a recipe gives, one of each per dish
	var accepted: Array = []  # the items a missing part takes
	for i in steps.size():
		var step: Dictionary = steps[i]
		var label := "%s step %d" % [rid, i + 1]
		for key in ["type", "or_type"]:
			if step.has(key) and not step_types.has(String(step[key])):
				out.append("%s: unknown step type '%s'" % [label, str(step[key])])
		for id in step.get("items", []):
			if not ingredients.has(id):
				out.append("%s: '%s' is not an ingredient" % [label, id])
			if named.has(id):
				out.append("%s: '%s' is used twice in the recipe" % [label, id])
			named.append(id)
		if step.has("missing"):
			var missing: Dictionary = step["missing"]
			if missing.has("any") == missing.has("all"):
				out.append("%s: a missing part has either any or all" % label)
			var list: Array = missing.get("any", missing.get("all", []))
			if list.size() < 2:
				out.append("%s: a missing part lists at least two items" % label)
			for id in list:
				if not ingredients.has(id):
					out.append("%s: '%s' is not an ingredient" % [label, id])
				accepted.append(id)
		if String(step.get("type", "")) == "add" and not step.has("items") and not step.has("missing"):
			out.append("%s: an add step needs items or a missing part" % label)
		if step.has("gauge"):
			var t := String(step.get("type", ""))
			var base: Dictionary = camp.get("gauge", {}).get(t, {})
			var merged := base.duplicate()
			merged.merge(step["gauge"], true)
			out.append_array(_gauge_problems(merged, bool(step_types.get(t, {}).get("burns", false)), label + " gauge"))
	for id in named + accepted:
		if not items.has(id):
			out.append("%s: '%s' is not an item" % [rid, id])
		if accepted.has(id) and named.has(id):
			out.append("%s: '%s' is both given and missing" % [rid, id])
	var dish_items: Dictionary = r.get("items", {})
	for kind in ["full", "plain"]:
		var item_id := String(dish_items.get(kind, ""))
		if not items.has(item_id) or String(items[item_id].get("kind", "")) != "dish":
			out.append("%s: %s item '%s' is not a dish item" % [rid, kind, item_id])
	if items.has(String(dish_items.get("full", ""))) and items.has(String(dish_items.get("plain", ""))):
		if items[dish_items["full"]].get("name_ko", "") != items[dish_items["plain"]].get("name_ko", ""):
			out.append("%s: the full and the plain item have different name_ko" % rid)
		if dish_items["full"] == dish_items["plain"]:
			out.append("%s: full and plain are the same item" % rid)
	if int(r.get("units", 0)) < 1:
		out.append("%s: units must be at least 1" % rid)
	var parts: Variant = r.get("parts", [])
	if parts is Array:
		if (parts as Array).is_empty():
			out.append("%s: no parts" % rid)
		for part in parts:
			if not part_ids.has(part):
				out.append("%s: unknown part '%s'" % [rid, part])
	elif not (parts is String and parts == "any"):
		out.append("%s: parts is a list or the string any" % rid)
	if not ["auto", "player"].has(String(r.get("part_choice", ""))):
		out.append("%s: part_choice is auto or player" % rid)
	if r.get("setups", []).is_empty():
		out.append("%s: no cookware setup" % rid)
	for setup in r.get("setups", []):
		for c in setup.get("cookware", []):
			if not cookware.has(c):
				out.append("%s: unknown cookware '%s'" % [rid, c])
		for tool_id in setup.get("tools", []):
			if not items.has(tool_id) or String(items[tool_id].get("kind", "")) != "tool":
				out.append("%s: '%s' is not a tool" % [rid, tool_id])
	return out
