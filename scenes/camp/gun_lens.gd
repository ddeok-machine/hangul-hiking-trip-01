extends Control
## The few drops of blood that hit the lens (K6b-2): round red blobs high up in the picture that run down a little and fade.
## Never more than the data's cap, none bigger than a few percent of the picture's height, and nothing else on this layer:
## the picture itself is never tinted. Data: camp.walk.threat.cutscene.shows.gun.lens.

var drops: Array[Dictionary] = []  ## {at: Vector2 (0..1 of the picture), r: share of its height, age, a}

var _cfg: Dictionary = {}


func setup(cfg: Dictionary) -> void:
	_cfg = cfg
	name = "Drops"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## A drop at `at` (0..1 of the picture, both ways) `r` of the picture's height big, unless the cap is full (false).
func add(at: Vector2, r: float) -> bool:
	if drops.size() >= int(_cfg["count"]):
		return false
	drops.append({"at": at, "r": r, "age": 0.0, "a": 1.0})
	queue_redraw()
	return true


func tick(delta: float) -> void:
	for drop in drops.duplicate():
		drop["age"] = float(drop["age"]) + delta
		var u: float = float(drop["age"]) / maxf(float(_cfg["life_s"]), 0.001)
		drop["at"] =Vector2((drop["at"] as Vector2).x, (drop["at"] as Vector2).y + float(_cfg["fall"]) * delta)
		drop["a"] = clampf(1.0 - (u - 0.5) * 2.0, 0.0, 1.0)
		if u >= 1.0:
			drops.erase(drop)
	if not drops.is_empty() or has_meta("drawn"):
		queue_redraw()
		set_meta("drawn", not drops.is_empty())


func clear() -> void:
	drops.clear()
	queue_redraw()


func _draw() -> void:
	var base: Array = _cfg.get("color", [0.5, 0.0, 0.0, 0.8])
	for drop in drops:
		var colour := Color(float(base[0]), float(base[1]), float(base[2]), float(base[3]) * float(drop["a"]))
		var centre: Vector2 = (drop["at"] as Vector2) * size
		var radius: float = float(drop["r"]) * size.y
		draw_circle(centre, radius, colour)
		draw_circle(centre + Vector2(-radius * 0.3, -radius * 0.3), radius * 0.28, Color(1.0, 0.7, 0.7, 0.45 * float(drop["a"])))
