extends RefCounted
## Shapes hand-made pieces (soft-edged walls, poles, pots, planks, cloth) and merges them into one
## mesh per material, so a whole house costs only a few draw calls. Lengths and texture
## coordinates are in metres.

## Sides of a box, for `holes` and `skip`.
enum {FRONT, BACK, RIGHT, LEFT, TOP, BOTTOM}

# [outward, across, up] for each side, as seen from outside.
const SIDES: Array = [
	[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
	[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
]


class Bag:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


var rng := RandomNumberGenerator.new()
## Pieces made while this is on keep their exact shape and are only moved as a whole by the
## wandering in wander.gdshaderinc. For finely fitted things such as the radio.
var stiff := false
## Fewer corners, for what is only seen from far away.
var coarse := false

var _bags: Dictionary = {}


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value


func _bag(material: String) -> Bag:
	if not _bags.has(material):
		_bags[material] = Bag.new()
	return _bags[material]


## Evenly tones a piece up or down a little, so no two planks match.
func vary(amount: float, base: Color = Color.WHITE) -> Color:
	var k := 1.0 + rng.randf_range(-amount, amount)
	return Color(base.r * k, base.g * k, base.b * k)


## One mesh per material name.
func meshes() -> Dictionary:
	var made := {}
	for material: String in _bags:
		var bag: Bag = _bags[material]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = bag.points
		arrays[Mesh.ARRAY_NORMAL] = bag.normals
		arrays[Mesh.ARRAY_TANGENT] = bag.tangents
		arrays[Mesh.ARRAY_TEX_UV] = bag.uvs
		arrays[Mesh.ARRAY_COLOR] = bag.colors
		arrays[Mesh.ARRAY_INDEX] = bag.indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made[material] = mesh
	return made


## A box with rounded edges. Options:
##   edge: radius of the rounding; cell: spacing of the grid, for pieces that should waver;
##   grain: Vector3 axis the texture's u runs along (timber); shift: moves the texture;
##   holes: {side: [Rect2]} openings cut out of a side, measured from its centre;
##   skip: sides left out; color: tint.
## Returns the grid of each side with holes, for reveal(): {side: [lines across, lines up]}.
func soft_box(material: String, at: Transform3D, size: Vector3, options: Dictionary = {}) -> Dictionary:
	var edge: float = options.get("edge", 0.01)
	if coarse and edge < 0.03:
		edge = 0.0
	var cell: float = options.get("cell", INF) * (2.2 if coarse else 1.0)
	var grain: Vector3 = options.get("grain", Vector3.ZERO)
	var shift: Vector2 = options.get("shift", Vector2.ZERO)
	var color: Color = options.get("color", Color.WHITE)
	var holes: Dictionary = options.get("holes", {})
	var skip: Array = options.get("skip", [])
	var half := size * 0.5
	var inner := (half - Vector3.ONE * edge).max(Vector3.ZERO)
	var bag := _bag(material)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var base := bag.points.size()
	var grids := {}
	for side in SIDES.size():
		if side in skip:
			continue
		var out: Vector3 = SIDES[side][0]
		var across: Vector3 = SIDES[side][1]
		var up: Vector3 = SIDES[side][2]
		var cut: Array = holes.get(side, [])
		var xs := _lines(absf(half.dot(across)), edge, cell, cut, 0)
		var ys := _lines(absf(half.dot(up)), edge, cell, cut, 1)
		if not cut.is_empty():
			grids[side] = [xs, ys]
		# The texture's u axis: along the grain if this side shows it, else straight across.
		var u_axis := across
		if grain != Vector3.ZERO and absf(grain.dot(out)) < 0.5:
			u_axis = grain
		var v_axis := out.cross(u_axis)
		var centre := out * absf(half.dot(out))
		var first := base + points.size()
		for y in ys:
			for x in xs:
				var p := centre + across * x + up * y
				var n := out
				if edge > 0.0:
					var q := p.clamp(-inner, inner)
					n = (p - q).normalized()
					p = q + n * edge
				var world := at * p
				points.append(world)
				normals.append(at.basis * n)
				var t := at.basis * u_axis
				tangents.append_array([t.x, t.y, t.z, 1.0])
				if grain == Vector3.ZERO and absf(up.y) > 0.5:
					# Walls: v is the real height, so courses of brick line up between walls.
					uvs.append(Vector2(x + side * 1.7, -world.y) + shift)
				else:
					uvs.append(Vector2(p.dot(u_axis), -p.dot(v_axis)) + shift)
				colors.append(color)
		var row := xs.size()
		for j in ys.size() - 1:
			for i in row - 1:
				if not cut.is_empty():
					var middle := Vector2(xs[i] + xs[i + 1], ys[j] + ys[j + 1]) * 0.5
					if cut.any(func(r: Rect2) -> bool: return r.has_point(middle)):
						continue
				var a := first + j * row + i
				indices.append_array([a, a + row, a + row + 1, a, a + row + 1, a + 1])
	_append(bag, points, normals, tangents, uvs, colors, indices)
	return grids


## Grid lines across one side: close together where the edge turns, and one at every opening.
func _lines(half: float, edge: float, cell: float, cut: Array, axis: int) -> PackedFloat32Array:
	var lines := PackedFloat32Array([-half, half])
	if edge > 0.0:
		lines.append_array([-half + edge, half - edge])
		if edge > 0.03 and not coarse:
			lines.append_array([-half + edge * 0.5, half - edge * 0.5])
	var span := (half - edge) * 2.0
	if cell < span:
		var steps := int(ceil(span / cell))
		for i in range(1, steps):
			lines.append(-half + edge + span * i / steps)
	for r: Rect2 in cut:
		lines.append_array([r.position[axis], r.end[axis]])
	lines.sort()
	var kept := PackedFloat32Array([lines[0]])
	for i in range(1, lines.size()):
		if lines[i] - kept[kept.size() - 1] > 0.0005:
			kept.append(lines[i])
	return kept


## The inside faces of an opening, `depth` into the wall, closed at the back if `back` is a material.
## They start a finger's width outside the opening, so no daylight shows through the join. `grid` is
## what soft_box returned for that side: divided like the wall around it, the lining bends with it.
func reveal(material: String, at: Transform3D, r: Rect2, depth: float, back: String = "", grid: Array = []) -> void:
	r = r.grow(0.014)
	var into := Vector3(0, 0, -depth)
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var from: Vector2 = corners[i]
		var to: Vector2 = corners[(i + 1) % 4]
		var axis := i % 2
		var stops: Array[float] = [0.0, 1.0]
		if not grid.is_empty():
			for line: float in grid[axis]:
				var u := inverse_lerp(from[axis], to[axis], line)
				if u > 0.02 and u < 0.98:
					stops.append(u)
		stops.sort()
		for k in stops.size() - 1:
			var a := from.lerp(to, stops[k])
			var b := from.lerp(to, stops[k + 1])
			var p := Vector3(a.x, a.y, -0.004)
			var q := Vector3(b.x, b.y, -0.004)
			quad(material, at, [p, q, q + into, p + into])
	if back != "":
		quad(back, at, corners.map(func(c: Vector2) -> Vector3: return Vector3(c.x, c.y, -0.004) + into))


## Four corners, counter-clockwise as seen from the front.
func quad(material: String, at: Transform3D, p: Array, color: Color = Color.WHITE) -> void:
	var across := ((p[1] as Vector3) - (p[0] as Vector3)).normalized()
	var n := across.cross((p[3] as Vector3) - (p[0] as Vector3)).normalized()
	var v_axis := n.cross(across)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var t := at.basis * across
	for corner: Vector3 in p:
		points.append(at * corner)
		normals.append(at.basis * n)
		tangents.append_array([t.x, t.y, t.z, 1.0])
		uvs.append(Vector2(corner.dot(across), -corner.dot(v_axis)))
		colors.append(color)
	var bag := _bag(material)
	var b := bag.points.size()
	_append(bag, points, normals, tangents, uvs, colors, PackedInt32Array([b, b + 3, b + 2, b, b + 2, b + 1]))


## A round pole through `path`, `radii` thick at each point, with closed ends.
func pole(material: String, path: Array, radii: Array, sides: int = 8, color: Color = Color.WHITE) -> void:
	if coarse:
		sides = maxi(5, sides / 2)
	var bag := _bag(material)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var base := bag.points.size()
	var shift := Vector2(rng.randf() * 3.0, rng.randf())
	var forward := ((path[1] as Vector3) - (path[0] as Vector3)).normalized()
	var side := forward.cross(Vector3.UP if absf(forward.y) < 0.9 else Vector3.RIGHT).normalized()
	var along := 0.0
	var last := path.size() - 1
	for k in path.size():
		if k > 0:
			along += (path[k] as Vector3).distance_to(path[k - 1])
		var ahead := ((path[mini(k + 1, last)] as Vector3) - (path[maxi(k - 1, 0)] as Vector3)).normalized()
		side = (side - ahead * side.dot(ahead)).normalized()
		var other := ahead.cross(side)
		for i in sides + 1:
			var turn := TAU * i / sides
			var n := side * cos(turn) + other * sin(turn)
			points.append((path[k] as Vector3) + n * float(radii[k]))
			normals.append(n)
			tangents.append_array([ahead.x, ahead.y, ahead.z, 1.0])
			uvs.append(shift + Vector2(along, turn * float(radii[k])))
			colors.append(color)
	var row := sides + 1
	for k in last:
		for i in sides:
			var a := base + k * row + i
			indices.append_array([a, a + row, a + row + 1, a, a + row + 1, a + 1])
	for end in 2:
		var k := 0 if end == 0 else last
		var next: Vector3 = path[1] if end == 0 else path[last - 1]
		var n := ((path[k] as Vector3) - next).normalized()
		var hub := base + points.size()
		for i in sides + 1:
			points.append(points[k * row + i])
			normals.append(n)
			tangents.append_array([side.x, side.y, side.z, 1.0])
			var turn := TAU * i / sides
			uvs.append(shift + Vector2(cos(turn), sin(turn)) * float(radii[k]) * 0.6)
			colors.append(color * 1.12)
		for i in range(1, sides - 1):
			if end == 0:
				indices.append_array([hub, hub + i, hub + i + 1])
			else:
				indices.append_array([hub, hub + i + 1, hub + i])
	_append(bag, points, normals, tangents, uvs, colors, indices)


## A turned shape such as a pot: `outline` runs from foot to rim and back inside. Each [radius, height] row may include a vertex colour.
func turned(material: String, at: Transform3D, outline: Array, sides: int = 24, color: Color = Color.WHITE) -> void:
	var bag := _bag(material)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var base := bag.points.size()
	var shift := Vector2(rng.randf(), rng.randf())
	var along := 0.0
	var last := outline.size() - 1
	for k in outline.size():
		var p := Vector2(outline[k][0], outline[k][1])
		var row_color: Color = outline[k][2] if outline[k].size() > 2 else color
		if k > 0:
			along += p.distance_to(Vector2(outline[k - 1][0], outline[k - 1][1]))
		var before: Array = outline[maxi(k - 1, 0)]
		var after: Array = outline[mini(k + 1, last)]
		var slope := Vector2(float(after[0]) - float(before[0]), float(after[1]) - float(before[1])).normalized()
		for i in sides + 1:
			var turn := TAU * i / sides
			var out := Vector3(cos(turn), 0.0, sin(turn))
			points.append(at * (out * p.x + Vector3(0, p.y, 0)))
			normals.append((at.basis * (out * slope.y - Vector3(0, slope.x, 0))).normalized())
			var t := at.basis * Vector3(sin(turn), 0, -cos(turn))
			tangents.append_array([t.x, t.y, t.z, 1.0])
			uvs.append(shift + Vector2(-float(i) / sides * 1.5, -along))
			colors.append(row_color)
	var row := sides + 1
	for k in last:
		for i in sides:
			var a := base + k * row + i
			indices.append_array([a, a + 1, a + row + 1, a, a + row + 1, a + row])
	_append(bag, points, normals, tangents, uvs, colors, indices)


## A sheet through a grid of points (rows of equal length), seen from both sides if `thick` > 0.
func sheet(material: String, rows: Array, color: Color = Color.WHITE, thick: float = 0.0) -> void:
	var bag := _bag(material)
	for layer in (2 if thick > 0.0 else 1):
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var tangents := PackedFloat32Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var base := bag.points.size()
		var height := rows.size()
		var width := (rows[0] as Array).size()
		var down := 0.0
		for j in height:
			var line: Array = rows[j]
			var over := 0.0
			if j > 0:
				down += (line[width / 2] as Vector3).distance_to(rows[j - 1][width / 2])
			for i in width:
				if i > 0:
					over += (line[i] as Vector3).distance_to(line[i - 1])
				var du := (line[mini(i + 1, width - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)
				var dv := (rows[mini(j + 1, height - 1)][i] as Vector3) - (rows[maxi(j - 1, 0)][i] as Vector3)
				var n := dv.cross(du).normalized() * (1.0 if layer == 0 else -1.0)
				points.append((line[i] as Vector3) + (n * thick if layer == 1 else Vector3.ZERO))
				normals.append(n)
				var t := du.normalized()
				tangents.append_array([t.x, t.y, t.z, 1.0 if layer == 0 else -1.0])
				uvs.append(Vector2(over, down))
				colors.append(color)
		for j in height - 1:
			for i in width - 1:
				var a := base + j * width + i
				if layer == 0:
					indices.append_array([a, a + 1, a + width + 1, a, a + width + 1, a + width])
				else:
					indices.append_array([a, a + width + 1, a + 1, a, a + width, a + width + 1])
		_append(bag, points, normals, tangents, uvs, colors, indices)


func _append(bag: Bag, points: PackedVector3Array, normals: PackedVector3Array, tangents: PackedFloat32Array,
		uvs: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	bag.points.append_array(points)
	bag.normals.append_array(normals)
	bag.tangents.append_array(tangents)
	bag.uvs.append_array(uvs)
	if stiff:
		for i in colors.size():
			colors[i].a = 0.0
	bag.colors.append_array(colors)
	bag.indices.append_array(indices)
