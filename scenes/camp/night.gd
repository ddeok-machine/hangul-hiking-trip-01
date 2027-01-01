extends RefCounted
## The end of the camp's night (K7), with no nodes and no mountain names: who has chosen to sleep, how long the night
## waits for the camp to fall quiet, and what the bank hands on. The camp (camp.gd) knows the scene and gives this class
## what it needs; data: camp.walk.night.
##
##   votes            player number -> true: who chose "Go to sleep" (a second press) and waits for the others
##   vote(n) / cancel(n) / prune(voters) / all_in(voters) / wanting(n, voters)
##   begin_wait()     the night is full: no new dish; the camp is given wait_max_s to fall quiet
##   tick_wait(dt, idle)   "" while it waits, "idle" once everything is quiet, "timeout" when the time is up
##
## Static helpers: without_fuel() (a backpack snapshot with the loose fuel thrown away), dish_kind() and report() (the
## --debug-carry text of what a bank holds).

var votes: Dictionary = {}
var waiting := false  ## the night is full and the camp has not fallen quiet yet
var waited := 0.0  ## seconds the night has waited so far
var wait_max_s := 45.0


func _init(config: Dictionary = {}) -> void:
	wait_max_s = float(config.get("wait_max_s", 45.0))


# ---- Who wants to sleep ----

## `num` chose it. True if they had not before.
func vote(num: int) -> bool:
	if votes.has(num):
		return false
	votes[num] = true
	return true


## `num` changed their mind. True if they had chosen.
func cancel(num: int) -> bool:
	return votes.erase(num)


func has_vote(num: int) -> bool:
	return votes.has(num)


func clear_votes() -> void:
	votes.clear()


## Drops the votes of players who are not among `voters` (a dead traveler's player, a downed one's).
func prune(voters: Array) -> void:
	for num in votes.keys():
		if not voters.has(num):
			votes.erase(num)


## Every one of `voters` has chosen (and there is somebody to choose).
func all_in(voters: Array) -> bool:
	if voters.is_empty():
		return false
	for num in voters:
		if not votes.has(num):
			return false
	return true


## The players among `voters`, other than `num`, who have chosen and wait.
func wanting(num: int, voters: Array) -> Array[int]:
	var out: Array[int] = []
	for other in voters:
		if int(other) != num and votes.has(other):
			out.append(int(other))
	return out


# ---- The wait at full night ----

func begin_wait() -> void:
	waiting = true
	waited = 0.0


func stop_wait() -> void:
	waiting = false
	waited = 0.0


## One tick. `idle`: nothing is running any more (no dish, no eat question, no revival, no sweep).
func tick_wait(delta: float, idle: bool) -> String:
	if not waiting:
		return ""
	if idle:
		return "idle"
	waited += maxf(delta, 0.0)
	if waited >= wait_max_s - 0.0001:
		return "timeout"
	return ""


# ---- What the bank holds ----

## `snapshot` (item id -> count) without the items of `fuel_ids`.
static func without_fuel(snapshot: Dictionary, fuel_ids: Array) -> Dictionary:
	var out := {}
	for id in snapshot:
		if not fuel_ids.has(id):
			out[id] = snapshot[id]
	return out


## "full", "plain" or "charcoal" for a dish item of `camp`, "" for anything else.
static func dish_kind(camp: Dictionary, item_id: String) -> String:
	if String(camp.get("charcoal", "")) != "" and item_id == String(camp["charcoal"]):
		return "charcoal"
	for id in camp.get("recipes", {}):
		var items: Dictionary = camp["recipes"][id].get("items", {})
		if items.get("full", "") == item_id:
			return "full"
		if items.get("plain", "") == item_id:
			return "plain"
	return ""


## --debug-carry: what a pending bank holds, one line each: the travelers (hearts, lost parts, death), the dishes (full,
## plain, charcoal), the notes, the completed recipes and the tools. `is_note` tells a note item from the rest.
static func report(bank: Dictionary, camp: Dictionary, units_per_heart: int, travelers: Array, is_note: Callable) -> String:
	var rows: Array[String] = []
	for t in travelers:
		var state: Dictionary = bank.get("carried", {}).get(t, {})
		var lost: Dictionary = state.get("lost", {})
		var parts: Array[String] = []
		for part in lost:
			var sides: Array = (lost[part] as Array).filter(func(s) -> bool: return String(s) != "")
			parts.append(String(part) if sides.is_empty() else "%s (%s)" % [part, "+".join(PackedStringArray(sides))])
		var hearts := float(bank.get("units", {}).get(t, 0)) / float(units_per_heart)
		var cause := String(state.get("death_cause", ""))
		rows.append("%s: hearts %s | lost: %s | death_cause: %s" % [t, str(hearts), ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "none", cause if cause != "" else "none"])
	var bag: Dictionary = bank.get("inventory", {})
	var dishes: Array[String] = []
	var notes: Array[String] = []
	for id in bag:
		var kind := dish_kind(camp, String(id))
		if kind != "":
			dishes.append("%s x%d (%s)" % [id, int(bag[id]), kind])
		elif is_note.call(String(id)):
			notes.append(String(id))
	var done: Array[String] = []
	for rid in bank.get("recipes_done", {}):
		done.append(String(rid))
	var tools: Array[String] = []
	for entry in (bank.get("tools", {}) as Dictionary).get("tools", []):
		tools.append("%s (%s)" % [entry.get("id", "?"), str(entry.get("uses", "?"))])
	rows.append("dishes: %s" % (", ".join(PackedStringArray(dishes)) if not dishes.is_empty() else "none"))
	rows.append("notes: %s" % (", ".join(PackedStringArray(notes)) if not notes.is_empty() else "none"))
	rows.append("recipes: %s" % (", ".join(PackedStringArray(done)) if not done.is_empty() else "none"))
	rows.append("tools: %s" % (", ".join(PackedStringArray(tools)) if not tools.is_empty() else "none"))
	return "\n".join(PackedStringArray(rows))
