extends RefCounted
## The camp's pot (K2a), with no nodes: a dented pot lies under a rock at one of the data's
## spots (chosen by a seed), its handle sticking out. One interact lifts the rock, the next picks the
## pot up; it is carried in the hands (never the backpack). Interact at the fire spot places it for
## good, anywhere else puts it down. Data: camp.walk.pot and camp.walk.fire_spot.
##
## Phases: "hidden" (under its rock), "lifted" (rock moved, the pot lies on its spot), "carried" (by
## `carrier`), "down" (put down at `at`), "placed" (on the fire spot for good).
##
## Everything is over (x, z) as Vector2.

const HIDDEN := "hidden"
const LIFTED := "lifted"
const CARRIED := "carried"
const DOWN := "down"
const PLACED := "placed"

## The actions action_for() names: what the interact key would do for a traveler now.
const LIFT := "lift"
const TAKE := "take"
const PLACE := "place"
const PUT_DOWN := "put_down"

var phase := HIDDEN
var carrier := ""
## Where the pot lies (hidden, lifted, down), or stands (placed).
var at := Vector2.ZERO
var spot_index := 0
var spots: Array[Vector2] = []
var fire := Vector2.ZERO
var reach_m := 1.5
var place_radius_m := 1.7


## `pot_config` is camp.walk.pot, `fire_config` camp.walk.fire_spot. `seed_value` picks the spot.
func _init(pot_config: Dictionary, fire_config: Dictionary, seed_value: int) -> void:
	for spot in pot_config["spots"]:
		spots.append(Vector2(float(spot[0]), float(spot[1])))
	reach_m = float(pot_config["reach_m"])
	fire = Vector2(float(fire_config["at"][0]), float(fire_config["at"][1]))
	place_radius_m = float(fire_config["place_radius_m"])
	spot_index = choose_spot(spots.size(), seed_value)
	at = spots[spot_index]


## Which of `count` spots a seed picks (the same seed, the same spot).
static func choose_spot(count: int, seed_value: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 2654435761 + 12345
	return rng.randi_range(0, count - 1)


func is_carried() -> bool:
	return phase == CARRIED


func is_placed() -> bool:
	return phase == PLACED


## The spot of the rock the pot hides under.
func rock_spot() -> Vector2:
	return spots[spot_index]


## What the interact key does for `who` standing at `me` now: "lift", "take", "place", "put_down",
## or "" (nothing to do with the pot). A pot in someone's hands is only theirs to place or put down.
func action_for(who: String, me: Vector2) -> String:
	match phase:
		HIDDEN:
			return LIFT if me.distance_to(rock_spot()) <= reach_m else ""
		LIFTED, DOWN:
			return TAKE if me.distance_to(at) <= reach_m else ""
		CARRIED:
			if who != carrier:
				return ""
			return PLACE if me.distance_to(fire) <= place_radius_m else PUT_DOWN
	return ""


## Does the action: returns {"action": ...} (see action_for), or {} if there was none. `put_at` is
## where a put-down pot lands (the scene keeps it on walkable ground).
func interact(who: String, me: Vector2, put_at: Vector2) -> Dictionary:
	var action := action_for(who, me)
	match action:
		LIFT:
			phase = LIFTED
		TAKE:
			phase = CARRIED
			carrier = who
		PLACE:
			phase = PLACED
			at = fire
			carrier = ""
		PUT_DOWN:
			phase = DOWN
			at = put_at
			carrier = ""
		_:
			return {}
	return {"action": action}


## The carrier cannot carry on (downed, say): the pot lies where they stand.
func drop_at(spot: Vector2) -> bool:
	if phase != CARRIED:
		return false
	phase = DOWN
	at = spot
	carrier = ""
	return true
