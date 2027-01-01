extends RefCounted
## One player's cooking station, no nodes and no mountain names: the recipe list, the dish being
## cooked and what each input does. DishRun and Gauge own every rule of the dish; this only calls
## them and feeds the gauge (how fast it moves) from what the player does. Everything it needs comes
## from the camp's `cook` block and from `host`:
##   inventory, tools     the backpack and the tool belt (anything with count / remove / add)
##   cookware  Callable   () -> Array of the cookware ids the camp has right now
##   pool      CookwarePool (optional) the cookware the stations share: a dish holds what it uses
##   feed_info Callable   (num) -> {show, ok, reason}: the "Feed the fire" row of the list (optional)
##   feed      Callable   (num) -> {result, text}: the row was chosen (optional)
##   known     Callable   () -> Array of the recipe ids the player may cook (those whose note was found, K4a)
##   completed Callable   (recipe_id) -> true if the recipe's missing part was guessed right (optional)
##   name      Callable   (item_id) -> the item's Korean name
##   eaters    Callable   (num, item_id) -> Array of traveler ids who may eat now, the player's own first (K5a; optional;
##                        K5b: the dead too for a dish that revives)
##   eat       Callable   (num, item_id, who[, part, side]) -> {ok, text}: `who` eats the dish (K5a; optional; with both of
##                        these a finished dish is offered: "Eat now" or "Keep", then "Who eats?" when more than one may).
##                        K5b: {ok: false, ask: "part", parts, blocked} asks "Which part?": the rows, the blocked ones
##                        greyed, Cancel back; a row calls it again with part and side
##   who_label Callable   (id) -> how "Who eats?" names a traveler (K5b; optional: the capitalised id)
##   threat_rows Callable (num) -> Array of {id, text, ok, reason}: the hiding choices the list adds above the recipes
##                        while a helicopter sweep is on (K6a; optional; [] when none)
##   threat_pick Callable (num, id) -> {ok, text}: such a row was chosen (K6a)
##   sleep_info  Callable (num) -> {show, ok, reason, voted, note}: the last row of the list, "Go to sleep" (K7; optional).
##               `voted`: this player chose it and waits for the other; `note`: what the other player's wish says
##   sleep       Callable (num) -> {result: "going" | "waiting" | "refused", text}: the second press on that row
##   sleep_cancel Callable (num): the waiting player changed their mind
##   night_block Callable () -> String: "" or why no new dish can be started (the night is full)
##
## The input is one verb at a time (handle): "up" "down" "left" "right" "interact" "done" "cancel".
## Every station has its own number, its own run and reads nothing of the others' (K3b); they share the
## backpack and the cookware pool. A suspended station (its player is downed, or the fire is out)
## shows nothing and does nothing, and its dish is frozen where it stood until it is resumed.

const DishRun := preload("res://scenes/camp/dish_run.gd")
const CampData := preload("res://scenes/camp/camp_data.gd")
const Gauge := preload("res://scenes/camp/gauge.gd")

signal finished(result: Dictionary)  ## a dish is done: DishRun's result, the item already in the backpack
signal changed

const CLOSED := "closed"
const LIST := "list"
const COOKING := "cooking"
const DONE := "done"  ## K5a: a dish is finished; its panel offers "Eat now" or "Keep"
const WHO := "who"  ## K5a: "Who eats?" (the travelers, then Cancel)
const PART := "part"  ## K5b: "Which part?" (the parts that can grow back, the blocked ones greyed, then Cancel)

const DIRS: Array[String] = ["up", "right", "down", "left"]  ## the order a stirring hand goes round

var num := 1
var state := CLOSED
var cursor := 0  ## the recipe the list points at
var item_cursor := 0  ## the item the add list points at
var choice_index := 0  ## the way an either-or step is pointed at
var message := ""
var message_left := 0.0
var run = null  ## DishRun while a dish is on (null otherwise)
var recipe_id := ""
var result: Dictionary = {}  ## the last finished dish
var giving_up := false
var giving_up_left := 0.0
var frozen := false
var suspended := false  ## the station can't be used now (downed player, fire out): its dish waits
var on_feed := false  ## the list points at the "Feed the fire" row
var on_threat := -1  ## K6a: the list points at the hiding row with this index (-1: none), above the "Feed the fire" row
var on_sleep := false  ## K7: the list points at the last row, "Go to sleep"
var sleep_asked := false  ## K7: "Sleep now? The night is over." is up; the next press of interact on the row is the choice
var sleep_asked_left := 0.0
var choosing := false  ## an either-or step waits for the player's way
var offer_item := ""  ## the finished dish the panel offers (it is in the backpack)
var offer_cursor := 0  ## 0 "Eat now", 1 "Keep"
var who_list: Array = []  ## the travelers "Who eats?" lists
var who_cursor := 0  ## one of them, or Cancel after the last
var part_rows: Array = []  ## K5b: the parts "Which part?" lists: {part, side, label}
var part_blocked: Array = []  ## K5b: the parts that must wait, shown greyed: {part, side, label, reason}
var part_cursor := 0  ## one of part_rows, or Cancel after the last (a blocked row is never pointed at)
var part_who := ""  ## K5b: who the question is for
var taps := 0  ## grating taps this step
var heat_left := 0.0  ## seconds of steep the stones in the water still give
var stir_credit := 0.0  ## seconds of stirring the last turns still give
var cue := "none"  ## roast: none, waiting, shown, hit or missed
var cue_left := 0.0
var rate_mult := 1.0
var gauge_type := ""  ## the type of the running gauge ("" while none runs)

var _cfg: Dictionary
var _camp: Dictionary
var _host: Dictionary
var _gcfg: Dictionary = {}
var _taken: Array = []  ## items given to this dish
var _seen_step := -1
var _stir_dir := -1
var _stir_turn := 0.0
var _stir_prev := INF
var _options: Array = []
var _pool = null  ## CookwarePool or null
var _picked := ""  ## the item the add list points at, followed as the list changes


func _init(cook_cfg: Dictionary, camp: Dictionary, number: int, host: Dictionary) -> void:
	_cfg = cook_cfg
	_camp = camp
	num = number
	_host = host
	_pool = host.get("pool", null)


# ---- State ----

func is_open() -> bool:
	return state != CLOSED


func is_cooking() -> bool:
	return state == COOKING and run != null


## Closed, ready to open again, nothing on (what Restart scene does).
func reset() -> void:
	_release()
	suspended = false
	on_feed = false
	on_threat = -1
	on_sleep = false
	_picked = ""
	_clear_offer()
	run = null
	state = CLOSED
	recipe_id = ""
	result = {}
	cursor = 0
	_clear_step()
	_taken = []
	giving_up = false
	message = ""
	message_left = 0.0
	choosing = false
	_seen_step = -1
	changed.emit()


func open() -> bool:
	if state != CLOSED:
		return false
	state = LIST
	on_feed = known().is_empty() and bool(feed_info().get("show", false))  # no recipes: the pointer starts on the fire's row
	on_threat = 0 if known().is_empty() and not on_feed and not threat_rows().is_empty() else -1  # (or on the first hiding row)
	on_sleep = known().is_empty() and not on_feed and on_threat < 0 and bool(sleep_info().get("show", false))  # (or on the last row)
	cursor = clampi(cursor, 0, maxi(known().size() - 1, 0))
	_clear_message()
	changed.emit()
	return true


func close() -> bool:
	if state != LIST:
		return false
	state = CLOSED
	_clear_message()
	changed.emit()
	return true


func set_frozen(on: bool) -> void:
	frozen = on
	_apply_freeze()


## Suspends the station (or lets it go on). An open list closes; a dish keeps everything it has and its
## gauge stops where it stands.
func set_suspended(on: bool) -> void:
	if suspended == on:
		return
	suspended = on
	if on and (state == LIST or state == DONE or state == WHO or state == PART):
		state = CLOSED
		on_feed = false
		on_threat = -1
		on_sleep = false
		_clear_offer()
		_clear_message()
	_apply_freeze()
	changed.emit()


func _apply_freeze() -> void:
	if run != null:
		if frozen or suspended:
			run.freeze()
		else:
			run.resume()


## The cookware this station may use now: what the camp has, less what other stations' dishes hold.
func free_cookware() -> Array:
	var present: Array = _host["cookware"].call()
	return _pool.available(num, present) if _pool != null else present


func _release() -> void:
	if _pool != null:
		_pool.release(num)


## Holds the cookware of every setup this dish could still use (all that lack nothing now).
func _claim_all() -> void:
	if _pool == null:
		return
	var setups: Array = CampData.recipe(_camp, recipe_id).get("setups", [])
	var lack: Array = run.lacking()
	var keep: Array = []
	for i in setups.size():
		if (lack[i]["cookware"] as Array).is_empty() and (lack[i]["tools"] as Array).is_empty():
			for c in setups[i].get("cookware", []):
				if not keep.has(c):
					keep.append(c)
	_pool.claim(num, keep)


## The way was chosen: only the cookware of the setups that work that way stay held. Where several setups
## work (a soak needs only the pot, a setup with stones has it too), those that take the fewest cookware
## are the ones kept, so the stones stay free for the other station.
func _narrow(type: String) -> void:
	var need := _cookware_for(type)
	if _pool == null or need == "":
		return
	var setups: Array = CampData.recipe(_camp, recipe_id).get("setups", [])
	var lack: Array = run.lacking()
	var fewest := 999
	for i in setups.size():
		if (lack[i]["cookware"] as Array).is_empty() and (lack[i]["tools"] as Array).is_empty() and (setups[i].get("cookware", []) as Array).has(need):
			fewest = mini(fewest, (setups[i].get("cookware", []) as Array).size())
	var keep: Array = []
	for i in setups.size():
		if (lack[i]["cookware"] as Array).is_empty() and (lack[i]["tools"] as Array).is_empty() and (setups[i].get("cookware", []) as Array).has(need) and (setups[i].get("cookware", []) as Array).size() == fewest:
			for c in setups[i].get("cookware", []):
				if not keep.has(c):
					keep.append(c)
	if not keep.is_empty():
		_pool.claim(num, keep)


# ---- The list ----

func known() -> Array:
	return (_host["known"] as Callable).call()


## The known recipes: {id, name, ok, reason, unfinished}. `unfinished`: the recipe leaves a part out that has
## not been guessed right yet (the list marks it with "?"; the reason never says what that part takes).
func recipes() -> Array:
	var out: Array = []
	for id in known():
		var reason := reason_for(String(id))
		out.append({"id": String(id), "name": String(CampData.recipe(_camp, String(id)).get("name_ko", id)), "ok": reason == "", "reason": reason, "unfinished": CampData.has_missing(_camp, String(id)) and not is_completed(String(id))})
	return out


## True if the recipe's missing part was guessed right (it counts as given: only what is right goes in).
func is_completed(id: String) -> bool:
	return _host.has("completed") and bool((_host["completed"] as Callable).call(id))


## Why a recipe can't be cooked now ("" if it can): a tool or cookware missing, an ingredient it names
## missing, or nothing left to put in the part its note leaves out. Never says what that part takes.
func reason_for(id: String) -> String:
	var night := night_block()
	if night != "":
		return night
	var present: Array = _host["cookware"].call()
	var probe = DishRun.new(_camp, id, _host["inventory"], present, _host["tools"])
	var texts: Dictionary = _cfg["texts"]
	var out: Array = []
	var best: Dictionary = {}
	var best_count := 99999
	var lack: Array = probe.lacking()
	for entry in lack:
		var count: int = (entry["cookware"] as Array).size() + (entry["tools"] as Array).size()
		if count < best_count:
			best_count = count
			best = entry
	if best_count > 0 and not best.is_empty():
		var names: Array = []
		for c in best["cookware"]:
			names.append(String(_cfg["cookware_names"].get(c, c)))
		for t in best["tools"]:
			names.append(String((_host["name"] as Callable).call(t)))
		out.append(String(texts["missing_gear"]).replace("{list}", ", ".join(names)))
	elif _pool != null and not best.is_empty():
		var busy := _busy_names(id, present, probe)
		if not busy.is_empty():
			out.append(String(texts["in_use"]).replace("{list}", " and ".join(busy)))
	var named: Array = []
	var slots := 0
	var done := is_completed(id)
	var one_of: Array = []  # a completed part that takes any of these: one of them must be held
	for step in CampData.recipe(_camp, id).get("steps", []):
		named.append_array(step.get("items", []))
		if step.has("missing"):
			if not done:
				slots += 1 if step["missing"].has("any") else (step["missing"]["all"] as Array).size()
			elif step["missing"].has("all"):
				named.append_array(step["missing"]["all"])  # counts as given
			else:
				one_of.append(step["missing"]["any"])
	var absent: Array = []
	for item in named:
		if int(_host["inventory"].count(item)) < 1:
			absent.append(String((_host["name"] as Callable).call(item)))
	if not absent.is_empty():
		out.append(String(texts["missing_item"]).replace("{list}", ", ".join(absent)))
	for options in one_of:
		var held := false
		var names: Array = []
		for item in options:
			held = held or int(_host["inventory"].count(item)) >= 1
			names.append(String((_host["name"] as Callable).call(item)))
		if not held:
			out.append(String(texts["missing_one_of"]).replace("{list}", ", ".join(names)))
	if slots > 0:
		var spare := 0
		for item in _camp.get("ingredients", []):
			if not named.has(item) and int(_host["inventory"].count(item)) >= 1:
				spare += 1
		if spare < slots:
			out.append(String(texts["no_guess"]))
	return " ".join(out)


## The cookware that keeps `id` from being cooked right now although the camp has it: another station's dish
## holds it. [] if some setup is free. Names are the English ones of cook.cookware_in_use.
func _busy_names(id: String, present: Array, probe) -> Array:
	var setups: Array = CampData.recipe(_camp, id).get("setups", [])
	var lack: Array = probe.lacking()
	var best: Array = []
	var found := false
	for i in setups.size():
		if not (lack[i]["cookware"] as Array).is_empty() or not (lack[i]["tools"] as Array).is_empty():
			continue
		var blocked: Array = []
		for c in setups[i].get("cookware", []):
			if _pool.in_use(num, String(c)):
				blocked.append(String(_cfg["cookware_in_use"].get(c, c)))
		if blocked.is_empty():
			return []
		if not found or blocked.size() < best.size():
			best = blocked
			found = true
	return best


## Moves the list's pointer (columns wide): dx across, dy down. It wraps.
func move(dx: int, dy: int) -> void:
	var columns := int(_cfg["columns"])
	if state == LIST:
		var n := known().size()
		var rows := threat_rows()  # (K6a: the hiding rows are the top ones, above the fire's)
		var fire_row := bool(feed_info().get("show", false))
		var sleep_row := bool(sleep_info().get("show", false))  # (K7: the last row, below the recipes)
		if on_sleep:
			if dy < 0:  # up goes back to the recipes
				on_sleep = false
				if n > 0:
					cursor = n - 1
				elif fire_row:
					on_feed = true
				elif not rows.is_empty():
					on_threat = rows.size() - 1
				else:
					on_sleep = true
			elif dy > 0:  # down goes round to the top
				on_sleep = false
				if not rows.is_empty():
					on_threat = 0
				elif fire_row:
					on_feed = true
				elif n > 0:
					cursor = cursor % columns
				else:
					on_sleep = true
		elif on_threat >= 0:
			if dy < 0:
				on_threat = maxi(on_threat - 1, 0)
			elif dy > 0:
				if on_threat < rows.size() - 1:
					on_threat += 1
				elif fire_row:
					on_threat = -1
					on_feed = true
				elif n > 0:
					on_threat = -1
					cursor = clampi(cursor % columns, 0, n - 1)
				elif sleep_row:
					on_threat = -1
					on_sleep = true
		elif on_feed:
			if dy < 0 and not rows.is_empty():
				on_feed = false
				on_threat = rows.size() - 1
			elif dy != 0 and n > 0:  # (with no recipes the pointer stays on the fire's row)
				on_feed = false
				cursor = clampi(cursor % columns if dy > 0 else n - 1, 0, maxi(n - 1, 0))
			elif dy > 0 and sleep_row:
				on_feed = false
				on_sleep = true
		elif dy < 0 and cursor < columns and fire_row:
			on_feed = true
		elif dy < 0 and cursor < columns and not rows.is_empty():
			on_threat = rows.size() - 1
		elif dy > 0 and sleep_row and n > 0 and cursor + columns >= n:
			on_sleep = true  # (below the last row of recipes)
		elif n > 0:
			cursor = posmod(cursor + dx + dy * columns, n)
		elif sleep_row and dy != 0:
			on_sleep = true
	elif is_cooking() and choosing:
		choice_index = posmod(choice_index + dx + dy, maxi(_options.size(), 1))
	elif is_cooking() and run.phase == DishRun.ITEMS:
		var n := add_items().size()
		if n > 0:
			item_cursor = posmod(item_cursor + dx + dy * columns, n)
			_picked = String(add_items()[item_cursor])
	_clear_message()
	changed.emit()


## Starts the recipe at `index` or says why it can't be cooked.
func select(index: int) -> Dictionary:
	var list := recipes()
	if index < 0 or index >= list.size():
		return {"ok": false, "reason": ""}
	cursor = index
	var entry: Dictionary = list[index]
	if not bool(entry["ok"]):
		_say(String(entry["reason"]), 0.0)
		return {"ok": false, "reason": String(entry["reason"])}
	run = DishRun.new(_camp, String(entry["id"]), _host["inventory"], free_cookware(), _host["tools"], is_completed(String(entry["id"])))
	var started: Dictionary = run.start()
	if not bool(started["ok"]):
		run = null
		return {"ok": false, "reason": String(started["reason"])}
	recipe_id = String(entry["id"])
	_claim_all()
	state = COOKING
	_taken = []
	item_cursor = 0
	giving_up = false
	_seen_step = -1
	_picked = ""
	_clear_message()
	_apply_freeze()
	_sync()
	return {"ok": true, "reason": ""}


# ---- Input ----

## One verb of this player's input; returns what happened ("" = nothing).
func handle(action: String) -> String:
	if suspended:
		return ""
	if state == CLOSED:
		return "open" if action == "interact" and open() else ""
	if state == LIST and is_waiting_to_sleep():  # (K7: the choice is made: only changing one's mind does anything)
		if action == "cancel":
			return cancel()
		return ""
	if action == "cancel":
		return cancel()
	if sleep_asked and not (action == "interact" and on_sleep):  # (any other press takes the question back)
		_clear_message()
	if giving_up:
		giving_up = false  # any other press takes the question back
		_clear_message()
	match action:
		"interact":
			return interact()
		"done":
			return done()
		"up", "down", "left", "right":
			return _direction(action)
	return ""


func interact() -> String:
	if state == DONE:
		return _offer_choose()
	if state == WHO:
		return _who_choose()
	if state == PART:
		return _part_choose()
	if state == LIST:
		if on_threat >= 0:
			return threat_pick()
		if on_feed:
			return feed()
		if on_sleep:
			return sleep_pick()
		return "start" if bool(select(cursor)["ok"]) else "refused"
	if not is_cooking():
		return ""
	if choosing:
		return "chose" if choose_type(String(_options[choice_index])) else ""
	match run.phase:
		DishRun.ITEMS:
			return add_selected()
		DishRun.READY:
			if String(run.step()["type"]) == "grate":
				return _tap()
		DishRun.GAUGE:
			if gauge_type == "steep":
				return _stone()
	return ""


## Takes the dish off the fire (a running gauge only): the gauge says how it went.
func done() -> String:
	if not is_cooking() or run.phase != DishRun.GAUGE:
		if is_cooking():
			_say(String(_cfg["texts"]["nothing_to_take"]), 1.5)
		return ""
	run.finish_step()
	_sync()
	return "done"


## Closes the list; during a dish the first press asks, the second gives up.
func cancel() -> String:
	if state == DONE:
		return keep()
	if state == WHO:
		state = DONE
		who_list = []
		_clear_message()
		changed.emit()
		return "back"
	if state == PART:
		return _part_back()
	if state == LIST:
		if is_waiting_to_sleep():  # (K7: the waiting player changes their mind; the list stays)
			(_host["sleep_cancel"] as Callable).call(num)
			_clear_message()
			changed.emit()
			return "sleep_cancelled"
		if sleep_asked:  # (the question is taken back)
			_clear_message()
			changed.emit()
			return "back"
		return "closed" if close() else ""
	if not is_cooking():
		return ""
	if not giving_up:
		giving_up = true
		giving_up_left = float(_cfg["texts"]["giveup_s"])
		_say(String(_cfg["texts"]["giveup"]), 0.0)
		return "ask"
	giving_up = false
	run.abandon()
	run = null
	_release()
	state = LIST
	_clear_step()
	_clear_message()
	changed.emit()
	return "gave_up"


func _direction(action: String) -> String:
	var dx := 1 if action == "right" else (-1 if action == "left" else 0)
	var dy := 1 if action == "down" else (-1 if action == "up" else 0)
	if state == DONE:
		offer_cursor = posmod(offer_cursor + dx + dy, 2)
		_clear_message()
		changed.emit()
		return "moved"
	if state == WHO:
		who_cursor = posmod(who_cursor + dx + dy, who_list.size() + 1)
		_clear_message()
		changed.emit()
		return "moved"
	if state == PART:
		part_cursor = posmod(part_cursor + dx + dy, part_rows.size() + 1)
		_clear_message()
		changed.emit()
		return "moved"
	if state == LIST:
		move(dx, dy)
		return "moved"
	if not is_cooking():
		return ""
	if choosing or run.phase == DishRun.ITEMS:
		move(dx, dy)
		return "moved"
	if run.phase == DishRun.GAUGE:
		if gauge_type == "roast" and dx != 0:
			return "turned" if turn("left" if dx < 0 else "right") else ""
		if gauge_type == "stir":
			return "stirred" if stir_dir(action) else ""
	return ""


# ---- A finished dish (K5a) ----

## True while the panel offers the finished dish or asks who eats it.
func is_offering() -> bool:
	return state == DONE or state == WHO or state == PART


## The Korean name of the dish on offer (K5b: a plain dish has the data's mark after it).
func offer_name() -> String:
	var shown := String(CampData.recipe(_camp, String(result.get("recipe", ""))).get("name_ko", ""))
	var item := String(result.get("item", ""))
	if item != "" and CampData.recipe_of_item(_camp, item) != "" and not CampData.is_full_item(_camp, item) and Content.plain_mark != "":
		shown += " " + Content.plain_mark
	return shown


## How "Who eats?" names a traveler.
func who_label(id: String) -> String:
	if _host.has("who_label"):
		return String((_host["who_label"] as Callable).call(id))
	return id.capitalize()


## "Keep": the dish stays in the backpack and the list is back.
func keep() -> String:
	if state != DONE and state != WHO and state != PART:
		return ""
	_clear_offer()
	state = LIST
	_clear_message()
	changed.emit()
	return "kept"


func _offer_choose() -> String:
	if offer_cursor == 1:
		return keep()
	var eaters: Array = (_host["eaters"] as Callable).call(num, offer_item)
	if eaters.is_empty():
		_say(String(_cfg["eat"]["texts"]["nobody"]), float(_cfg["eat"]["message_s"]))
		return "refused"
	if eaters.size() == 1:  # nobody to choose between
		return _eat_by(String(eaters[0]))
	who_list = eaters
	who_cursor = 0  # (the player's own is first)
	state = WHO
	_clear_message()
	changed.emit()
	return "who"


func _who_choose() -> String:
	if who_cursor >= who_list.size():  # Cancel: back to the offer, the dish is kept
		state = DONE
		who_list = []
		_clear_message()
		changed.emit()
		return "back"
	return _eat_by(String(who_list[who_cursor]))


## `who` eats the offered dish: the camp's answer is shown; a dish that was eaten ends the offer, one that was refused
## stays on offer (it is kept in the backpack either way) unless it is gone from the bag.
func _eat_by(who: String, part := "", side := "") -> String:
	var answer: Dictionary = (_host["eat"] as Callable).call(num, offer_item, who) if part == "" and side == "" else (_host["eat"] as Callable).call(num, offer_item, who, part, side)
	if String(answer.get("ask", "")) == "part":  # K5b: "Which part?" (nothing is eaten yet)
		part_who = who
		part_rows = answer["parts"]
		part_blocked = answer["blocked"]
		part_cursor = 0
		state = PART
		_clear_message()
		changed.emit()
		return "part"
	var gone: bool = int(_host["inventory"].count(offer_item)) < 1
	if bool(answer.get("ok", false)) or gone:
		_clear_offer()
		state = LIST
	else:
		state = DONE
		who_list = []
	_say(String(answer.get("text", "")), float(_cfg["eat"]["message_s"]))
	return "ate" if bool(answer.get("ok", false)) else "refused"


## K5b: a part row chosen (or Cancel: back to who, or to the offer when nobody was asked).
func _part_choose() -> String:
	if part_cursor >= part_rows.size():
		return _part_back()
	var row: Dictionary = part_rows[part_cursor]
	return _eat_by(part_who, String(row["part"]), String(row["side"]))


func _part_back() -> String:
	part_rows = []
	part_blocked = []
	part_cursor = 0
	part_who = ""
	state = WHO if who_list.size() > 1 else DONE
	if state == DONE:
		who_list = []
	_clear_message()
	changed.emit()
	return "back"


func _clear_offer() -> void:
	offer_item = ""
	offer_cursor = 0
	who_list = []
	who_cursor = 0
	part_rows = []
	part_blocked = []
	part_cursor = 0
	part_who = ""


# ---- The helicopter's hiding choices (K6a) ----

## The hiding rows the list shows above the recipes while a sweep is on: {id, text, ok, reason} each ([] when none). A
## pointer on a row that is gone (the sweep is over, the fire is hidden) is taken back.
func threat_rows() -> Array:
	var rows: Array = (_host["threat_rows"] as Callable).call(num) if _host.has("threat_rows") else []
	if on_threat >= rows.size():
		on_threat = -1
	return rows


## The row the pointer is on was chosen: the camp does it, or this says why it can't. "threat", "refused" or "".
func threat_pick() -> String:
	var rows := threat_rows()
	if on_threat < 0 or on_threat >= rows.size() or not _host.has("threat_pick"):
		return ""
	var row: Dictionary = rows[on_threat]
	if not bool(row["ok"]):
		_say(String(row["reason"]), 2.5)
		return "refused"
	var answer: Dictionary = (_host["threat_pick"] as Callable).call(num, String(row["id"]))
	_say(String(answer.get("text", "")), 2.5)
	return "threat" if bool(answer.get("ok", false)) else "refused"


# ---- Sleep (K7) ----

## The last row of the list, "Go to sleep": {show, ok, reason, voted, note} ({show: false} when the camp offers none).
func sleep_info() -> Dictionary:
	if not _host.has("sleep_info"):
		return {"show": false, "ok": false, "reason": "", "voted": false, "note": ""}
	return (_host["sleep_info"] as Callable).call(num)


## True while this player has chosen to sleep and waits for the other.
func is_waiting_to_sleep() -> bool:
	return bool(sleep_info().get("voted", false))


## What the other player's wish says under this list ("" when there is none).
func sleep_line() -> String:
	return String(sleep_info().get("note", ""))


## Why a new dish can't be started ("" if it can): the night is full.
func night_block() -> String:
	return String((_host["night_block"] as Callable).call()) if _host.has("night_block") else ""


## The row was pressed: greyed, it says why; the first press asks "Sleep now? The night is over."; the second chooses.
func sleep_pick() -> String:
	var info := sleep_info()
	if not bool(info.get("show", false)):
		return ""
	if not bool(info["ok"]):
		_say(String(info["reason"]), 0.0)
		return "refused"
	var texts: Dictionary = _cfg["sleep"]
	if not sleep_asked:
		_say(String(texts["ask"]), 0.0)
		sleep_asked = true  # (_say does not clear it; every other message does)
		sleep_asked_left = float(texts["ask_s"])
		return "ask"
	sleep_asked = false
	var answer: Dictionary = (_host["sleep"] as Callable).call(num)
	_say(String(answer.get("text", "")), 0.0)
	match String(answer.get("result", "")):
		"going":
			return "sleep"
		"waiting":
			return "waiting"
	return "refused"


## Shows `text` under the list for a while (the camp's own news for this player).
func note(text: String) -> void:
	_say(text, float(_cfg["eat"]["message_s"]))


## The night is full and this dish is dropped: what was put in is gone, what was not is still in the bag.
func abort() -> bool:
	if not is_cooking():
		return false
	giving_up = false
	run.abandon()
	run = null
	_release()
	state = LIST
	_clear_step()
	_clear_message()
	changed.emit()
	return true


# ---- Feeding the fire ----

## The "Feed the fire" row of the list: {show, ok, reason} ({show: false} when the camp offers none).
func feed_info() -> Dictionary:
	if not _host.has("feed_info"):
		return {"show": false, "ok": false, "reason": ""}
	return (_host["feed_info"] as Callable).call(num)


## The row was chosen: the camp feeds the fire (or says why not). Returns "fed", "ask", "refused" or "".
func feed() -> String:
	if not _host.has("feed"):
		return ""
	var r: Dictionary = (_host["feed"] as Callable).call(num)
	_say(String(r.get("text", "")), 2.5)
	match String(r.get("result", "")):
		"fed":
			return "fed"
		"ask":
			return "ask"
	return "refused"


# ---- The steps ----

## The held ingredients the add list shows (Korean names are the view's business), not yet in this dish.
func add_items() -> Array:
	var out: Array = []
	for id in _camp.get("ingredients", []):
		if int(_host["inventory"].count(id)) >= 1 and not _taken.has(id):
			out.append(String(id))
	return out


## Keeps the add list's pointer on the item it points at while the list changes under it (the other
## player used one; a dish step moved on). Call after anything that may change the backpack.
func sync_items() -> void:
	if not is_cooking() or run.phase != DishRun.ITEMS:
		return
	var items := add_items()
	if items.is_empty():
		item_cursor = 0
		_picked = ""
		return
	var at := items.find(_picked)
	if at >= 0:
		item_cursor = at
	else:
		item_cursor = clampi(item_cursor, 0, items.size() - 1)
		_picked = String(items[item_cursor])


func add_selected() -> String:
	var items := add_items()
	if items.is_empty():
		_say(String(_cfg["texts"]["no_items"]), 2.0)
		return "refused"
	item_cursor = clampi(item_cursor, 0, items.size() - 1)
	return add_item(String(items[item_cursor]))


func add_item(item_id: String) -> String:
	if not is_cooking():
		return ""
	var r: Dictionary = run.add_item(item_id)
	if not bool(r["ok"]):
		var key := "already_used" if String(r["reason"]) == "already_used" else "refused"
		_say(String(_cfg["texts"][key]), 2.5)
		return "refused"
	_taken.append(item_id)
	item_cursor = clampi(item_cursor, 0, maxi(add_items().size() - 1, 0))
	_clear_message()
	_sync()
	return "add"


func _tap() -> String:
	taps += 1
	if taps >= int(_cfg["grate_taps"]):
		run.act()
		_sync()
		return "grated"
	changed.emit()
	return "tap"


func stones_in_water() -> int:
	return ceili(heat_left / float(_cfg["stone"]["stone_s"]) - 0.0001)


func _stone() -> String:
	if stones_in_water() >= int(_cfg["stone"]["max_stones"]):
		_say(String(_cfg["texts"]["no_hot_stones"]), 1.5)
		return ""
	heat_left = float(stones_in_water()) * float(_cfg["stone"]["stone_s"]) + float(_cfg["stone"]["stone_s"])
	changed.emit()
	return "stone"


## Roast: a turn left or right. Counts only while the cue is up.
func turn(_side: String) -> bool:
	if not is_cooking() or gauge_type != "roast" or cue != "shown":
		return false
	cue = "hit"
	cue_left = 0.0
	changed.emit()
	return true


## Stir with the keys or a stick: the next direction round either way gives a quarter turn.
func stir_dir(dir: String) -> bool:
	if not is_cooking() or gauge_type != "stir":
		return false
	var index := DIRS.find(dir)
	if index < 0:
		return false
	var before := _stir_dir
	_stir_dir = index
	if before < 0:
		return false
	var step := posmod(index - before, 4)
	if step == 1 or step == 3:
		_give_quarter()
		return true
	return false


## Stir with the mouse: the angle (radians) of the pointer round the pot. A quarter_deg of travel
## the same way gives a quarter turn; going back and forth gives nothing.
func stir_angle(angle: float) -> void:
	if not is_cooking() or gauge_type != "stir":
		return
	if _stir_prev == INF:
		_stir_prev = angle
		return
	var delta := wrapf(angle - _stir_prev, -PI, PI)
	_stir_prev = angle
	if signf(delta) != signf(_stir_turn) and _stir_turn != 0.0:
		_stir_turn = 0.0
	_stir_turn += delta
	var quarter := deg_to_rad(float(_cfg["stir"]["quarter_deg"]))
	while absf(_stir_turn) >= quarter:
		_stir_turn -= signf(_stir_turn) * quarter
		_give_quarter()


func stir_release() -> void:
	_stir_prev = INF
	_stir_turn = 0.0


func _give_quarter() -> void:
	stir_credit = minf(stir_credit + float(_cfg["stir"]["quarter_s"]), float(_cfg["stir"]["credit_max_s"]))
	changed.emit()


## An either-or step: the player's way (steep or boil).
func choose_type(type: String) -> bool:
	if not is_cooking() or not choosing or not _options.has(type):
		return false
	choosing = false
	var r: Dictionary = run.begin_gauge(type)
	if not bool(r["ok"]):
		return false
	_narrow(type)
	_start_gauge(type)
	changed.emit()
	return true


func options() -> Array:
	return _options.duplicate()


# ---- Time ----

func tick(delta: float) -> void:
	if frozen or suspended or delta <= 0.0:
		return
	if message_left > 0.0:
		message_left = maxf(message_left - delta, 0.0)
		if message_left == 0.0 and not giving_up:
			message = ""
	if giving_up:
		giving_up_left -= delta
		if giving_up_left <= 0.0:
			giving_up = false
			_clear_message()
	if sleep_asked:
		sleep_asked_left -= delta
		if sleep_asked_left <= 0.0:
			_clear_message()
	if not is_cooking() or run.phase != DishRun.GAUGE:
		return
	var rate := 0.0
	match gauge_type:
		"boil", "soak":  # (a cold soak runs by itself, as a boil does)
			rate = 1.0
		"roast":
			rate = _roast_rate(delta)
		"steep":
			if heat_left > 0.0:
				rate = 1.0
				heat_left = maxf(heat_left - delta, 0.0)
		"stir":
			if stir_credit > 0.0:
				rate = 1.0
				stir_credit = maxf(stir_credit - delta, 0.0)
	run.tick(delta * rate)


func _roast_rate(delta: float) -> float:
	var r: Dictionary = _cfg["roast"]
	var done_at := float(_gcfg.get("done_at", 1.0))
	if cue == "waiting" and run.gauge.seconds >= float(r["cue_frac"]) * done_at:
		cue = "shown"
		cue_left = float(r["cue_s"])
	elif cue == "shown":
		cue_left -= delta
		if cue_left <= 0.0:
			cue = "missed"
			rate_mult = float(r["missed_rate"])
	return rate_mult


# ---- What the view shows ----

func step_type() -> String:
	return String(run.step()["type"]) if is_cooking() and not run.step().is_empty() else ""


func step_texts() -> Dictionary:
	var t := step_type()
	if gauge_type != "":
		t = gauge_type
	return _cfg["steps"].get(t, {})


## The Korean name of the dish being cooked.
func recipe_name() -> String:
	return String(CampData.recipe(_camp, recipe_id).get("name_ko", ""))


## "넣기 Add" and so on.
func title() -> String:
	var s := step_texts()
	return "%s %s" % [s.get("ko", ""), s.get("en", "")] if not s.is_empty() else ""


## The one line on the controls of the step (tokens still in it).
func controls_line() -> String:
	if choosing:
		return String(_cfg["texts"]["choose"])
	return String(step_texts().get("controls", ""))


## Which placeholder prop is in use: pot, hot_rock, stones, coals or "".
func active_prop() -> String:
	if not is_cooking():
		return ""
	var t := gauge_type if gauge_type != "" else step_type()
	if choosing:
		t = String(_options[choice_index])
	match t:
		"boil", "stir":
			return "pot"
		"steep":
			return "stones"
		"roast":
			return _roast_cookware()
	return ""


func _roast_cookware() -> String:
	for setup in CampData.recipe(_camp, recipe_id).get("setups", []):
		for c in setup.get("cookware", []):
			if (_cfg["roast_cookware"] as Array).has(c):
				return String(c)
	return String(_cfg["roast_cookware"][0])


## The gauge as zones and a marker: {type, seconds, max, marker (0..1), state, zones: [{state, from, to}]}, {} when none runs.
func gauge_view() -> Dictionary:
	if not is_cooking() or run.gauge == null:
		return {}
	var done_at := float(_gcfg.get("done_at", 1.0))
	var g: Dictionary = _cfg["gauge"]
	var burns: bool = run.gauge.burns()
	var burnt := float(_gcfg.get("slightly_burnt_at", done_at))
	var charred := float(_gcfg.get("charred_at", done_at))
	var top := charred * float(g["burn_max_factor"]) if burns else done_at * float(g["max_factor"])
	var zones: Array = [{"state": Gauge.RAW, "from": 0.0, "to": done_at}]
	if burns:
		zones.append({"state": Gauge.DONE, "from": done_at, "to": burnt})
		zones.append({"state": Gauge.SLIGHTLY_BURNT, "from": burnt, "to": charred})
		zones.append({"state": Gauge.CHARRED, "from": charred, "to": top})
	else:
		zones.append({"state": Gauge.DONE, "from": done_at, "to": top})
	var seconds: float = run.gauge.seconds
	return {"type": gauge_type, "seconds": seconds, "max": top, "marker": clampf(seconds / top, 0.0, 1.0), "state": run.gauge.state(), "zones": zones}


# ---- Inside ----

func _say(text: String, seconds: float) -> void:
	message = text
	message_left = seconds
	changed.emit()


func _clear_message() -> void:
	message = ""
	message_left = 0.0
	giving_up = false
	sleep_asked = false


func _clear_step() -> void:
	taps = 0
	heat_left = 0.0
	stir_credit = 0.0
	cue = "none"
	cue_left = 0.0
	rate_mult = 1.0
	gauge_type = ""
	_gcfg = {}
	_stir_dir = -1
	_stir_turn = 0.0
	_stir_prev = INF
	choosing = false
	choice_index = 0
	_options = []


## After anything that may have moved DishRun on: a new step starts fresh, a gauge step starts its
## gauge (or asks the way when both ways are possible), a finished dish is handed on.
func _sync() -> void:
	if run == null:
		return
	if run.phase == DishRun.FINISHED:
		result = run.result
		var key := String(result["status"])
		var finished_run = run
		run = null
		_release()
		state = LIST
		_clear_offer()
		if _host.has("eaters") and _host.has("eat") and CampData.recipe_of_item(_camp, String(result["item"])) != "":
			state = DONE  # K5a: "Eat now" or "Keep"
			offer_item = String(result["item"])
		_clear_step()
		_seen_step = -1
		_say(String(_cfg["texts"]["result"][key]), float(_cfg["texts"]["result_s"]))
		finished.emit(finished_run.result)
		return
	if run.step_index != _seen_step:
		_seen_step = run.step_index
		_clear_step()
	if run.phase == DishRun.READY and gauge_type == "" and not choosing:
		var step: Dictionary = run.step()
		var type := String(step["type"])
		if bool(_camp.get("step_types", {}).get(type, {}).get("gauge", false)):
			_options = _possible_types(step)
			if _options.size() > 1:
				choosing = true
				choice_index = 0
			else:
				var chosen: String = String(_options[0]) if not _options.is_empty() else type
				if bool(run.begin_gauge(chosen)["ok"]):
					_start_gauge(chosen)
	changed.emit()


func _start_gauge(type: String) -> void:
	gauge_type = type
	_gcfg = CampData.gauge_config(_camp, run.step(), type)
	cue = "waiting" if type == "roast" else "none"
	rate_mult = 1.0
	_apply_freeze()


## The ways (step types) of a gauge step the camp can do now.
func _possible_types(step: Dictionary) -> Array:
	var types: Array = [String(step["type"])]
	if step.has("or_type"):
		types.append(String(step["or_type"]))
	var setups: Array = CampData.recipe(_camp, recipe_id).get("setups", [])
	var lack: Array = run.lacking()
	var out: Array = []
	for t in types:
		var need := _cookware_for(String(t))
		var possible := need == ""
		for i in setups.size():
			var gear: Array = setups[i].get("cookware", [])
			if (need == "" or gear.has(need)) and (lack[i]["cookware"] as Array).is_empty() and (lack[i]["tools"] as Array).is_empty():
				possible = true
		if possible:
			out.append(t)
	return out


func _cookware_for(type: String) -> String:
	if type == "roast":
		return _roast_cookware()
	return String(_cfg["type_cookware"].get(type, ""))
