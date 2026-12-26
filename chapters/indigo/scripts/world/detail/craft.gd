extends "res://scripts/core/mesh_kit.gd"
## The mesh kit for small things that stand all over the place: whatever is made while `here` is set
## is put there, and one kit holds everything of a whole part of the town. So a street full of things
## costs no more draw calls than there are materials in it.

const Looks := preload("res://scripts/world/detail/looks.gd")
const Settings := preload("res://scripts/core/settings.gd")

## The group of everything whose shadow the lightest picture can do without.
const SMALL := &"small_things"

## Where the next pieces are put.
var here := Transform3D.IDENTITY
## True for what was built with a ruler, and for what drives about: nothing in it wavers.
var steady := false


## Browsers and telephones, which draw with OpenGL, get the same things with fewer corners.
func _init(seed_value: int = 1) -> void:
	super(seed_value)
	coarse = Settings.on_opengl()


static func place(x: float, y: float, z: float, turn_deg := Vector3.ZERO, k := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(turn_deg * PI / 180.0).scaled(Vector3.ONE * k), Vector3(x, y, z))


## Runs `make` with everything it shapes put to `at`, seen from where the kit is now.
func set_at(at: Transform3D, make: Callable) -> void:
	var before := here
	here = before * at
	make.call()
	here = before


func _append(bag: Bag, points: PackedVector3Array, normals: PackedVector3Array, tangents: PackedFloat32Array,
		uvs: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	if here != Transform3D.IDENTITY:
		points = here * points
		var turn := here.basis.orthonormalized()
		for i in normals.size():
			normals[i] = turn * normals[i]
			var t := turn * Vector3(tangents[i * 4], tangents[i * 4 + 1], tangents[i * 4 + 2])
			tangents[i * 4] = t.x
			tangents[i * 4 + 1] = t.y
			tangents[i * 4 + 2] = t.z
	super(bag, points, normals, tangents, uvs, colors, indices)


## Hangs everything made so far into `parent`, one piece for each material. `far`: how far away it is
## still worth drawing, 0 for always.
func hang(parent: Node3D, title: String, far := 0.0, shadows := true) -> Node3D:
	var root := Node3D.new()
	root.name = title
	var made := meshes()
	for kind: String in made:
		var part := MeshInstance3D.new()
		part.name = kind
		part.mesh = made[kind]
		part.material_override = Looks.of(kind + "!" if steady else kind)
		# OpenGL is spared the shadows of small things by lamplight, as in gather.gd.
		if Settings.on_opengl():
			part.layers = Settings.TRIFLES
		if far > 0.0:
			part.visibility_range_end = far
			part.visibility_range_end_margin = far * 0.1
		if shadows:
			part.add_to_group(SMALL)
		else:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(part)
	parent.add_child(root)
	return root


# ---------------------------------------------------------------- shapes used in many places

func box(kind: String, at: Vector3, size: Vector3, color := Color.WHITE, turn_deg := Vector3.ZERO, edge := 0.004) -> void:
	soft_box(kind, place(at.x, at.y, at.z, turn_deg), size, {"edge": minf(edge, size[size.min_axis_index()] * 0.45), "color": color,
			"grain": [Vector3.RIGHT, Vector3.UP, Vector3.BACK][size.max_axis_index()], "shift": Vector2(rng.randf() * 2.0, rng.randf())})


func rod(kind: String, from: Vector3, to: Vector3, fat: float, color := Color.WHITE, sides := 6) -> void:
	pole(kind, [from, to], [fat, fat], sides, color)


## A thin rod bent along `path`.
func wire(kind: String, path: Array, fat: float, color := Color.WHITE, sides := 5) -> void:
	var thin := []
	thin.resize(path.size())
	thin.fill(fat)
	pole(kind, path, thin, sides, color)


## A ring round `middle`, lying across `axis`.
func ring(kind: String, middle: Vector3, axis: Vector3, radius: float, fat: float, color := Color.WHITE, steps := 24, sides := 6) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var path := []
	if coarse:
		steps = maxi(8, steps / 2)
	for i in steps + 1:
		var turn := TAU * i / steps
		path.append(middle + (u * cos(turn) + v * sin(turn)) * radius)
	wire(kind, path, fat, color, sides)


## A soft lump: a ball drawn out to `size`.
func lump(kind: String, at: Vector3, size: Vector3, color := Color.WHITE, sides := 10, rough := 0.0) -> void:
	var rows := []
	var phase := rng.randf() * TAU
	var levels := maxi(sides / 2, 4)
	for j in levels + 1:
		var v := PI * j / levels
		var row := []
		for i in sides + 1:
			var turn := -TAU * i / sides
			var k := 1.0 + rough * (sin(turn * 3.0 + phase) * 0.6 + sin(turn * 5.0 - phase + v * 3.0) * 0.4) * sin(v)
			row.append(at + Vector3(cos(turn) * sin(v) * size.x * k, cos(v) * size.y, sin(turn) * sin(v) * size.z * k) * 0.5)
		rows.append(row)
	sheet(kind, rows, color)


## A rope or wire hung between two points.
func slack(kind: String, from: Vector3, to: Vector3, drop: float, fat: float, color := Color.WHITE, steps := 14) -> void:
	var path := []
	for i in steps + 1:
		var u := float(i) / steps
		path.append(from.lerp(to, u) - Vector3(0, drop * 4.0 * u * (1.0 - u), 0))
	wire(kind, path, fat, color, 4)
