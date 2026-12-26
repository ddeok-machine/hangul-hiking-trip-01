extends RefCounted
## The cookware the camp shares between its cooking stations (K3b), with no nodes and no mountain
## names. `counts` says how many dishes may use each cookware at once (one of each unless the data
## says more; an id it doesn't list counts 1). A dish claims the cookware it uses when it starts and
## holds it until it ends (finished, given up or restart); a station can narrow its claim.
##
##   available(num, present)   the cookware of `present` that station `num` may use now
##   claim(num, ids)           holds `ids` for station `num` (replacing what it held); false if one is taken
##   release(num) / clear()
##   holders(id)               the station numbers using `id`
##   in_use(num, id)           true if every copy of `id` is held by other stations

var counts: Dictionary = {}
var claims: Dictionary = {}  ## station number -> Array of cookware ids


func _init(cookware_counts: Dictionary) -> void:
	counts = cookware_counts.duplicate()


func count_of(id: String) -> int:
	return int(counts.get(id, 1))


## How many stations other than `num` hold `id`.
func held_by_others(num: int, id: String) -> int:
	var n := 0
	for other in claims:
		if int(other) != num and (claims[other] as Array).has(id):
			n += 1
	return n


func in_use(num: int, id: String) -> bool:
	return held_by_others(num, id) >= count_of(id)


func available(num: int, present: Array) -> Array:
	var out: Array = []
	for id in present:
		if not in_use(num, String(id)):
			out.append(id)
	return out


func holders(id: String) -> Array:
	var out: Array = []
	for num in claims:
		if (claims[num] as Array).has(id):
			out.append(num)
	return out


func held(num: int) -> Array:
	return (claims.get(num, []) as Array).duplicate()


func claim(num: int, ids: Array) -> bool:
	for id in ids:
		if in_use(num, String(id)):
			return false
	claims[num] = ids.duplicate()
	return true


func release(num: int) -> void:
	claims.erase(num)


func clear() -> void:
	claims.clear()
