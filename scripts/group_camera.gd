extends RefCounted
## One orthographic top-down camera that keeps a group of targets in view (K2a-ii). Written for the
## camp's two travelers, but it knows nothing of any scene: it is given a Camera3D, its settings
## and the ground its view may show, and each frame the points to keep in view.
##
## The view follows the middle of the targets and pulls back (a bigger ortho size) as they separate,
## up to settings.size_max; both move smoothly (follow_rate, zoom_rate), never jump. At the limit a
## point is held inside the view with clamp_into_view(): the scene moves the traveler back to the
## screen edge instead of letting them leave it.
##
## Settings (all numbers; the scene reads them from its data):
##   pitch_deg      the camera's downward angle
##   distance       how far the camera sits from the ground point it looks at
##   size_min       the closest the view gets (the ortho size, the screen's height in m across the picture)
##   size_max       the farthest it pulls back
##   margin_m       the room kept round the targets while the view can still grow
##   edge_m         how far inside the view's edge a point is held at the limit
##   follow_rate    how fast the view's centre follows (per second)
##   zoom_rate      how fast its size follows
##   lead           metres the view looks ahead, to the far side, at size_min (less as it zooms out)
##   far_overshoot_m   how far past the bounds' far edge the view may see
## Ground points are Vector2 over (x, z), the ground at y = 0, +z toward the camera.

var camera: Camera3D
var settings: Dictionary = {}
## The ground the view's edges may reach (x, z); the far edge may overshoot, the others reach edge_m past.
var bounds := Rect2()
## The ground point at the middle of the view, and the camera's ortho size now.
var aim := Vector2.ZERO
var size := 9.0
## True while the targets are farther apart than size_max can hold with the room asked for: the
## scene then holds them at the edge (clamp_into_view).
var limited := false

var _aspect := 16.0 / 9.0


func _init(camera_node: Camera3D, config: Dictionary, ground_bounds: Rect2) -> void:
	camera = camera_node
	settings = config.duplicate()
	bounds = ground_bounds
	size = float(settings["size_min"])
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.rotation_degrees = Vector3(-float(settings["pitch_deg"]), 0.0, 0.0)
	_apply()


## The ortho size that holds `targets` with the room asked for, between size_min and size_max.
func size_needed(targets: Array, aspect: float) -> float:
	if targets.is_empty():
		return size
	return clampf(size_wanted(targets, aspect), float(settings["size_min"]), float(settings["size_max"]))


## The size the room asked for would take, whatever the limits say.
func size_wanted(targets: Array, aspect: float) -> float:
	var box := _box_of(targets)
	var sine := sin(deg_to_rad(float(settings["pitch_deg"])))
	var room := float(settings["margin_m"])
	var wide := (box.size.x + 2.0 * room) / maxf(aspect, 0.01)
	var deep := (box.size.y + 2.0 * (room + float(settings["lead"]))) * sine
	return maxf(wide, deep)


## One frame: the view moves toward the middle of `targets` and its size toward what they need.
## `view_size` is the viewport's size in pixels (its aspect is what the width of the view comes from).
## `snap` puts the view there at once. No targets: it stays where it is.
func update(targets: Array, delta: float, view_size: Vector2, snap := false) -> void:
	_aspect = view_size.x / maxf(view_size.y, 1.0)
	limited = false
	if not targets.is_empty():
		var box := _box_of(targets)
		var want := size_needed(targets, _aspect)
		limited = size_wanted(targets, _aspect) > float(settings["size_max"]) + 0.0001
		var lead := float(settings["lead"]) * float(settings["size_min"]) / maxf(want, 0.01)
		var centre := box.get_center() - Vector2(0.0, lead)
		if limited:  # the view cannot grow: it stays where it is as long as it holds them, so nobody is dragged along
			centre = _hold_range(box, aim, centre)
		if snap:
			size = want
			aim = centre
		else:
			size = lerpf(size, want, 1.0 - exp(-float(settings["zoom_rate"]) * delta))
			aim = aim.lerp(centre, 1.0 - exp(-float(settings["follow_rate"]) * delta))
	_apply()


## The ground the view shows now, over (x, z).
func view_rect() -> Rect2:
	var half := view_half()
	return Rect2(aim - half, half * 2.0)


## Half the ground the view shows: its width and its depth along z.
func view_half() -> Vector2:
	var sine := sin(deg_to_rad(float(settings["pitch_deg"])))
	return Vector2(size * _aspect, size / sine) / 2.0


## `point` moved to the nearest spot inside the view, edge_m from its edges (itself if it is inside).
func clamp_into_view(point: Vector2) -> Vector2:
	var view := view_rect().grow(-float(settings["edge_m"]))
	if view.size.x <= 0.0 or view.size.y <= 0.0:
		return point
	return Vector2(clampf(point.x, view.position.x, view.end.x), clampf(point.y, view.position.y, view.end.y))


## True if the view shows `point` (edge_m inside its edges).
func holds(point: Vector2) -> bool:
	return view_rect().grow(-float(settings["edge_m"])).has_point(point)


func _box_of(targets: Array) -> Rect2:
	var box := Rect2(targets[0], Vector2.ZERO)
	for point in targets:
		box = box.expand(point)
	return box


## Puts the camera over `aim` at `size`, the view slid back over the bounds if it strays past them.
func _apply() -> void:
	aim += _fit_shift()
	var pitch := deg_to_rad(float(settings["pitch_deg"]))
	var distance := float(settings["distance"])
	camera.size = size
	camera.global_position = Vector3(aim.x, distance * sin(pitch), aim.y + distance * cos(pitch))


## How far the view must slide to stay over the bounds: centred if it is bigger than they are.
func _fit_shift() -> Vector2:
	var half := view_half()
	var edge := float(settings["edge_m"])
	var left := bounds.position.x - edge
	var right := bounds.end.x + edge
	var far := bounds.position.y - float(settings["far_overshoot_m"])
	var near := bounds.end.y + edge
	var shift := Vector2.ZERO
	if half.x * 2.0 >= right - left:
		shift.x = (left + right) / 2.0 - aim.x
	elif aim.x - half.x < left:
		shift.x = left - (aim.x - half.x)
	elif aim.x + half.x > right:
		shift.x = right - (aim.x + half.x)
	if half.y * 2.0 >= near - far:
		shift.y = (far + near) / 2.0 - aim.y
	elif aim.y - half.y < far:
		shift.y = far - (aim.y - half.y)
	elif aim.y + half.y > near:
		shift.y = near - (aim.y + half.y)
	return shift


## `from` moved the least that still holds the whole of `box` (edge_m inside the view's edges), per
## axis; `fallback` on an axis where the view is too small for the box (then the middle is best).
func _hold_range(box: Rect2, from: Vector2, fallback: Vector2) -> Vector2:
	var room := view_half() - Vector2.ONE * float(settings["edge_m"])
	var out := fallback
	if box.size.x <= 2.0 * room.x:
		out.x = clampf(from.x, box.end.x - room.x, box.position.x + room.x)
	if box.size.y <= 2.0 * room.y:
		out.y = clampf(from.y, box.end.y - room.y, box.position.y + room.y)
	return out
