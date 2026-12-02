extends Node3D
## The placeholder look of the 막걸리 아저씨 and his 수레 (Prompt 9g-i; data: animals.seller.look):
## a bright capsule man with his name above in Noto Sans KR, and a box cart on two cylinder wheels.
## The cart has a solid box (a StaticBody3D) once he has parked; the man has no collider.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")
const Traveler := preload("res://scenes/foraging/traveler.gd")

var man_node: Node3D
var cart_node: Node3D
var name_label: Label3D
var body: StaticBody3D
var cart_size := Vector3.ONE
var man_height := 1.7
var name_lift := 0.5

var _shape: CollisionShape3D


## `look` is animals.seller.look.
func setup(look: Dictionary, name_ko: String) -> void:
	name = "Seller"
	man_height = float(look["man_height"])
	name_lift = float(look["name_lift"])
	man_node = Node3D.new()
	man_node.name = "Man"
	add_child(man_node)
	var capsule := CapsuleMesh.new()
	capsule.radius = float(look["man_radius"])
	capsule.height = man_height
	var man_body := Traveler.gray_mesh(capsule, _color(look["man_color"]))
	man_body.position.y = man_height / 2.0
	man_node.add_child(man_body)
	name_label = Label3D.new()
	name_label.name = "Name"
	name_label.text = name_ko
	name_label.font = FONT
	name_label.font_size = int(look["name_font_size"])
	name_label.pixel_size = float(look["name_pixel_size"])
	name_label.outline_size = int(look["name_outline_size"])
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.shaded = false
	name_label.no_depth_test = true
	name_label.position = Vector3(0.0, man_height + name_lift, 0.0)
	man_node.add_child(name_label)

	cart_size = Vector3(float(look["cart_size"][0]), float(look["cart_size"][1]), float(look["cart_size"][2]))
	var lift := float(look["cart_lift"])
	cart_node = Node3D.new()
	cart_node.name = "Cart"
	add_child(cart_node)
	var box := BoxMesh.new()
	box.size = cart_size
	var bed := Traveler.gray_mesh(box, _color(look["cart_color"]))
	bed.position.y = lift + cart_size.y / 2.0
	cart_node.add_child(bed)
	var wheel_radius := float(look["wheel_radius"])
	for side in [-1.0, 1.0]:
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = wheel_radius
		cylinder.bottom_radius = wheel_radius
		cylinder.height = float(look["wheel_width"])
		var wheel := Traveler.gray_mesh(cylinder, _color(look["wheel_color"]))
		wheel.rotation.z = PI / 2.0  # the axle runs along x
		wheel.position = Vector3(side * (cart_size.x / 2.0 + float(look["wheel_width"]) / 2.0), wheel_radius, 0.0)
		cart_node.add_child(wheel)
	body = StaticBody3D.new()
	body.name = "CartBody"
	cart_node.add_child(body)
	_shape = CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(cart_size.x + 2.0 * float(look["wheel_width"]), lift + cart_size.y, cart_size.z)
	_shape.shape = solid
	_shape.position.y = solid.size.y / 2.0
	_shape.disabled = true
	body.add_child(_shape)


## The cart and the man at ground points (world positions); the cart turns toward `heading`
## (over x, z) only while it is being pulled.
func place(cart_at: Vector3, man_at: Vector3, heading: Vector2) -> void:
	cart_node.global_position = cart_at
	man_node.global_position = man_at
	if not heading.is_zero_approx():
		man_node.rotation.y = atan2(-heading.x, -heading.y)


## The cart blocks walking once it is solid.
func set_solid(on: bool) -> void:
	if _shape.disabled == on:
		_shape.disabled = not on


func is_solid() -> bool:
	return not _shape.disabled


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
