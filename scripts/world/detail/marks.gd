extends RefCounted
## Flat traces on walls and on the ground: soot, rain, chalk, spilt water. They are laid on as decals,
## which follow the uneven walls. OpenGL shows decals not at all; nothing in the story depends on them.

const DETAIL := "res://assets/textures/detail/"


## On a wall: `front` looks straight at it (x across, y up, z out of the wall), `at` is the middle of the
## picture on it, `size` its width and height.
static func on_wall(parent: Node3D, picture: String, front: Transform3D, at: Vector2, size: Vector2, strength := 1.0, tint := Color.WHITE, turn_deg := 0.0) -> Decal:
	# A decal throws its picture along its own -y; its x is across and its z down the picture.
	var basis := front.basis * Basis(Vector3.BACK, deg_to_rad(turn_deg)) * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	return _lay(parent, picture, Transform3D(basis, front * Vector3(at.x, at.y, 0.0)), Vector3(size.x, 0.34, size.y), strength, tint)


## On the ground, `size` wide and long, turned by `turn_deg`.
static func on_ground(parent: Node3D, picture: String, at: Vector3, size: Vector2, turn_deg := 0.0, strength := 1.0, tint := Color.WHITE) -> Decal:
	return _lay(parent, picture, Transform3D(Basis(Vector3.UP, deg_to_rad(turn_deg)), at), Vector3(size.x, 0.22, size.y), strength, tint)


static func _lay(parent: Node3D, picture: String, where: Transform3D, size: Vector3, strength: float, tint: Color) -> Decal:
	var mark := Decal.new()
	mark.texture_albedo = load(DETAIL + picture + ".webp")
	mark.size = size
	mark.albedo_mix = strength
	mark.modulate = tint
	mark.upper_fade = 0.3
	mark.lower_fade = 0.3
	mark.normal_fade = 0.35
	mark.distance_fade_enabled = true
	mark.distance_fade_begin = 26.0
	mark.distance_fade_length = 6.0
	mark.transform = where
	parent.add_child(mark)
	return mark
