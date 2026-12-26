extends RefCounted
## Collision for the world, in plain boxes, and the layers it is sorted into.

enum Layer {
	WORLD = 1,  ## Walls, floors and furniture: stop feet and block the view.
	CLOTH = 2,  ## Hanging cloth: hides a child, stops nobody.
	EDGE = 4,  ## Unseen limits: stop feet only.
	PEOPLE = 8,  ## Standing people: stop feet only.
}
## What the child bumps into, and what blocks an adult's view of the child.
const WALKER := Layer.WORLD | Layer.EDGE | Layer.PEOPLE
const SIGHT := Layer.WORLD | Layer.CLOTH


static func box(parent: Node3D, middle: Vector3, size: Vector3, turn := 0.0, layer := Layer.WORLD) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return _body(parent, shape, Transform3D(Basis(Vector3.UP, turn), middle), layer)


static func post(parent: Node3D, foot: Vector3, radius: float, tall: float, layer := Layer.WORLD) -> StaticBody3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	return _body(parent, shape, Transform3D(Basis.IDENTITY, foot + Vector3(0, tall * 0.5, 0)), layer)


static func _body(parent: Node3D, shape: Shape3D, at: Transform3D, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.transform = at
	var part := CollisionShape3D.new()
	part.shape = shape
	body.add_child(part)
	parent.add_child(body)
	return body


## Keep the occluder inside the masonry. This is for closed houses only.
## Doors the child can walk through need separate slabs on either side.
static func screen(parent: Node3D, centre: Vector3, extent: Vector3, yaw := 0.0) -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var box := BoxOccluder3D.new()
	box.size = extent
	var screen_mesh := OccluderInstance3D.new()
	screen_mesh.occluder = box
	screen_mesh.position = centre
	screen_mesh.rotation.y = yaw
	parent.add_child(screen_mesh)


static func house_screen(house: Node3D, size: Vector3) -> void:
	screen(house, Vector3.UP * size.y * 0.5, size - Vector3(0.65, 0.36, 0.65))
