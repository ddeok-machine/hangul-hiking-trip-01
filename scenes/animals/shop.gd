extends RefCounted
## The 막걸리 아저씨's shop, with no nodes (Prompt 9g-i; data: animals.seller.stock and .shop):
## whether it is open, which row is selected, what is left of each row, and the one line it says.
## The map decides whether it may open and does the pausing; ShopHud draws it.
##
##   open(allowed) / close()
##   key(action) -> String       "left"/"up", "right"/"down" step between the rows with wrap ("moved");
##                               "place" says "buy"
##   buy(index, inventory, tools) -> Dictionary
##                               {"ok", "reason" ("" | "sold_out" | "not_enough"), "item", "price"}:
##                               ONE item for its price in DDEOK (the Inventory item "ddeok", one stacked
##                               row); a tool goes on the belt with full uses. Nothing is ever bought back.
##   left_of(index), price_of(index), item_of(index)
##   tick(delta)                 the line goes after message_seconds

const CURRENCY := "ddeok"

var is_open := false
var closed_for_good := false
var selected := 0
var message := ""
var message_left := 0.0
## True when the latest line was a refusal (the HUD colours it).
var message_bad := false
## [{"item", "price", "left"}], in the order of the data.
var rows: Array[Dictionary] = []

var _texts: Dictionary = {}


func _init(seller_config: Dictionary) -> void:
	_texts = seller_config["shop"]
	for entry in seller_config["stock"]:
		rows.append({"item": String(entry["item"]), "price": int(entry["price"]), "left": int(entry["count"])})


func open(allowed: bool) -> bool:
	if not allowed or is_open or closed_for_good:
		return false
	is_open = true
	return true


## Prompt 9g-ii: the cart was wrecked: it never opens again this hike, and what was left in
## stock spilled out (the rows read 0 left). Returns the item ids left, one per unit, in row order.
func close_for_good() -> Array[String]:
	close()
	closed_for_good = true
	var spilled: Array[String] = []
	for row in rows:
		for n in int(row["left"]):
			spilled.append(String(row["item"]))
		row["left"] = 0
	return spilled


## One item id per unit still in stock, in row order.
func stock_left() -> Array[String]:
	var left: Array[String] = []
	for row in rows:
		for n in int(row["left"]):
			left.append(String(row["item"]))
	return left


## Closes it and forgets the line; the selected row is kept for the next visit.
func close() -> bool:
	if not is_open:
		return false
	is_open = false
	message = ""
	message_left = 0.0
	message_bad = false
	return true


func item_of(index: int) -> String:
	return String(rows[index]["item"])


func price_of(index: int) -> int:
	return int(rows[index]["price"])


func left_of(index: int) -> int:
	return int(rows[index]["left"])


## A key action ("left", "right", "up", "down" or "place"). "" if nothing happened.
func key(action: String) -> String:
	if not is_open or rows.is_empty():
		return ""
	if action == "place":
		return "buy"
	if not action in ["left", "right", "up", "down"]:
		return ""
	selected = posmod(selected + (1 if action in ["right", "down"] else -1), rows.size())
	return "moved"


## Selects a row (a click). False for an index that is no row.
func select(index: int) -> bool:
	if not is_open or index < 0 or index >= rows.size():
		return false
	selected = index
	return true


## Buys one of a row: the price leaves the DDEOK stack, the item arrives, one less is left.
func buy(index: int, inventory, tools) -> Dictionary:
	if not is_open or index < 0 or index >= rows.size():
		return {"ok": false, "reason": "no_row", "item": "", "price": 0}
	var row: Dictionary = rows[index]
	var item_id := String(row["item"])
	var price := int(row["price"])
	var result := {"ok": false, "reason": "", "item": item_id, "price": price}
	if int(row["left"]) < 1:
		result["reason"] = "sold_out"
		_say(String(_texts["sold_out_text"]), true)
		return result
	if inventory.count(CURRENCY) < price or not inventory.remove(CURRENCY, price):
		result["reason"] = "not_enough"
		_say(String(_texts["not_enough_text"]), true)
		return result
	var def: Dictionary = Content.item(item_id)
	var given := false
	if String(def.get("kind", "")) == "tool":
		given = tools.add(item_id) > 0  # full uses
	else:
		given = inventory.add(item_id)
	if not given:  # (cannot happen with the data's items) the price comes back
		inventory.add(CURRENCY, price)
		result["reason"] = "no_item"
		return result
	row["left"] = int(row["left"]) - 1
	result["ok"] = true
	_say(String(_texts["bought_text"]).replace("{item}", String(def.get("name_ko", item_id))), false)
	return result


func _say(text: String, bad: bool) -> void:
	message = text
	message_left = float(_texts["message_seconds"])
	message_bad = bad


func tick(delta: float) -> void:
	if message == "":
		return
	message_left -= delta
	if message_left <= 0.0:
		message = ""
		message_left = 0.0
		message_bad = false
