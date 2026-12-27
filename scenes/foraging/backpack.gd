extends RefCounted
## Fernanda's backpack panel, with no nodes: whether it is open, which elixir row
## is selected, who is being asked to drink it, and what a key or Esc does. The map
## decides whether it may open (`allowed`) and does the pausing; the HUD draws the
## contents of GameState.inventory and this state. Every row can be selected (a tool
## row, "tool:<uid>", too) except items of the UNSELECTABLE_KINDS. An elixir asks who
## drinks it; the notebook row opens the 수첩 view in the panel (`notebook_open`); a
## tool row equips; K5a: the place key on a dish row asks "who eats?" (`eating`: the living travelers the camp lists,
## then Cancel; the camp's own handler does the eating, the question only picks); the place key does nothing on any
## other row.
## Every selectable row but the notebook can be dropped: the drop key asks first, and a
## second press on the same row while the question shows drops one. Any other key action,
## a new message, closing or the time running out takes the question back.
## The 수첩 can also be opened straight from the map by a quick
## key (`open_notebook_quick`); then the panel is open with the notebook showing
## and no list behind it.
##
##   select(id, items) / key(action, items)     the selection (mouse and keyboard)
##   open_choice() / cancel_choice()            the "who drinks" question
##   drink(inventory, traveler) -> Dictionary   one elixir gone, the traveler healed, its leaves_item added; emits `drank`
##   escape() -> String                         "cancel_choice", "close_notebook", "close" or ""
##   can_drop() / ask_drop(question, seconds)   the drop question for the selected row
##   confirms_drop() / cancel_drop()            whether it is up for that row / takes it back
##   close()                                    closed; the selection is kept for the next open
##   reset()                                    selection, choice and message forgotten

const NotebookLogic := preload("res://scenes/foraging/notebook.gd")

## An elixir was drunk (the drink() result): a scene reacts to an item's `effect` (items.json).
signal drank(result: Dictionary)

## The travelers the choice offers, in button order.
const CHOICES: Array[String] = ["nestor", "fernanda"]
## Item kinds (items.json "kind") whose rows can't be selected: DDEOK, trophies, and
## notes (the 도감 pages included), which are never rows at all.
const UNSELECTABLE_KINDS: Array[String] = ["currency", "trophy", "note"]

var is_open := false
## True while the 수첩 view is showing in the panel (is_open is true too).
var notebook_open := false
## True when the notebook was opened by a quick key (no list behind it), and the
## input action that opened it: only that key closes it again, and the backpack
## keys do nothing meanwhile.
var notebook_quick := false
var notebook_key := ""
## The notebook's pages (see NotebookLogic).
var book := NotebookLogic.new()
## Item id of the selected row ("" if none).
var selected := ""
## True while the "who drinks" question is up.
var choosing := false
## Which of CHOICES is highlighted in the question.
var choice := 0
## The latest result line and how long it stays (the HUD ticks it).
var message := ""
var message_left := 0.0
## True when the latest message was a wasted drink (the HUD colours it).
var message_wasted := false
## The row the drop question is up for ("" if none).
var drop_armed := ""
## K5a: the "who eats?" question for the dish row `eat_item` is up; `eat_who` lists the travelers (ids) and `eat_choice`
## points at one of them, or at "Cancel" after the last.
var eating := false
var eat_item := ""
var eat_who: Array[String] = []
var eat_choice := 0
## K5b: the question has two stages. "who": the travelers (`eat_who`, named by `eat_labels` when it has a name for
## them). "part": "Which part?" for `eat_target`: `eat_parts` rows ({part, side, label}) the pointer can be on, then
## Cancel, and `eat_blocked` rows ({label, reason}) shown greyed that it never reaches.
var eat_stage := "who"
var eat_labels: Dictionary = {}
var eat_target := ""
var eat_parts: Array = []
var eat_blocked: Array = []

var _row := 0  # where the selected row was in the item list, to find its neighbour when it goes


## Opens it. False if `allowed` is false (the map says so) or it is open already.
func open(allowed: bool) -> bool:
	if not allowed or is_open:
		return false
	is_open = true
	return true


## Closes it and forgets the question and the message; the selected row is kept, so
## reopening starts there (sync() moves it if the row has gone). False if it was not open.
func close() -> bool:
	if not is_open:
		return false
	is_open = false
	var kept := selected
	var kept_row := _row
	reset()
	selected = kept
	_row = kept_row
	return true


## Forgets the selection, the question and the message (the scene restarted).
func reset() -> void:
	notebook_open = false
	notebook_quick = false
	notebook_key = ""
	selected = ""
	choosing = false
	choice = 0
	message = ""
	message_left = 0.0
	message_wasted = false
	drop_armed = ""
	eating = false
	eat_item = ""
	eat_who = []
	eat_choice = 0
	_clear_eat_part()
	_row = 0


## A backpack key. Closed: opens it if `allowed` ("open"). Open: closes it
## ("close"), allowed or not, except over a notebook opened by a quick key, which
## the backpack keys leave alone. "" if nothing happened.
func toggle(allowed: bool) -> String:
	if is_open and notebook_quick:
		return ""
	if is_open:
		close()
		return "close"
	return "open" if open(allowed) else ""


## Esc. One Esc does one thing: with the question up it cancels the question and
## keeps the selection ("cancel_choice"); in the notebook opened from the list it
## goes back to the list ("close_notebook"); otherwise it closes the backpack
## ("close"), a quick-key notebook included; closed it does nothing ("", the map's
## own Esc opens the pause menu).
func escape() -> String:
	if eating:
		return eat_back()
	if choosing:
		cancel_choice()
		return "cancel_choice"
	if notebook_open and not notebook_quick:
		notebook_open = false
		return "close_notebook"
	return "close" if close() else ""


## True for a row that can be selected: a tool row, or a known item whose kind is not
## one of UNSELECTABLE_KINDS.
static func is_selectable(item_id: String) -> bool:
	if is_tool_row(item_id):
		return true
	return Content.has_item(item_id) and not UNSELECTABLE_KINDS.has(String(Content.item(item_id).get("kind", "")))


## A tool instance's row id is "tool:<uid>" (the animal scene's belt rows, Prompt 9c).
static func is_tool_row(item_id: String) -> bool:
	return item_id.begins_with("tool:")


## The uid of a tool row id, 0 if it is not one.
static func tool_uid(item_id: String) -> int:
	return int(item_id.substr(5)) if is_tool_row(item_id) else 0


## Everything selectable can be dropped but the notebook and an item whose data says
## "droppable": false (the hotel key).
static func is_droppable(item_id: String) -> bool:
	if not is_selectable(item_id) or is_notebook(item_id):
		return false
	return is_tool_row(item_id) or bool(Content.item(item_id).get("droppable", true))


## True if the drop key may act on the selected row now.
func can_drop() -> bool:
	return is_open and not choosing and not eating and not notebook_open and is_droppable(selected)


## True if the drop question is up for the selected row: the next drop key drops.
func confirms_drop() -> bool:
	return can_drop() and drop_armed == selected


## Shows `question` for `seconds`, as long as a second press counts.
func ask_drop(question: String, seconds: float) -> bool:
	if not can_drop():
		return false
	set_message(question, seconds)
	drop_armed = selected
	return true


## Takes the drop question back, and its line with it. False if none was up.
func cancel_drop() -> bool:
	if drop_armed == "":
		return false
	drop_armed = ""
	message = ""
	message_left = 0.0
	return true


static func is_elixir(item_id: String) -> bool:
	return Content.has_item(item_id) and String(Content.item(item_id).get("kind", "")) == "elixir"


static func is_dish(item_id: String) -> bool:
	return Content.has_item(item_id) and String(Content.item(item_id).get("kind", "")) == "dish"


## Opens "who eats?" for the dish row `item_id`, offering `who` (traveler ids, the player's own first); the pointer
## starts on the first. False if the list is empty or the panel is closed.
func open_eat(item_id: String, who: Array, labels := {}) -> bool:
	if not is_open or who.is_empty():
		return false
	eating = true
	eat_item = item_id
	eat_who.assign(who)
	eat_labels = labels.duplicate()
	eat_stage = "who"
	eat_choice = 0
	return true


## K5b: "Which part?" for `eater` (the dish `eat_item`, opened if the who question was not up): `parts` are the rows
## that can grow back, `blocked` the ones that must wait. False if the panel is closed or there is nothing to choose.
func open_eat_part(item_id: String, eater: String, parts: Array, blocked: Array) -> bool:
	if not is_open or parts.is_empty():
		return false
	if not eating:
		eating = true
		eat_item = item_id
		eat_who = []
	eat_stage = "part"
	eat_target = eater
	eat_parts = parts.duplicate()
	eat_blocked = blocked.duplicate()
	eat_choice = 0
	return true


## The question is taken back: the dish stays in the bag.
func cancel_eat() -> bool:
	if not eating:
		return false
	eating = false
	eat_item = ""
	eat_who = []
	eat_choice = 0
	_clear_eat_part()
	return true


## K5b: Escape or Cancel in the question: "Which part?" goes back to "Who eats?" when that was asked, else the
## question is gone (the dish stays in the bag). "eat_back" or "cancel_eat"; "" if no question was up.
func eat_back() -> String:
	if not eating:
		return ""
	if eat_stage == "part" and eat_who.size() > 1:
		_clear_eat_part()
		eat_choice = 0
		return "eat_back"
	cancel_eat()
	return "cancel_eat"


func _clear_eat_part() -> void:
	eat_stage = "who"
	eat_labels = {}
	eat_target = ""
	eat_parts = []
	eat_blocked = []


## K5b: how many rows the pointer can be on before Cancel (the travelers, or the parts).
func eat_count() -> int:
	return eat_parts.size() if eat_stage == "part" else eat_who.size()


## K5b: the part row the pointer is on ({} on Cancel or outside "Which part?").
func eat_pointed_part() -> Dictionary:
	return eat_parts[eat_choice] if eating and eat_stage == "part" and eat_choice < eat_parts.size() else {}


## Who the pointer is on ("" on Cancel).
func eat_pointed() -> String:
	return eat_who[eat_choice] if eating and eat_stage == "who" and eat_choice < eat_who.size() else ""


static func is_fuel(item_id: String) -> bool:
	return Content.has_item(item_id) and String(Content.item(item_id).get("kind", "")) == "fuel"


static func is_notebook(item_id: String) -> bool:
	return Content.has_item(item_id) and String(Content.item(item_id).get("kind", "")) == "notebook"


## Shows the 수첩 in the open panel, from the list (the notebook row was chosen).
## False if the panel is closed, the question is up or the notebook is showing.
func show_notebook(items: Array) -> bool:
	if not is_open or choosing or notebook_open:
		return false
	notebook_open = true
	notebook_quick = false
	notebook_key = ""
	book.open(items)
	return true


## Opens the panel on the 수첩 straight away, for the quick key `action`. False if
## `allowed` is false or the panel is open already.
func open_notebook_quick(allowed: bool, action: String, items: Array) -> bool:
	if not open(allowed):
		return false
	notebook_open = true
	notebook_quick = true
	notebook_key = action
	book.open(items)
	return true


## The ids of the selectable rows of `items` (Inventory.items()), in row order.
static func selectable_ids(items: Array) -> Array[String]:
	var ids: Array[String] = []
	for entry in items:
		if is_selectable(String(entry["id"])):
			ids.append(String(entry["id"]))
	return ids


## Selects a row. False (nothing changes) if it is not a selectable row of `items`
## or the question is up.
func select(item_id: String, items: Array) -> bool:
	if choosing or eating or not is_selectable(item_id):
		return false
	for i in items.size():
		if String(items[i]["id"]) == item_id:
			selected = item_id
			_row = i
			return true
	return false


## Keeps the selection valid after the bag changed. A selected row that is gone
## moves the selection to the nearest selectable row, or to nothing.
func sync(items: Array) -> void:
	book.sync(items)
	if eating:
		var held := false
		for entry in items:
			held = held or String(entry["id"]) == eat_item
		if not held:
			cancel_eat()
	if selected == "":
		return
	for i in items.size():
		if String(items[i]["id"]) == selected:
			_row = i
			return
	var best := -1
	for i in items.size():
		if is_selectable(String(items[i]["id"])) and (best < 0 or absi(i - _row) < absi(best - _row)):
			best = i
	if best < 0:
		selected = ""
		choosing = false
		return
	selected = String(items[best]["id"])
	_row = best


## "left", "right", "up", "down" or "place" if `event` is a press of ANY player's
## movement or place key (movement repeats while held), else "".
static func action_for(event: InputEvent) -> String:
	for player in [1, 2]:
		for direction in ["left", "right", "up", "down"]:
			if InputPrompts.pressed(event, "p%d_%s" % [player, direction], true):
				return direction
		if event.is_action_pressed("p%d_pick" % player):
			return "place"
	return ""


## A key action. In the list: the first press shows the cursor on the first
## selectable row ("selected"), then left/up and right/down step between the
## selectable rows with wrap ("moved"), and place opens the question ("ask").
## In the question: left/up and right/down switch buttons ("moved") and place
## says "drink". On the notebook row place says "notebook" (open it), on a tool row "equip". "" if nothing
## happened (no selectable rows, place on a row that does nothing, or the notebook is showing).
func key(action: String, items: Array) -> String:
	if action == "":
		return ""
	if notebook_open:
		return ""  # the notebook's own keys (flip, scroll) are the HUD's business
	if eating:
		if action == "place":
			if eat_stage == "part":
				return "eat_part" if eat_choice < eat_parts.size() else "eat_cancel"
			return "eat_pick" if eat_choice < eat_who.size() else "eat_cancel"
		eat_choice = posmod(eat_choice + (1 if action in ["right", "down"] else -1), eat_count() + 1)
		return "moved"
	if choosing:
		if action == "place":
			return "drink"
		choice = posmod(choice + (1 if action in ["right", "down"] else -1), CHOICES.size())
		return "moved"
	var ids := selectable_ids(items)
	if ids.is_empty():
		return ""
	if selected == "" or not ids.has(selected):
		select(ids[0], items)
		return "selected"
	if action == "place":
		if is_tool_row(selected):
			return "equip"
		if is_notebook(selected):
			return "notebook"
		if is_fuel(selected):
			return "feed"  # K3b: the camp's fire (the HUD's feed_handler; nothing where there is none)
		if is_dish(selected):
			return "eat"  # K5a: the camp's eating (the HUD's eat_handler; nothing where there is none)
		return "ask" if is_elixir(selected) else ""
	var at := ids.find(selected)
	select(ids[posmod(at + (1 if action in ["right", "down"] else -1), ids.size())], items)
	return "moved"


## The traveler to preselect: the one with fewer hearts, Nestor if equal. Takes
## half-units. Returns an index into CHOICES.
static func preselect(nestor_units: int, fernanda_units: int) -> int:
	return 1 if fernanda_units < nestor_units else 0


## Opens the question for the selected row. False if nothing selectable is selected.
func open_choice(nestor_units: int, fernanda_units: int) -> bool:
	if selected == "" or not is_elixir(selected):
		return false
	choosing = true
	choice = preselect(nestor_units, fernanda_units)
	if GameState.is_dead(String(CHOICES[choice]).to_lower()) and not GameState.is_dead(String(CHOICES[1 - choice]).to_lower()):
		choice = 1 - choice  # K2a: never start on a corpse
	return true


func cancel_choice() -> bool:
	if not choosing:
		return false
	choosing = false
	return true


## "3.5" or "4": hearts without a pointless ".0" (display only).
static func hearts_number(hearts: float) -> String:
	return str(int(hearts)) if is_equal_approx(hearts, floorf(hearts)) else "%.1f" % hearts


## The selected elixir is drunk by `traveler`: exactly one is removed from `inventory`
## and GameState.heal() is called with the item's heal_units. The question closes.
## Returns {ok, item, who, nominal, healed, wasted} in half-units, or {"ok": false}
## (nothing consumed) if no elixir is selected, none is held, or the traveler is dead.
func drink(inventory, traveler: String) -> Dictionary:
	choosing = false
	if selected == "" or not is_elixir(selected) or not GameState.TRAVELERS.has(traveler):
		return {"ok": false}
	if inventory.count(selected) < 1 or not GameState.is_alive(traveler):
		return {"ok": false}
	var item_id := selected
	var def: Dictionary = Content.item(item_id)
	var nominal := int(def.get("heal_units", 0))
	var before := int(GameState.heart_units[traveler])
	inventory.remove(item_id)  # may drop the row and move the selection (the HUD syncs)
	var leaves := String(def.get("leaves_item", ""))
	if leaves != "":  # a drunk bottle leaves its empty one behind (items.json leaves_item)
		inventory.add(leaves)
	GameState.heal(traveler, nominal)
	var healed := int(GameState.heart_units[traveler]) - before
	var result := {"ok": true, "item": item_id, "who": traveler, "nominal": nominal, "healed": healed, "wasted": nominal - healed}
	drank.emit(result)
	return result


## Shows `text` for `seconds`.
func set_message(text: String, seconds: float, wasted := false) -> void:
	message = text
	message_left = seconds
	message_wasted = wasted
	drop_armed = ""  # another line replaces the drop question


## Counts the message down; it disappears at 0.
func tick(delta: float) -> void:
	if message == "":
		return
	message_left -= delta
	if message_left <= 0.0:
		message = ""
		message_left = 0.0
		message_wasted = false
		drop_armed = ""


## An amount of half-units as hearts text: "½ heart", "1 heart", "1½ hearts". `words`
## is backpack_hud.messages.
@warning_ignore("integer_division")
static func amount_text(units: int, words: Dictionary) -> String:
	var per := maxi(GameState.units_per_heart(), 1)
	var whole := units / per
	var half := units % per != 0
	var number := (str(whole) if whole > 0 else "") + (String(words["half_glyph"]) if half else "")
	return "%s %s" % [number, words["heart"] if whole == 0 or (whole == 1 and not half) else words["hearts"]]


## The result line for a drink() result, from backpack_hud.messages.
static func message_for(result: Dictionary, words: Dictionary) -> String:
	var item: Dictionary = Content.item(String(result["item"]))
	var values := {
		"who": String(result["who"]).capitalize(),
		"item": String(item.get("name_ko", "")) if String(item.get("name_ko", "")) != "" else String(item.get("name_en", result["item"])),
		"healed": amount_text(int(result["healed"]), words),
		"wasted": amount_text(int(result["wasted"]), words),
	}
	if int(result["healed"]) == 0:
		return String(words["wasted"]).format(values)
	if int(result["wasted"]) > 0:
		return String(words["partial"]).format(values)
	return String(words["drank"]).format(values)
