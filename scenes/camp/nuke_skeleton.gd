extends RefCounted
## The black skeleton of a traveler (K6b-3), placeholder art made of a few primitives per bone: a skull and a jaw, the spine, the
## ribs, the pelvis, and the bones of the arms, hands, legs and feet. A bone stands where the piece of the body it belongs to
## stands (so a seated or a lying traveler is a seated or a lying skeleton) and only if that piece is still there: a part that was
## lost before is a bone that is missing. Data: camp.walk.threat.cutscene.shows.nuke.skeleton: bones is piece -> [part...], a part
## being {shape: cyl|sphere|box|torus, size, at, rot_deg, scale} in the piece's own space (metres).


## The bones of `view` (a BodyView) that its pieces still have, as pivots under the view's root: [{node, piece, parts}]. `meshes` is
## a cache shared by the skeletons of one show; `budget` the most parts that may be made (the data's cap). The pieces are left as
## they are: the caller hides them.
static func build(view, spec: Dictionary, material: Material, meshes: Dictionary, budget: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var made := 0
	var bones: Dictionary = spec["bones"]
	for piece_name in bones:
		if not view.has_piece(String(piece_name)) or not view.piece_visible(String(piece_name)):
			continue
		var parts: Array = bones[piece_name]
		if made + parts.size() > budget:
			continue
		var pivot := Node3D.new()
		pivot.name = "Bone_" + String(piece_name)
		view.root.add_child(pivot)
		for part in parts:
			var node := MeshInstance3D.new()
			node.mesh = _mesh_of(part, meshes)
			node.material_override = material
			node.position = _vec3(part["at"])
			node.rotation_degrees = _vec3(part["rot_deg"])
			node.scale = _vec3(part["scale"])
			pivot.add_child(node)
			made += 1
		out.append({"node": pivot, "piece": String(piece_name), "parts": parts.size()})
		sync(out[out.size() - 1], view)
	return out


## The pivot goes where its piece is (in the root's space).
static func sync(entry: Dictionary, view) -> void:
	var node: Node3D = entry["node"]
	var piece: Node3D = view.piece(String(entry["piece"]))
	if piece == null or not is_instance_valid(node):
		return
	node.position = piece.position
	node.rotation = piece.rotation
	node.scale = piece.scale


## Every bone of one skeleton (the pivots' children), for the tests.
static func parts_of(entries: Array) -> int:
	var n := 0
	for entry in entries:
		n += int(entry["parts"])
	return n


static func _mesh_of(part: Dictionary, meshes: Dictionary) -> Mesh:
	var key := "%s%s" % [String(part["shape"]), str(part["size"])]
	if meshes.has(key):
		return meshes[key]
	var size: Array = part["size"]
	var mesh: Mesh
	match String(part["shape"]):
		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius = float(size[0])
			sphere.height = float(size[0]) * 2.0
			sphere.radial_segments = 10
			sphere.rings = 5
			mesh = sphere
		"box":
			var box := BoxMesh.new()
			box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
			mesh = box
		"torus":
			var torus := TorusMesh.new()
			torus.inner_radius = float(size[0])
			torus.outer_radius = float(size[1])
			torus.rings = 14
			torus.ring_segments = 6
			mesh = torus
		_:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = float(size[0])
			cylinder.bottom_radius = float(size[0])
			cylinder.height = float(size[1])
			cylinder.radial_segments = 8
			cylinder.rings = 1
			mesh = cylinder
	meshes[key] = mesh
	return mesh


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))
