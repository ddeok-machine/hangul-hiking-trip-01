extends Node3D
## The items lying on the ground of one scene (dropped from the backpack), shared by the
## foraging and animal scenes. Each is a small flat disc coloured by the item's kind with its
## name_ko floating over it (placeholder art). They belong to the scene: no snapshot or bank
## holds them, a freed scene takes them with it, and clear() runs on a restart and on a new
## hike. No random numbers are used here, so the scenes' seeded layouts, spawns and loot are
## the same with or without drops. Data: foraging.ground_items.
##
##   landing_spot(feet) -> Vector2          where the next drop lands (the map keeps it walkable)
##   drop(item_id, flat_position, uses := -1) -> int   its index; uses is a tool's uses left
##   nearest(flat_position, radius) -> int  the nearest item within radius, or -1
##   take(index) -> Dictionary              {"id", "uses"}, and it is gone; {} for a bad index
##   clear()
##
## An index is only good until the next take() or clear().

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

## Successive drops turn by the golden angle, so they never stack on one point.
const TURN := 2.399963

var config: Dictionary = {}
var _height := Callable()
var _items: Array[Dictionary] = []  # {"id", "uses", "spot", "node"}
var _drops := 0  # counts every drop since the last clear(): the offset and the label height


## `ground_height` is x -> the ground's height there.
func setup(look: Dictionary, ground_height: Callable) -> void:
	name = "GroundItems"
	config = look
	_height = ground_height


func _enter_tree() -> void:
	if not GameState.hike_started.is_connected(clear):
		GameState.hike_started.connect(clear)


func _exit_tree() -> void:
	if GameState.hike_started.is_connected(clear):
		GameState.hike_started.disconnect(clear)


## `feet` plus a small offset (offset_min_m to offset_m metres) that depends only on how many
## drops there have been.
func landing_spot(feet: Vector2) -> Vector2:
	var near := float(config["offset_min_m"])
	var far := float(config["offset_m"])
	var reach := lerpf(near, far, float(_drops % 3) / 2.0)
	return feet + Vector2.from_angle(TURN * float(_drops)) * reach


func drop(item_id: String, flat_position: Vector2, uses := -1) -> int:
	if not Content.has_item(item_id):
		return -1
	var node := _make_node(item_id, float(_drops % 3) * float(config["stack_lift"]))
	add_child(node)
	var ground: float = _height.call(flat_position.x) if _height.is_valid() else 0.0
	node.position = Vector3(flat_position.x, ground, flat_position.y)
	_items.append({"id": item_id, "uses": uses, "spot": flat_position, "node": node})
	_drops += 1
	return _items.size() - 1


func nearest(flat_position: Vector2, radius: float) -> int:
	var best := -1
	var best_distance := INF
	for i in _items.size():
		var distance: float = flat_position.distance_to(_items[i]["spot"])
		if distance <= radius and distance < best_distance:
			best = i
			best_distance = distance
	return best


func take(index: int) -> Dictionary:
	if index < 0 or index >= _items.size():
		return {}
	var entry: Dictionary = _items[index]
	_items.remove_at(index)
	_free_node(entry["node"])
	return {"id": entry["id"], "uses": entry["uses"]}


func clear() -> void:
	for entry in _items:
		_free_node(entry["node"])
	_items.clear()
	_drops = 0


func count() -> int:
	return _items.size()


func id_of(index: int) -> String:
	return String(_items[index]["id"])


func spot_of(index: int) -> Vector2:
	return _items[index]["spot"]


func node_of(index: int) -> Node3D:
	return _items[index]["node"]


## The name an item is shown by: name_ko, or name_en for one without a Korean name.
static func name_of(item_id: String) -> String:
	var def: Dictionary = Content.item(item_id)
	var ko := String(def.get("name_ko", ""))
	return ko if ko != "" else String(def.get("name_en", item_id))


func _free_node(node: Node3D) -> void:
	remove_child(node)
	node.queue_free()


func _make_node(item_id: String, extra_lift: float) -> Node3D:
	var node := Node3D.new()
	node.name = "Ground_" + item_id
	var disc := CylinderMesh.new()
	disc.top_radius = float(config["disc_radius"])
	disc.bottom_radius = disc.top_radius
	disc.height = float(config["disc_height"])
	var colors: Dictionary = config["colors"]
	var material := StandardMaterial3D.new()
	material.albedo_color = _color(colors.get(String(Content.item(item_id).get("kind", "")), config["default_color"]))
	var mesh := MeshInstance3D.new()
	mesh.name = "Disc"
	mesh.mesh = disc
	mesh.material_override = material
	mesh.position.y = disc.height / 2.0 + 0.01
	node.add_child(mesh)
	var label := Label3D.new()
	label.name = "Name"
	label.text = name_of(item_id)
	label.font = FONT
	label.font_size = int(config["font_size"])
	label.pixel_size = float(config["pixel_size"])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.shaded = false
	label.no_depth_test = true  # readable behind a prop or a bump of the ground
	label.render_priority = int(config["render_priority"])
	label.outline_render_priority = int(config["render_priority"]) - 1
	label.outline_size = int(config["outline_size"])
	label.outline_modulate = Color(0.08, 0.06, 0.1)
	label.modulate = _color(config["text_color"])
	label.position.y = float(config["label_lift"]) + extra_lift
	node.add_child(label)
	return node


static func _color(value: Array) -> Color:
	return Color(float(value[0]), float(value[1]), float(value[2]))
