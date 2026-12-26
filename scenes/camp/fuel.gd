extends RefCounted
## The camp's fire fuel with no nodes (K2b). Fuel is any item of kind "fuel" held in the backpack;
## interact at the ring puts one on it, `needed` of them make a fire that can be lit. With no loose
## fuel held, a burnable (wooden) tool that is equipped can be burned for 1 fuel instead, but only
## after being asked: the first press asks (ask_s seconds), the second burns it. Data:
## camp.walk.fuel.
##
##   action_for(inventory, tools, pot_placed, num) -> "add" | "burn_ask" | "burn" | "light" | ""
##   press(...)                  does it: {"action", "item" or "tool"}, {} if there was nothing to do
##   tick(delta, tools)          the question runs out (or is dropped when another tool is equipped)
##   missing(pot_placed)         {"pot": bool, "fuel": int}: what the fire still needs

const ADD := "add"
const BURN_ASK := "burn_ask"
const BURN := "burn"
const LIGHT := "light"

var needed := 4
var count := 0
var burnable: Array[String] = []
var ask_s := 4.0
## The tool the burn question is up for (its uid), who was asked (player number) and the seconds left.
var armed_uid := 0
var armed_num := 0
var armed_left := 0.0


func _init(config: Dictionary) -> void:
	needed = int(config["needed"])
	ask_s = float(config["ask_s"])
	for id in config["burnable_tools"]:
		burnable.append(String(id))


## K3b: while the fire burns, feeding it works like the ring but is never "full" or "light": loose fuel
## goes on (feed_action "add"), else a burnable equipped tool is asked about, then burned. press_feed()
## takes the item or the tool away; the caller counts the burning time. After the fire goes out the ring
## needs `relight_needed` fuel (set_needed).

## The first fuel item held ("" if none).
static func held_fuel(inventory: Inventory) -> String:
	for entry in inventory.items():
		if String(Content.item(String(entry["id"])).get("kind", "")) == "fuel":
			return String(entry["id"])
	return ""


## The fuel the ring wants now (4 to light the first time, fewer to light it again).
func set_needed(n: int) -> void:
	needed = n


## Back to an empty ring that wants `n` fuel.
func reset_ring(n: int) -> void:
	needed = n
	count = 0
	_disarm()


func is_full() -> bool:
	return count >= needed


func remaining() -> int:
	return maxi(needed - count, 0)


## The equipped tool if it burns ({} if the hands are empty or the tool does not).
func burnable_tool(tools) -> Dictionary:
	var tool: Dictionary = tools.equipped()
	return tool if not tool.is_empty() and burnable.has(String(tool["id"])) else {}


func is_asking(num := 0) -> bool:
	return armed_left > 0.0 and (num == 0 or armed_num == num)


func missing(pot_placed: bool) -> Dictionary:
	return {"pot": not pot_placed, "fuel": remaining()}


## What interact does at the ring for player `num` now. A full ring lights (with the pot on it); else
## loose fuel goes on; else an equipped wooden tool is asked about, then burned; else nothing.
func action_for(inventory: Inventory, tools, pot_placed: bool, num := 0) -> String:
	if is_full():
		return LIGHT if pot_placed else ""
	if held_fuel(inventory) != "":
		return ADD
	var tool := burnable_tool(tools)
	if tool.is_empty():
		return ""
	return BURN if is_asking(num) and armed_uid == int(tool["uid"]) else BURN_ASK


func press(inventory: Inventory, tools, pot_placed: bool, num := 0) -> Dictionary:
	var action := action_for(inventory, tools, pot_placed, num)
	match action:
		ADD:
			var item := held_fuel(inventory)
			inventory.remove(item)
			count += 1
			_disarm()
			return {"action": ADD, "item": item}
		BURN_ASK:
			var tool := burnable_tool(tools)
			armed_uid = int(tool["uid"])
			armed_num = num
			armed_left = ask_s
			return {"action": BURN_ASK, "tool": String(tool["id"])}
		BURN:
			var tool := burnable_tool(tools)
			tools.remove(int(tool["uid"]))
			count += 1
			_disarm()
			return {"action": BURN, "tool": String(tool["id"])}
		LIGHT:
			return {"action": LIGHT}
	return {}


## What feeding a burning fire does for player `num` now: "add", "burn_ask", "burn" or "" (nothing to burn).
func feed_action(inventory: Inventory, tools, num := 0) -> String:
	if held_fuel(inventory) != "":
		return ADD
	var tool := burnable_tool(tools)
	if tool.is_empty():
		return ""
	return BURN if is_asking(num) and armed_uid == int(tool["uid"]) else BURN_ASK


## Does feed_action()'s action: {"action", "item" or "tool"}, {} if there was nothing to do. Takes
## `item_id` (if not "") instead of the first fuel held. Nothing is counted here.
func press_feed(inventory: Inventory, tools, num := 0, item_id := "") -> Dictionary:
	var action := feed_action(inventory, tools, num)
	if item_id != "" and inventory.count(item_id) > 0:
		action = ADD
	match action:
		ADD:
			var item := item_id if item_id != "" and inventory.count(item_id) > 0 else held_fuel(inventory)
			inventory.remove(item)
			_disarm()
			return {"action": ADD, "item": item}
		BURN_ASK:
			var tool := burnable_tool(tools)
			armed_uid = int(tool["uid"])
			armed_num = num
			armed_left = ask_s
			return {"action": BURN_ASK, "tool": String(tool["id"])}
		BURN:
			var tool := burnable_tool(tools)
			tools.remove(int(tool["uid"]))
			_disarm()
			return {"action": BURN, "tool": String(tool["id"])}
	return {}


func tick(delta: float, tools) -> void:
	if armed_left <= 0.0:
		return
	armed_left -= delta
	if armed_left <= 0.0 or tools.equipped_uid() != armed_uid:
		_disarm()


## The burn question is taken back (the fire was lit).
func clear_question() -> void:
	_disarm()


func _disarm() -> void:
	armed_uid = 0
	armed_num = 0
	armed_left = 0.0
