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


## A closed house or an uninterrupted segment of wall. Give the
## renderer a conservative inner box. Never use this for invisible
## limits, grilles, cloth, or an entire facade with an open door.
static func masonry(parent: Node3D, middle: Vector3, size: Vector3, turn := 0.0, layer := Layer.WORLD) -> StaticBody3D:
	var body := box(parent, middle, size, turn, layer)
	# The single-threaded Web export has no occlusion culler. Keep the
	# physical wall but never allocate the unsupported render proxy.
	if OS.has_feature("web") or layer != Layer.WORLD or size.x < 0.4 or size.y < 1.3 or size.z < 0.30:
		return body
	var cover := OccluderInstance3D.new()
	var interior := BoxOccluder3D.new()
	interior.size = size - Vector3(0.26,0.39,0.25)
	cover.occluder = interior
	body.add_child(cover)
	return body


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
