extends CharacterBody3D
## A placeholder traveler: a capsule and a nose box that
## shows which way it faces. The origin is at its feet.

const HEIGHT := 1.7
const RADIUS := 0.35
const GRAVITY := 20.0
const FLOOR_SNAP := 0.3          # stays glued to the ground going downhill
const FLOOR_MAX_ANGLE := 35.0    # steeper than this is a wall, not floor

var speed: float = 4.5
## Where the origin may stand, as a Rect2 over (x, z).
var bounds := Rect2()
## Optional: x -> the largest z the origin may have there (the view's bottom edge
## moves with the slope). Applied on top of `bounds`.
var near_limit := Callable()
## Optional: a strip over (x, z) through the right edge of `bounds`, open once the scene is
## finished. While its size is not zero, a traveler may walk through it, from the edge to
## its end.x, and is held inside its z range there. Empty (the default) = the edge is a wall.
var gap := Rect2()
## Optional sideways push in m/s over (x, z), added to the walking step (the animal scene's dizziness).
## It only acts while the traveler walks. Zero (the default) = none.
var drift := Vector2.ZERO
var on_floor := false
var _floor_normal := Vector3.UP
var _fall_speed := 0.0
var _body_material: StandardMaterial3D
var _body_color := Color.WHITE
var _flash: Tween
var _lie_tween: Tween
## Downed (0 hearts): lying on its side, grey, with a label; see lie_down().
var downed := false
var _pivot: Node3D       # holds the body and the nose, so lying down tips only them
var _down_label: Label3D
var _normal_color := Color.WHITE
var _normal_layer := 1


static func gray_mesh(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	return instance


func setup(display_name: String, color: Color) -> void:
	name = display_name
	var capsule := CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	var body := gray_mesh(capsule, color)
	_body_material = body.material_override
	_body_color = color
	_normal_color = color
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	body.position.y = HEIGHT / 2.0
	_pivot.add_child(body)

	var nose_mesh := BoxMesh.new()
	nose_mesh.size = Vector3(0.2, 0.2, 0.3)
	var nose := gray_mesh(nose_mesh, color.darkened(0.45))
	nose.position = Vector3(0.0, HEIGHT * 0.8, -RADIUS)
	_pivot.add_child(nose)

	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)


## Placeholder hit feedback: the body flashes `tint` and fades back to its own
## colour over `time` seconds.
func flash(tint: Color, time: float) -> void:
	if _flash != null and _flash.is_valid():
		_flash.kill()
	_body_material.albedo_color = tint
	_flash = create_tween()
	_flash.tween_property(_body_material, "albedo_color", _body_color, time)


## Ends a flash at once: the body is its own colour again.
func reset_flash() -> void:
	if _flash != null and _flash.is_valid():
		_flash.kill()
	_body_material.albedo_color = _body_color


## Placeholder kill: the traveler is thrown `away` (a world offset) and falls on
## its side over `time` seconds. It stays down; nothing drives it afterwards.
func knock_down(away: Vector3, time: float, tilt_degrees: float = 90.0) -> void:
	var side := -1.0 if away.x >= 0.0 else 1.0  # falls away from where it is thrown
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position", global_position + away, time)
	tween.tween_property(self, "rotation:z", side * deg_to_rad(tilt_degrees), time)


## Downed: the body tips onto its side over `seconds`, turns `tint`, a small `text` label hangs
## above it and other bodies pass through it (so the rescuer can stand beside it). A flash
## now fades back to the grey. `label_font` is the label's font.
func lie_down(tint: Color, text: String, label_height: float, label_font: Font, seconds: float = 0.25) -> void:
	if downed:
		return
	downed = true
	_normal_layer = collision_layer
	collision_layer = 0
	_body_color = tint
	reset_flash()
	_lie_tween = create_tween().set_parallel(true)
	_lie_tween.tween_property(_pivot, "rotation:z", PI / 2.0, maxf(seconds, 0.001))
	_lie_tween.tween_property(_pivot, "position:y", RADIUS, maxf(seconds, 0.001))
	if _down_label == null:
		_down_label = Label3D.new()
		_down_label.name = "DownLabel"
		_down_label.font = label_font
		_down_label.font_size = 40
		_down_label.pixel_size = 0.01
		_down_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_down_label.shaded = false
		_down_label.no_depth_test = true
		_down_label.outline_size = 12
		_down_label.outline_modulate = Color(0.08, 0.06, 0.1)
		add_child(_down_label)
	_down_label.text = text
	_down_label.position = Vector3(0.0, label_height, 0.0)
	_down_label.visible = true


## Revived: upright and its own colour again. The next drive() settles it onto the ground.
func stand_up() -> void:
	if not downed:
		return
	downed = false
	collision_layer = _normal_layer
	_body_color = _normal_color
	reset_flash()
	if _lie_tween != null and _lie_tween.is_valid():
		_lie_tween.kill()
	_pivot.rotation.z = 0.0
	_pivot.position.y = 0.0
	if _down_label != null:
		_down_label.visible = false


## The body's current colour, so tests can see the flash.
func body_color() -> Color:
	return _body_material.albedo_color


## Walks with an input vector: x = along the stage, y = depth (up = into the
## scene, so y < 0 is away from the camera). Same speed in every direction.
func drive(input: Vector2, delta: float) -> void:
	var dir := input.limit_length(1.0)
	if dir.is_zero_approx():
		_settle(delta)
		return
	_move(Vector3(dir.x, 0.0, dir.y) * speed * delta, delta)
	_face(dir)


## Placeholder AI: walks toward `target` and stops `stop_distance` short of it.
func follow(target: Vector3, stop_distance: float, delta: float) -> void:
	var to := target - global_position
	to.y = 0.0
	var distance := to.length()
	if distance <= stop_distance:
		_settle(delta)
		return
	var dir := to / distance
	_move(dir * minf(speed * delta, distance - stop_distance), delta)
	_face(Vector2(dir.x, dir.z))


## `motion` is the horizontal step. On a slope it is tilted along the ground,
## so uphill and downhill cover the same distance along x and z.
func _move(motion: Vector3, delta: float) -> void:
	var step := motion + Vector3(drift.x, 0.0, drift.y) * delta
	if on_floor:
		step.y = -(_floor_normal.x * step.x + _floor_normal.z * step.z) / _floor_normal.y
	var before_x := global_position.x
	var hit := move_and_collide(step)
	if hit:
		move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	var p := global_position
	p.x = clampf(p.x, bounds.position.x, bounds.end.x if gap.size.x <= 0.0 else gap.end.x)
	if p.x > bounds.end.x:
		# Only through the gap: you must enter it within its z range, then you stay in it.
		if before_x > bounds.end.x or (p.z >= gap.position.y and p.z <= gap.end.y):
			p.z = clampf(p.z, gap.position.y, gap.end.y)
		else:
			p.x = bounds.end.x
	p.z = clampf(p.z, bounds.position.y, bounds.end.y)
	if near_limit.is_valid():
		p.z = minf(p.z, float(near_limit.call(p.x)))
	global_position = p
	_settle(delta)


## Gravity and floor snapping, once per tick whether or not the traveler walked.
func _settle(delta: float) -> void:
	var min_up := cos(deg_to_rad(FLOOR_MAX_ANGLE))
	var hit: KinematicCollision3D
	if on_floor:
		_fall_speed = 0.0
		hit = move_and_collide(Vector3(0.0, -FLOOR_SNAP, 0.0))
	else:
		_fall_speed += GRAVITY * delta
		hit = move_and_collide(Vector3(0.0, -_fall_speed * delta, 0.0))
	on_floor = hit != null and hit.get_normal().y >= min_up
	if on_floor:
		_floor_normal = hit.get_normal()
		_fall_speed = 0.0


func _face(dir: Vector2) -> void:
	rotation.y = atan2(-dir.x, -dir.y)
