extends RefCounted
## Joins what never moves into a few large pieces, one for each material and each part of the town.
## OpenGL, and with it every browser, is slow at drawing many small pieces, all the more as the sun
## and the lamps have them drawn again and again for their shadows.

const Settings := preload("res://scripts/core/settings.gd")

## What there is much of is joined by squares of this size, so that what is out of view can still be
## left out. Fewer triangles than this are drawn sooner than looked at.
const SQUARE := 26.0
const MUCH := 15000
## What stands beyond the lane throws its shadow with these alone.
const BULK: Array[String] = ["wall", "radio_wall", "parapet", "earth"]
## Shadows nobody would miss: those of the ground itself, and of what lies close against a wall.
const FLAT: Array[String] = ["street", "lane_floor", "courtyard_floor"]
const CLOSE: Array[String] = ["band"]
## What still throws a shadow by lamplight, if it stands so near to a lamp.
const BY_LAMP: Array[String] = ["wall", "radio_wall", "parapet", "earth", "timber", "brickwork"]
const LAMPLIGHT := 7.5


static func wanted() -> bool:
	return Settings.on_opengl()


## Everything that a part of the world keeps at hand, because it swings, is carried, lit or put away.
static func held_by(keeper: Object) -> Array[Node3D]:
	var held: Array[Node3D] = []
	for p in keeper.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["type"] == TYPE_OBJECT and keeper.get(p["name"]) is Node3D:
			held.append(keeper.get(p["name"]))
	return held


## Joins what stands in `parts`, except for what is `apart`, and puts it into `home`. All of them have
## to lie at the origin. In the part called `beyond`, only the bulk of the houses throws shadows.
## Returns how many pieces have become how many.
static func join(home: Node3D, parts: Array, apart: Array[Node3D] = [], beyond := "", lamps: Array[Vector3] = []) -> Vector2i:
	var heaps := {}
	for part: Node3D in parts:
		_collect(part, Transform3D.IDENTITY, apart, part.name == beyond, lamps, heaps)
	var count := Vector2i.ZERO
	for key: Array in heaps:
		for heap: Array in _by_squares(heaps[key]):
			count += Vector2i(heap.size(), 1)
			var joined := MeshInstance3D.new()
			joined.name = "Joined"
			joined.mesh = _one(heap)
			joined.material_override = key[0]
			joined.cast_shadow = key[1]
			joined.layers = key[2]
			home.add_child(joined, true)
			for piece: Array in heap:
				(piece[0] as Node).free()
	return count


static func _by_squares(heap: Array) -> Array:
	var triangles := 0
	for piece: Array in heap:
		triangles += (piece[0].mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	if triangles < MUCH:
		return [heap]
	var squares := {}
	for piece: Array in heap:
		var middle: Vector3 = piece[1] * (piece[0].mesh as ArrayMesh).get_aabb().get_center()
		var square := Vector2i(floori(middle.x / SQUARE), floori(middle.z / SQUARE))
		if not squares.has(square):
			squares[square] = []
		squares[square].append(piece)
	return squares.values()


static func _collect(n: Node3D, at: Transform3D, apart: Array[Node3D], beyond: bool, lamps: Array[Vector3], heaps: Dictionary) -> void:
	for child in n.get_children():
		if not child is Node3D or child in apart or not (child as Node3D).visible:
			continue
		var here := at * (child as Node3D).transform
		if child.get_child_count() > 0:
			_collect(child, here, apart, beyond, lamps, heaps)
		elif child is MeshInstance3D and child.mesh is ArrayMesh and child.mesh.get_surface_count() == 1 and child.material_override != null:
			var throws: int = child.cast_shadow
			var stuff := String(child.name)
			if stuff in CLOSE or String(n.name) in FLAT or (beyond and not stuff in BULK):
				throws = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var room: AABB = here * (child.mesh as ArrayMesh).get_aabb()
			var lit := stuff in BY_LAMP and lamps.any(func(lamp: Vector3) -> bool: return lamp.distance_to(lamp.clamp(room.position, room.end)) < LAMPLIGHT)
			var key := [child.material_override, throws, 1 if lit else Settings.TRIFLES]
			if not heaps.has(key):
				heaps[key] = []
			heaps[key].append([child, here])


static func _one(heap: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	# Finely fitted pieces waver as a whole, by the place where each of them stands (wander.gdshaderinc).
	var stood := PackedFloat32Array()
	for piece: Array in heap:
		var mesh: ArrayMesh = (piece[0] as MeshInstance3D).mesh
		var at: Transform3D = piece[1]
		tool.append_from(mesh, 0, at)
		var place := PackedFloat32Array([at.origin.x, at.origin.y, at.origin.z])
		var wanted_size := mesh.surface_get_array_len(0) * 3
		while place.size() < wanted_size:
			place.append_array(place)
		place.resize(wanted_size)
		stood.append_array(place)
	var arrays := tool.commit_to_arrays()
	arrays[Mesh.ARRAY_CUSTOM0] = stood
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out
