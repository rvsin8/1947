extends RefCounted
## The ground of the lanes as one single surface, so that no two sheets of earth cut through each other:
## banked up along the walls, trodden down along the middle, with an open brick drain, wet where water
## is spilt, and rutted by wheels past the last houses. Also the street around it, with a hole where
## this ground lies, and the swept floor of the courtyard.

const Looks := preload("res://scripts/world/detail/looks.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")

const LEVEL := -0.10
const STREET := -0.12
## The ground reaches this far under the walls.
const UNDER := 0.24

# The lanes between the faces of their walls: [west, north, east, south].
const LANES: Array = [
	[-7.90, -14.10, -4.94, 9.90],
	[-7.90, -14.10, 7.70, -10.34],
	[-10.98, -3.38, -7.80, 0.38],
	[-3.05, -21.0, -0.50, -14.0],
	[-4.48, -24.60, -0.50, -19.20],
	[-4.48, -24.60, 17.2, -20.75],
]
## The open ground: its edges dive under the street around it.
const OPEN: Array = [16.5, -34.0, 31.0, -6.5]
const OPEN_FROM := 16.6
## The drain, going down the first stretch and round the bend: x of the one part, z of the other.
const DRAIN_X := -5.40
const DRAIN_Z := -10.55
const DRAIN_HALF := 0.105
const DRAIN_DEEP := 0.085
# Where most feet go.
const PATHS: Array = [
	[Vector2(-6.7, 9.0), Vector2(-6.55, 2.5), Vector2(-6.6, -8.8), Vector2(-5.9, -11.6), Vector2(-3.0, -12.4), Vector2(3.0, -12.2), Vector2(7.2, -12.2)],
	[Vector2(-5.2, 3.0), Vector2(-7.6, 4.4)],
	[Vector2(-6.6, -0.8), Vector2(-8.9, -0.6)],
	[Vector2(-1.8, -12.4), Vector2(-1.8, -20.6), Vector2(-0.2, -22.6), Vector2(8.0, -22.8), Vector2(17.0, -21.6)],
]
# Water that people spill: [x, z, how far, how wet].
const WET: Array = [
	[-7.45, -4.6, 0.55, 0.55], [-10.7, -0.05, 0.4, 0.45], [-5.65, -7.2, 0.55, 0.5], [5.9, -10.75, 0.5, 0.45], [5.0, -13.9, 0.5, 0.5],
	[-3.95, -23.6, 0.75, 0.75], [-3.95, -21.9, 0.75, 0.75], [0.3, -24.1, 0.8, 0.8], [3.6, -24.05, 0.75, 0.7], [6.6, -21.35, 0.8, 0.8], [11.6, -24.0, 0.7, 0.7],
	[-2.1, -18.9, 0.6, 0.65], [5.1, -23.3, 0.8, 0.70], [1.9, -21.7, 0.55, 0.62], [14.4, -21.3, 0.5, 0.5],
	[-6.3, -11.2, 0.75, 0.56], [2.6, -11.1, 0.7, 0.5],
]
# Where straw and litter gather: [x, z, how far, how much].
const STRAW: Array = [
	[-9.6, -1.5, 1.6, 0.9], [22.4, -21.6, 2.6, 1.0], [23.6, -14.6, 2.6, 1.0], [6.9, -10.8, 0.9, 0.8], [6.9, -13.8, 0.9, 0.8], [-5.4, 6.4, 0.8, 0.9], [9.8, -24.2, 0.9, 0.9],
	[21.0, -18.4, 2.4, 0.7],
]


## Lays the lanes' ground into `parent`.
static func lanes(parent: Node3D) -> void:
	var xs := _lines(-11.3, OPEN[2], [[DRAIN_X, 0.0]], OPEN_FROM)
	var zs := _lines(OPEN[1], 10.2, [[DRAIN_Z, 0.0]], INF)
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var at := {}
	var wide := xs.size()
	for j in zs.size() - 1:
		for i in wide - 1:
			if not _is_ground(Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)):
				continue
			var corner := PackedInt32Array()
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var key := k.y * wide + k.x
				if not at.has(key):
					at[key] = points.size()
					var p := Vector2(xs[k.x], zs[k.y])
					points.append(Vector3(p.x, height(p), p.y))
					colors.append(_state(p))
				corner.append(at[key])
			indices.append_array([corner[0], corner[1], corner[2], corner[0], corner[2], corner[3]])
	_sheet(parent, "lane_floor", points, colors, indices, "trodden")
	_drain(parent)


## A swept floor `size` large round `middle`; `wet` as in WET, but from the middle.
static func floor_of(parent: Node3D, middle: Vector3, size: Vector2, wet: Array, kind := "swept") -> Node3D:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var nx := roundi(size.x / 0.19)
	var nz := roundi(size.y / 0.19)
	for j in nz + 1:
		for i in nx + 1:
			var p := Vector2(float(i) / nx - 0.5, float(j) / nz - 0.5) * size
			var to_wall := minf(size.x * 0.5 - absf(p.x), size.y * 0.5 - absf(p.y))
			var y := 0.075 * pow(1.0 - clampf(to_wall / 0.55, 0.0, 1.0), 2.0)
			y += 0.016 * sin(p.x * 1.7 + 0.6) * cos(p.y * 1.3 - 0.4) + 0.008 * sin(p.x * 3.9 + p.y * 2.7)
			points.append(Vector3(p.x, y, p.y))
			var r := 0.0
			for w: Array in wet:
				r = maxf(r, float(w[3]) * exp(-pow(p.distance_to(Vector2(w[0], w[1])) / float(w[2]), 2.0)))
			colors.append(Color(r, smoothstep(0.3, 1.4, to_wall), 0.85 * (1.0 - smoothstep(0.1, 0.8, to_wall)), 1.0))
			if i < nx and j < nz:
				var a := j * (nx + 1) + i
				indices.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])
	var floor_piece := _sheet(parent, "courtyard_floor", points, colors, indices, kind)
	floor_piece.position = middle
	return floor_piece


## Any other stretch of ground. `at` says for a point on the plan [how high it lies, its state as in
## _state()].
static func stretch(parent: Node3D, title: String, edges: Rect2, step: float, at: Callable, kind := "open_ground") -> Node3D:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var nx := ceili(edges.size.x / step)
	var nz := ceili(edges.size.y / step)
	for j in nz + 1:
		for i in nx + 1:
			var p := edges.position + edges.size * Vector2(float(i) / nx, float(j) / nz)
			var here: Array = at.call(p)
			points.append(Vector3(p.x, here[0], p.y))
			colors.append(here[1])
			if i < nx and j < nz:
				var a := j * (nx + 1) + i
				indices.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])
	return _sheet(parent, title, points, colors, indices, kind)


## The street as far as the haze, left open where the lanes' own ground lies.
static func street(parent: Node3D) -> void:
	var holes: Array[Rect2] = []
	for lane: Array in LANES:
		holes.append(_rect(lane).grow(UNDER - 0.10))
	holes.append(_rect(OPEN).grow(-1.1))
	var xs := PackedFloat32Array([-150.0, -40.0, 40.0, 150.0])
	var zs := PackedFloat32Array([-150.0, -40.0, 40.0, 150.0])
	for hole in holes:
		xs.append_array([hole.position.x, hole.end.x])
		zs.append_array([hole.position.y, hole.end.y])
	xs.sort()
	zs.sort()
	var kit := Craft.new(1)
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var cell := Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j])
			if cell.size.x < 0.001 or cell.size.y < 0.001 or holes.any(func(h: Rect2) -> bool: return h.has_point(cell.get_center())):
				continue
			kit.quad("earth", Transform3D.IDENTITY, [Vector3(cell.position.x, STREET, cell.end.y), Vector3(cell.end.x, STREET, cell.end.y),
					Vector3(cell.end.x, STREET, cell.position.y), Vector3(cell.position.x, STREET, cell.position.y)])
	kit.hang(parent, "street", 0.0, false)


static func height(p: Vector2) -> float:
	var y := LEVEL
	y += 0.012 * sin(p.x * 2.1 + p.y * 0.7) * cos(p.y * 1.1 - 2.0) + 0.007 * sin(p.x * 4.7 - p.y * 3.1)
	y -= 0.012 * _worn(p)
	var outside := smoothstep(OPEN_FROM, OPEN_FROM + 1.6, p.x)
	if outside < 1.0:
		y += 0.062 * pow(1.0 - clampf(_to_wall(p) / 0.42, 0.0, 1.0), 2.0) * (1.0 - outside)
	if outside > 0.0:
		y -= 0.045 * _rut(p) * outside
		var edge := minf(minf(float(OPEN[2]) - p.x, p.y - float(OPEN[1])), float(OPEN[3]) - p.y)
		y -= 0.16 * pow(1.0 - clampf(edge / 1.4, 0.0, 1.0), 2.0)
	y -= DRAIN_DEEP * (1.0 - smoothstep(DRAIN_HALF * 0.55, DRAIN_HALF * 1.25, _to_drain(p)))
	for w: Array in WET:
		y -= 0.022 * float(w[3]) * exp(-pow(p.distance_to(Vector2(w[0], w[1])) / (float(w[2]) * 0.8), 2.0))
	return y


## How far it is to the middle of the drain.
static func _to_drain(p: Vector2) -> float:
	var away := 9.0
	if p.y > DRAIN_Z and p.y < 10.3:
		away = absf(p.x - DRAIN_X)
	if p.x > DRAIN_X and p.x < 8.0:
		away = minf(away, absf(p.y - DRAIN_Z))
	return minf(away, p.distance_to(Vector2(DRAIN_X, DRAIN_Z)))


static func _state(p: Vector2) -> Color:
	var wet := 0.42 * exp(-pow(_to_drain(p) / 0.26, 2.0))
	for w: Array in WET:
		wet = maxf(wet, float(w[3]) * exp(-pow(p.distance_to(Vector2(w[0], w[1])) / float(w[2]), 2.0)))
	var litter := 0.75 * (1.0 - smoothstep(0.05, 0.75, _to_wall(p))) if p.x < OPEN_FROM else 0.28
	for s: Array in STRAW:
		litter = maxf(litter, float(s[3]) * exp(-pow(p.distance_to(Vector2(s[0], s[1])) / float(s[2]), 2.0)))
	return Color(wet, _worn(p), litter, 1.0)


static func _worn(p: Vector2) -> float:
	var away := INF
	for path: Array in PATHS:
		for i in path.size() - 1:
			away = minf(away, p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])))
	var worn := exp(-pow(away / 0.85, 2.0))
	return maxf(worn, _rut(p) * 0.8) if p.x > OPEN_FROM else worn


## Two pairs of ruts that carts have left on the open ground.
static func _rut(p: Vector2) -> float:
	var deep := 0.0
	for track: Array in [[20.6, 1.7, 0.13], [25.9, -1.2, 0.10]]:
		var middle: float = float(track[0]) + float(track[1]) * sin((p.y + 20.0) * float(track[2]))
		deep = maxf(deep, exp(-pow((absf(p.x - middle) - 0.80) / 0.11, 2.0)))
	return deep


static func _rect(edges: Array) -> Rect2:
	return Rect2(edges[0], edges[1], float(edges[2]) - float(edges[0]), float(edges[3]) - float(edges[1]))


static func _is_ground(p: Vector2) -> bool:
	if _rect(OPEN).has_point(p):
		return true
	return LANES.any(func(lane: Array) -> bool: return _rect(lane).grow(UNDER).has_point(p))


## How far it is to the nearest wall; below 0 under it.
static func _to_wall(p: Vector2) -> float:
	var most := -UNDER
	for lane: Array in LANES:
		most = maxf(most, minf(minf(p.x - float(lane[0]), float(lane[2]) - p.x), minf(p.y - float(lane[1]), float(lane[3]) - p.y)))
	return most


## Grid lines a hand's width apart, closer by the drain, wider past `coarse_from`.
static func _lines(from: float, to: float, fine: Array, coarse_from: float) -> PackedFloat32Array:
	var lines := PackedFloat32Array()
	var x := from
	while x < to:
		lines.append(x)
		x += 0.20 if x < coarse_from else 0.30
	lines.append(to)
	for f: Array in fine:
		for by: float in [-0.20, -0.135, -0.10, -0.06, 0.0, 0.06, 0.10, 0.135, 0.20]:
			lines.append(float(f[0]) + by)
	lines.sort()
	var kept := PackedFloat32Array([lines[0]])
	for i in range(1, lines.size()):
		if lines[i] - kept[kept.size() - 1] > 0.018:
			kept.append(lines[i])
	return kept


static func _sheet(parent: Node3D, title: String, points: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array, kind: String) -> Node3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in range(0, indices.size(), 3):
		var n := (points[indices[i + 2]] - points[indices[i]]).cross(points[indices[i + 1]] - points[indices[i]])
		for k in 3:
			normals[indices[i + k]] += n
	var uvs := PackedVector2Array()
	var tangents := PackedFloat32Array()
	for i in points.size():
		normals[i] = normals[i].normalized()
		uvs.append(Vector2(points[i].x, points[i].z))
		tangents.append_array([1.0, 0.0, 0.0, 1.0])
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var root := Node3D.new()
	root.name = title
	var part := MeshInstance3D.new()
	part.name = "ground"
	part.mesh = mesh
	part.material_override = Looks.of(kind)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	parent.add_child(root)
	return root


## Bricks along both edges of the drain, a slab across it before each door, and the water in it.
static func _drain(parent: Node3D) -> void:
	var kit := Craft.new(47)
	var runs: Array = [[Vector2(DRAIN_X, 9.75), Vector2(DRAIN_X, DRAIN_Z)], [Vector2(DRAIN_X, DRAIN_Z), Vector2(7.62, DRAIN_Z)]]
	for r in runs.size():
		var from: Vector2 = runs[r][0]
		var to: Vector2 = runs[r][1]
		var way := (to - from).normalized()
		var side := Vector2(-way.y, way.x)
		var turn := rad_to_deg(atan2(way.x, way.y))
		for s: float in [-1.0, 1.0]:
			var u := 0.0
			while u < from.distance_to(to):
				var long := kit.rng.randf_range(0.215, 0.245)
				var p := from + way * (u + long * 0.5) + side * s * (0.185 + kit.rng.randf_range(-0.008, 0.008))
				u += long + 0.008
				# At the bend the two edges must not cross the channel.
				if r == 0 and _to_drain(p) < 0.12 or r == 1 and _to_drain(p) < 0.12 or kit.rng.randf() < 0.07:
					continue
				var tone := kit.rng.randf_range(0.66, 0.98)
				kit.box("band", Vector3(p.x, LEVEL - 0.006 + kit.rng.randf_range(-0.012, 0.006), p.y), Vector3(0.108, 0.075, long),
						Color(tone, tone * 0.96, tone * 0.93), Vector3(kit.rng.randf_range(-3, 3), turn + kit.rng.randf_range(-4, 4), kit.rng.randf_range(-4, 4)), 0.012)
	# Stone slabs to step on.
	for slab: Array in [[DRAIN_X, 3.28, 0.0], [DRAIN_X, 2.72, 0.0], [DRAIN_X + 0.01, -7.2, 0.0], [4.0, DRAIN_Z, 90.0], [-1.5, DRAIN_Z, 90.0]]:
		kit.box("stone", Vector3(slab[0], LEVEL + 0.018, slab[1]), Vector3(0.58, 0.060, 0.50), Color(0.80, 0.78, 0.74),
				Vector3(kit.rng.randf_range(-1.5, 1.5), float(slab[2]) + kit.rng.randf_range(-5, 5), kit.rng.randf_range(-2, 2)), 0.018)
	kit.hang(parent, "drain")

	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for r in runs.size():
		var from: Vector2 = runs[r][0]
		var to: Vector2 = runs[r][1]
		var way := (to - from).normalized()
		var side := Vector2(-way.y, way.x) * 0.085
		var steps := ceili(from.distance_to(to) / 0.4)
		for i in steps + 1:
			var p := from.lerp(to, float(i) / steps)
			for s: float in [-1.0, 1.0]:
				points.append(Vector3(p.x + side.x * s, LEVEL - 0.066, p.y + side.y * s))
				colors.append(Color(1.0, 0.0, 0.0, 1.0))
			if i > 0:
				var a := points.size() - 4
				indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	_sheet(parent, "drain_water", points, colors, indices, "drain_water")
