extends "res://scripts/world/detail/craft.gd"
## Builds the parts that a house front in the old city of Lahore is put together from: storeys with real
## openings in them, courses and copings of brick, shuttered windows under brick arches, timber bays
## (jharokha: a small one with a ribbed dome; bukharcha: a long box of shutters), balconies, reed blinds,
## shops with their plank shutters, and strips of sailcloth.
##
## Every part is made in front of its wall: x across, y up, z out of the wall, seen from the street.

const Fabric := preload("res://scripts/world/old_city/fabric.gd")

const TEAK := Color(0.165, 0.085, 0.040)  # The same as station_shapes.gd and the props.
const WALNUT := Color(0.092, 0.050, 0.028)
const TEAL := Color(0.050, 0.150, 0.145)
const BLUE := Color(0.050, 0.118, 0.200)
const GREEN := Color(0.072, 0.142, 0.070)
const OXBLOOD := Color(0.165, 0.038, 0.026)
const OCHRE_WOOD := Color(0.300, 0.165, 0.050)
const SHADE := Color(0.60, 0.46, 0.40)
const CLAY := Color(0.700, 0.630, 0.610)
const IRON := Color(0.42, 0.40, 0.40)


## Fronts of fronts.gd that have to stay to a hair where they were keep its way with colours; see _append().
var as_before := false


## A colour made darker by a factor also has its fourth number made smaller, and there the shaders keep how far
## a piece wavers with the walls around it (wander.gdshaderinc). Here everything wavers alike, so that no
## crack opens between a dark board and a pale one.
func _append(bag: Bag, points: PackedVector3Array, normals: PackedVector3Array, tangents: PackedFloat32Array,
		uvs: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	if not as_before:
		for i in colors.size():
			colors[i].a = 1.0
	super(bag, points, normals, tangents, uvs, colors, indices)


## Looks along `yaw` degrees: 0 to the south (+z), 90 to the east, 180 to the north, -90 to the west.
static func face(at: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)


## One piece for each material. Walls throw shadows in every picture; `fine` marks what the lightest
## picture may leave without one.
func hang(parent: Node3D, title: String, far := 0.0, shadows := true) -> Node3D:
	var root := Node3D.new()
	root.name = title
	if coarse:
		_fewer_kinds()
	var made := meshes()
	for kind: String in made:
		var part := MeshInstance3D.new()
		part.name = kind
		part.mesh = made[kind]
		part.material_override = Fabric.of(kind + "!" if steady else kind)
		# On OpenGL small things are spared the shadows of lamps, as in detail/craft.gd. Walls keep lamplight in.
		if Settings.on_opengl() and not kind.begins_with("lahori"):
			part.layers = Settings.TRIFLES
		if far > 0.0:
			part.visibility_range_end = far
			part.visibility_range_end_margin = far * 0.1
		if not shadows or kind in ["glass", "lattice", "clay_grille", "rope"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not (kind.begins_with("lahori") or kind in ["station", "earth", "sailcloth", "sail_stripe"]):
			part.add_to_group(SMALL)
		root.add_child(part)
	parent.add_child(root)
	return root


## A browser draws each material on its own. Small things made of something rare are given to a neighbour
## that looks nearly the same, with their colours set right for it.
func _fewer_kinds() -> void:
	instead([["beam", "timber", Color(0.88, 0.87, 0.87)], ["reed", "cane", Color(1.32, 1.46, 1.70)], ["gloss", "matt", Color.WHITE], ["brassware", "matt", Color(0.36, 0.20, 0.06)], ["rope", "cane", Color(1.1, 1.2, 1.5)], ["timber", "painted", Color(0.235, 0.132, 0.068)], ["rust", "painted", Color(0.92, 0.92, 0.92)], ["quilted", "cloth", Color.WHITE], ["stone", "lahori_kept", Color(0.62, 0.58, 0.54)], ["inside", "lahori_kept", Color(0.45, 0.33, 0.22)]])


## What is made of the first becomes the second, in a colour that looks alike.
func instead(pairs: Array) -> void:
	for pair: Array in pairs:
		if not _bags.has(pair[0]):
			continue
		var from: Bag = _bags[pair[0]]
		for i in from.colors.size():
			from.colors[i] = Color(from.colors[i].r * pair[2].r, from.colors[i].g * pair[2].g, from.colors[i].b * pair[2].b, from.colors[i].a)
		var to := _bag(pair[1])
		var base := to.points.size()
		to.points.append_array(from.points)
		to.normals.append_array(from.normals)
		to.tangents.append_array(from.tangents)
		to.uvs.append_array(from.uvs)
		to.colors.append_array(from.colors)
		for i in from.indices:
			to.indices.append(base + i)
		_bags.erase(pair[0])


## A copy of a mesh with every corner in one wash.
static func washed(mesh: Mesh, wash: Color) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		colors[i] = Color(wash.r, wash.g, wash.b, colors[i].a)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


# ---------------------------------------------------------------- masonry

## A storey `size` large, standing on the origin of `front` with its body behind it. `holes` are openings
## in its front, measured from there. Gives back what opening() needs to line them.
func storey(front: Transform3D, size: Vector3, kind: String, tint: Color, holes: Array = [], skip: Array = [TOP, BOTTOM]) -> Dictionary:
	var middle := front * place(0, size.y * 0.5, -size.z * 0.5)
	var cut := holes.map(func(r: Rect2) -> Rect2: return Rect2(r.position - Vector2(0, size.y * 0.5), r.size))
	var grids := soft_box(kind, middle, size, {"edge": 0.0 if coarse else 0.018, "cell": 0.72, "holes": {FRONT: cut}, "skip": skip, "color": tint})
	return {"face": front * place(0, size.y * 0.5, 0), "cut": cut, "grid": grids.get(FRONT, []), "holes": holes, "front": front}


## Lines opening number `i` of a storey, dark at the back unless something else stands there.
func opening(made: Dictionary, i: int, deep := 0.26, back := "dark", lining := "lahori_kept") -> void:
	reveal(lining, made["face"], made["cut"][i], deep, back, made["grid"])


## A course of brick standing out of the wall, with a row of teeth under it if `rich`.
func cornice(wide: float, y: float, rich := true, out := 0.0, tint := CLAY) -> void:
	soft_box("band", place(0, y, 0.030 + out * 0.4), Vector3(wide + 0.05, 0.046, 0.11 + out * 0.8), {"edge": 0.0, "cell": 0.8, "grain": Vector3.RIGHT, "color": tint * 0.92})
	var top := 0.050
	if rich:
		# Bricks laid cornerwise: the oldest ornament a mason has.
		var count := int(wide / (0.21 if coarse else 0.135))
		for i in count:
			var x := (i + 0.5) / count * wide - wide * 0.5
			soft_box("band", place(x, y + 0.054, 0.018 + out * 0.5, Vector3(0, 45, 0)), Vector3(0.092, 0.058, 0.092), {"edge": 0.0, "color": vary(0.20, tint), "skip": [BACK, BOTTOM]})
		top = 0.110
	soft_box("band", place(0, y + top, 0.055 + out * 0.6), Vector3(wide + 0.10, 0.050, 0.16 + out), {"edge": 0.0, "cell": 0.8, "grain": Vector3.RIGHT, "color": tint})


## Bricks on edge along the top of a wall, none quite like its neighbour. From x `from` to `to`.
func coping(from: float, to: float, y: float, thick: float, z := 0.0) -> void:
	if coarse:
		soft_box("band", place((from + to) * 0.5, y, z), Vector3(to - from, 0.085, thick), {"edge": 0.0, "cell": 0.8, "color": CLAY * 0.92})
		return
	var x := from
	while x < to - 0.02:
		var wide := minf(rng.randf_range(0.066, 0.080), to - x)
		if rng.randf() > 0.012:
			soft_box("band", place(x + wide * 0.5, y + rng.randf_range(-0.004, 0.003), z + rng.randf_range(-0.006, 0.006), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1.5, 1.5), rng.randf_range(-1.2, 1.2))),
					Vector3(wide - 0.005, 0.085, thick), {"edge": 0.0, "grain": Vector3.BACK, "color": vary(0.20, CLAY), "shift": Vector2(rng.randf(), rng.randf()), "skip": [BOTTOM]})
		x += wide


## A flat pier with a foot and a head.
func pilaster(x: float, low: float, high: float, wide: float, kind: String, tint: Color, out := 0.055) -> void:
	soft_box(kind, place(x, (low + high) * 0.5, out * 0.5 - 0.01), Vector3(wide, high - low, out + 0.02), {"edge": 0.0, "cell": 0.72, "color": tint, "skip": [BACK, TOP, BOTTOM]})
	for part: Array in [[low + 0.09, 0.18, 0.045], [high - 0.05, 0.10, 0.055], [high - 0.15, 0.045, 0.030]]:
		soft_box("band", place(x, part[0], out * 0.5), Vector3(wide + part[2], part[1], out + part[2]), {"edge": 0.0, "color": vary(0.08, CLAY), "skip": [BACK]})


## A brick arch over an opening `wide` across that springs at `y`: `rise` high, bricks standing round it.
func relieving_arch(x: float, y: float, wide: float, rise: float, deep := 0.15, tint := CLAY) -> void:
	var radius := (wide * wide * 0.25 + rise * rise) / (2.0 * rise)
	var half := asin(clampf(wide * 0.5 / radius, 0.0, 1.0))
	if rise > wide * 0.5:
		half = PI - half
	var count := maxi(5, int(half * 2.0 * (radius + deep * 0.5) / (0.115 if coarse else 0.066)) | 1)
	for i in count:
		var turn := lerpf(-half, half, (i + 0.5) / count)
		var at := Vector3(x + sin(turn) * (radius + deep * 0.5), y + rise - radius + cos(turn) * (radius + deep * 0.5), 0.012)
		var big := 1.0 if i != count / 2 else 1.16
		soft_box("band", place(at.x, at.y, at.z, Vector3(0, 0, -rad_to_deg(turn))), Vector3(half * 2.0 * radius / count - 0.006, deep * big, 0.050), {"edge": 0.0, "color": vary(0.20, tint), "skip": [BACK]})


## The spandrel of a cusped arch: a board `size` large, its lower edge cut in scallops. Hangs down to y = foot.y.
func cusps(size: Vector2, foot: Vector3, kind: String, tint: Color, bites := 5, deep := 0.024) -> void:
	var steps := (bites * 4) if coarse else (bites * 6)
	var high := []
	var cut := []
	var behind := []
	for i in steps + 1:
		var u := float(i) / steps * 2.0 - 1.0
		var arch := pow(maxf(1.0 - pow(absf(u) / 0.97, 2.4), 0.0), 0.60)
		var bite := absf(sin((u * 0.5 + 0.5) * PI * bites))
		var y := clampf(arch * 0.80 + 0.14 * bite * smoothstep(1.0, 0.84, absf(u)), 0.0, 0.94) * size.y
		var x := u * size.x * 0.5
		high.append(foot + Vector3(x, size.y, 0))
		cut.append(foot + Vector3(x, y, 0))
		behind.append(foot + Vector3(x, y, -deep))
	sheet(kind, [high, cut], tint)
	sheet(kind, [cut, behind], tint * 0.72)
	if not coarse:
		wire(kind, cut.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.004, 0.003)), 0.0075, tint * 1.16, 4)


## A parapet of burnt-clay grilles between little piers, on a wall's edge at height `y`.
func parapet(wide: float, y: float, tall: float, kind: String, tint: Color, thick := 0.20, grilles := true, z := 0.0) -> void:
	var bays := maxi(1, roundi(wide / 1.15))
	var bay := wide / bays
	soft_box(kind, place(0, y + 0.06, z - thick * 0.5), Vector3(wide, 0.12, thick), {"edge": 0.0, "cell": 0.72, "color": tint, "skip": [BOTTOM]})
	for i in bays + 1:
		var x := -wide * 0.5 + i * bay
		soft_box(kind, place(clampf(x, -wide * 0.5 + 0.09, wide * 0.5 - 0.09), y + tall * 0.5, z - thick * 0.5), Vector3(0.18, tall, thick), {"edge": 0.0, "color": tint, "skip": [BOTTOM]})
	for i in bays:
		var x := -wide * 0.5 + (i + 0.5) * bay
		if grilles:
			quad("clay_grille", place(x, y, z - thick * 0.45), [Vector3(-bay * 0.5, 0.11, 0), Vector3(bay * 0.5, 0.11, 0), Vector3(bay * 0.5, tall - 0.04, 0), Vector3(-bay * 0.5, tall - 0.04, 0)], Color(0.330, 0.165, 0.110) * rng.randf_range(0.86, 1.10))
		else:
			soft_box(kind, place(x, y + tall * 0.5, z - thick * 0.5), Vector3(bay, tall - 0.04, thick * 0.55), {"edge": 0.0, "cell": 0.72, "color": tint, "skip": [BOTTOM]})
	set_at(place(0, 0, z - thick * 0.5), func() -> void: coping(-wide * 0.5 - 0.02, wide * 0.5 + 0.02, y + tall + 0.03, thick + 0.045))


## A lime panel set into the wall: a frame of brick, and a cusped arch standing out before a darker field.
func arch_panel(x: float, y: float, size: Vector2, frame: Color, field: Color, kind := "lahori_kept") -> void:
	var half := size * 0.5
	soft_box(kind, place(x, y + half.y, 0.002), Vector3(size.x - 0.05, size.y - 0.05, 0.02), {"edge": 0.0, "color": field * 0.70, "skip": [BACK]})
	for s: float in [-1.0, 1.0]:
		soft_box("band", place(x + s * half.x, y + half.y, 0.018), Vector3(0.055, size.y + 0.05, 0.056), {"edge": 0.0, "color": frame, "skip": [BACK]})
		soft_box("band", place(x, y + half.y + s * half.y, 0.018), Vector3(size.x + 0.05, 0.055, 0.056), {"edge": 0.0, "color": frame, "skip": [BACK]})
		# The arch stands on two flat strips.
		soft_box("lahori_kept", place(x + s * (half.x - 0.055), y + half.y, 0.018), Vector3(0.065, size.y - 0.06, 0.030), {"edge": 0.0, "color": field, "skip": [BACK]})
	var rise := minf(size.y * 0.42, size.x * 0.36)
	cusps(Vector2(size.x - 0.05, rise), Vector3(x, y + size.y - 0.03 - rise, 0.034), "lahori_kept", field, 5, 0.030)


# ---------------------------------------------------------------- timber

## One leaf of a shutter, hinged at the origin and reaching along +x.
func leaf(size: Vector2, paint: Color, slats := true) -> void:
	var tone := paint * rng.randf_range(0.88, 1.12)
	for x: float in [0.024, size.x - 0.024]:
		soft_box("painted", place(x, 0, 0), Vector3(0.048, size.y, 0.028), {"edge": 0.0, "grain": Vector3.UP, "color": tone, "shift": Vector2(rng.randf(), rng.randf())})
	for y: float in [-0.5, 0.04, 0.5]:
		soft_box("painted", place(size.x * 0.5, y * (size.y - 0.055), 0), Vector3(size.x - 0.09, 0.055, 0.026), {"edge": 0.0, "grain": Vector3.RIGHT, "color": tone * 1.05, "shift": Vector2(rng.randf(), rng.randf())})
	if not slats or coarse:
		for both: float in [1.0, -1.0]:
			quad("painted", place(size.x * 0.5, 0, 0.002 * both, Vector3(0, 0.0 if both > 0.0 else 180.0, 0)), [Vector3(-size.x * 0.5, -size.y * 0.5, 0), Vector3(size.x * 0.5, -size.y * 0.5, 0), Vector3(size.x * 0.5, size.y * 0.5, 0), Vector3(-size.x * 0.5, size.y * 0.5, 0)], tone * 0.74)
		return
	var count := maxi(4, roundi((size.y - 0.12) / 0.062))
	for i in count:
		var y := lerpf(-size.y * 0.5 + 0.06, size.y * 0.5 - 0.06, (i + 0.5) / count)
		if absf(y - 0.04 * size.y) < 0.045:
			continue
		soft_box("painted", place(size.x * 0.5, y, 0, Vector3(-40, 0, rng.randf_range(-1.4, 1.4))), Vector3(size.x - 0.09, 0.058, 0.007), {"edge": 0.0, "grain": Vector3.RIGHT, "color": tone * rng.randf_range(0.82, 1.10), "skip": [RIGHT, LEFT]})


## A pair of leaves in an opening round the origin, each standing `open` degrees off the wall's plane:
## 0 is shut, 170 lies back on the wall.
func leaves(size: Vector2, paint: Color, open: Vector2, slats := true, z := 0.02) -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var turn := deg_to_rad(open[i])
		var along := Vector3(-s * cos(turn), 0, sin(turn))
		set_at(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), Vector3(s * size.x * 0.5, 0, z)), func() -> void: leaf(Vector2(size.x * 0.5 - 0.004, size.y), paint, slats))


## A window in opening `r`: frame, sill, bars or a blind, two leaves, and a brick arch with a little fanlight.
func window(r: Rect2, paint: Color, open := Vector2(150, 165), behind := "bars", arched := true) -> void:
	var c := r.get_center()
	set_at(place(c.x, c.y, 0), func() -> void:
		var half := r.size * 0.5
		var dark := paint.lerp(WALNUT, 0.45)
		for s: float in [-1.0, 1.0]:
			soft_box("painted", place(s * (half.x - 0.03), 0, -0.045), Vector3(0.062, r.size.y, 0.10), {"edge": 0.0, "grain": Vector3.UP, "color": dark})
			soft_box("painted", place(0, s * (half.y - 0.03), -0.045), Vector3(r.size.x, 0.062, 0.10), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark})
		soft_box("band", place(0, -half.y - 0.035, 0.045), Vector3(r.size.x + 0.22, 0.060, 0.17), {"edge": 0.0, "color": CLAY, "skip": [BACK]})
		if arched:
			relieving_arch(0, half.y + 0.02, r.size.x + 0.02, r.size.x * 0.30, 0.13)
			fanlight(Vector3(0, half.y + 0.03, 0.010), Vector2(r.size.x - 0.02, r.size.x * 0.28))
		match behind:
			"bars":
				for i in 4:
					rod("rust", Vector3((i - 1.5) * r.size.x * 0.22, -half.y, -0.05), Vector3((i - 1.5) * r.size.x * 0.22, half.y, -0.05), 0.009, IRON, 5)
			"screen":
				quad("lattice", place(0, 0, -0.10), [Vector3(-half.x, -half.y, 0), Vector3(half.x, -half.y, 0), Vector3(half.x, half.y, 0), Vector3(-half.x, half.y, 0)], paint)
			"blind":
				blind(Vector2(r.size.x - 0.08, r.size.y * rng.randf_range(0.45, 0.8)), Vector3(0, half.y - 0.04, -0.03))
			"cloth":
				curtain(Vector2(r.size.x - 0.06, r.size.y - 0.08), Vector3(0, half.y - 0.05, -0.11), [Color(0.34, 0.075, 0.045), Color(0.46, 0.33, 0.16), Color(0.09, 0.16, 0.20)][rng.randi() % 3])
		leaves(Vector2(r.size.x, r.size.y), paint, open))


## A window where nobody comes close: dark, framed, with its leaves, on a wall without a hole in it.
func flat_window(at: Vector2, size: Vector2, paint: Color, open: Vector2, arched := true) -> void:
	set_at(place(at.x, at.y, 0), func() -> void:
		soft_box("dark", place(0, 0, 0.004), Vector3(size.x, size.y, 0.02), {"edge": 0.0, "skip": [BACK]})
		for s: float in [-1.0, 1.0]:
			soft_box("painted", place(s * (size.x * 0.5 - 0.02), 0, 0.020), Vector3(0.06, size.y, 0.05), {"edge": 0.0, "grain": Vector3.UP, "color": paint.lerp(WALNUT, 0.45), "skip": [BACK]})
		soft_box("band", place(0, -size.y * 0.5 - 0.035, 0.045), Vector3(size.x + 0.22, 0.060, 0.15), {"edge": 0.0, "color": CLAY, "skip": [BACK]})
		if arched:
			relieving_arch(0, size.y * 0.5 + 0.02, size.x + 0.02, size.x * 0.30, 0.13)
		leaves(size, paint, open, true, 0.04))


## The same cornice on several sides of a storey standing at `front`, `size` large, at height `y`.
func cornices(front: Transform3D, size: Vector3, y: float, sides: Array, rich := true, out := 0.0) -> void:
	for side: int in sides:
		var turn: float = {FRONT: 0.0, RIGHT: 90.0, BACK: 180.0, LEFT: -90.0}[side]
		var wide := size.x if side in [FRONT, BACK] else size.z
		var deep := size.z if side in [FRONT, BACK] else size.x
		set_at(front * place(0, 0, -size.z * 0.5) * face(Vector3.ZERO, turn) * place(0, 0, deep * 0.5), func() -> void: cornice(wide, y, rich, out))


## Panes of coloured glass in a flat arch over a window.
func fanlight(at: Vector3, size: Vector2) -> void:
	var hues: Array = [Color(0.36, 0.085, 0.040), Color(0.46, 0.30, 0.060), Color(0.070, 0.205, 0.130), Color(0.055, 0.130, 0.260), Color(0.44, 0.28, 0.070)]
	for i in 5:
		var a := PI - PI * i / 5.0
		var b := PI - PI * (i + 1) / 5.0
		var mid := (a + b) * 0.5
		quad("gloss", Transform3D.IDENTITY, [at, at + Vector3(cos(b) * size.x * 0.5, sin(b) * size.y, 0) * 0.98, at + Vector3(cos(mid) * size.x * 0.5, sin(mid) * size.y, 0), at + Vector3(cos(a) * size.x * 0.5, sin(a) * size.y, 0) * 0.98], hues[i])
		rod("painted", at + Vector3(0, 0, 0.004), at + Vector3(cos(b) * size.x * 0.5, sin(b) * size.y, 0.004), 0.008, WALNUT, 4)


## A blind of split reeds (chik) hanging from `top`, its lower end rolled up.
func blind(size: Vector2, top: Vector3, tint := Color(0.98, 0.82, 0.56), lean := 0.0) -> void:
	var rows := []
	var steps := 5 if coarse else 9
	for j in steps:
		var v := float(j) / (steps - 1)
		var row := []
		for i in 7:
			var u := i / 6.0 - 0.5
			row.append(top + Vector3(u * size.x, -v * size.y, lean * v + 0.010 * sin(u * 5.0 + v * 3.0) * v))
		rows.append(row)
	sheet("cane", rows, tint, 0.006)
	pole("reed", [top + Vector3(-size.x * 0.5, -size.y - 0.025, lean + 0.02), top + Vector3(size.x * 0.5, -size.y - 0.030, lean + 0.02)], [0.036, 0.036], 7, tint * 0.86)
	for x: float in [-0.34, 0.34]:
		soft_box("rope", place(x * size.x, 0, 0) * Transform3D(Basis.IDENTITY, top + Vector3(0, -size.y * 0.5, lean * 0.5 + 0.012)), Vector3(0.016, size.y + 0.04, 0.004), {"edge": 0.0, "color": Color(0.36, 0.10, 0.07)})


func curtain(size: Vector2, top: Vector3, dye: Color, gathered := 0.62) -> void:
	var rows := []
	var steps := 13 if coarse else 25
	for j in 7:
		var v := j / 6.0
		var row := []
		for i in steps:
			var u := i / float(steps - 1)
			row.append(top + Vector3(-size.x * 0.5 + u * size.x * gathered * (1.0 - 0.14 * sin(PI * v)), -v * size.y, sin(u * 34.0 + v) * (0.010 + 0.014 * v)))
		rows.append(row)
	sheet("cloth", rows, dye, 0.002)


## Two or more brackets under something that stands out `deep` from the wall at height `y`.
func brackets(wide: float, y: float, deep: float, paint: Color, count: int) -> void:
	for i in count:
		var x := 0.0 if count == 1 else lerpf(-wide * 0.5, wide * 0.5, float(i) / (count - 1))
		var path := []
		var fat := []
		var steps := 5 if coarse else 8
		for k in steps:
			var u := float(k) / (steps - 1)
			path.append(Vector3(x, y - 0.44 + 0.40 * pow(u, 1.6), 0.01 + (deep - 0.06) * pow(u, 0.60)))
			fat.append(0.032 + 0.020 * sin(PI * u))
		pole("painted", path, fat, 6, paint)
		soft_box("painted", place(x, y - 0.035, deep * 0.5), Vector3(0.075, 0.07, deep), {"edge": 0.0, "grain": Vector3.BACK, "color": paint * 1.1})
		lump("painted", Vector3(x, y - 0.47, 0.035), Vector3(0.08, 0.12, 0.08), paint * 1.1, 6)


## A sloping hood of boards on a wall, with a cut fringe. Its back edge is at `y`.
func hood(wide: float, y: float, deep: float, paint: Color, fall := 0.16, fringe := true) -> void:
	var boards := maxi(3, roundi(wide / 0.20))
	for i in boards:
		var one := wide / boards
		var x := -wide * 0.5 + (i + 0.5) * one
		var turn := rad_to_deg(atan2(fall, deep))
		soft_box("painted", place(x, y - fall * 0.5 + rng.randf_range(-0.005, 0.005), deep * 0.5, Vector3(turn, 0, 0)), Vector3(one - 0.006, 0.026, Vector2(deep, fall).length()), {"edge": 0.0, "grain": Vector3.BACK, "color": vary(0.13, paint), "shift": Vector2(rng.randf(), rng.randf())})
	soft_box("painted", place(0, y - fall - 0.005, deep - 0.01), Vector3(wide + 0.04, 0.05, 0.045), {"edge": 0.0, "grain": Vector3.RIGHT, "color": paint * 1.1})
	if fringe:
		var teeth := maxi(4, roundi(wide / (0.19 if coarse else 0.105)))
		for i in teeth:
			var one := wide / teeth
			var x := -wide * 0.5 + (i + 0.5) * one
			for back: float in [0.0, 180.0]:
				quad("painted", place(x, y - fall - 0.025, deep + 0.002, Vector3(0, back, 0)), [Vector3(-one * 0.16, -0.095, 0), Vector3(one * 0.16, -0.095, 0), Vector3(one * 0.46, 0, 0), Vector3(-one * 0.46, 0, 0)], paint * 1.05)


## A long timber bay (bukharcha) in front of an upper room: its floor at the origin, `size` wide and high.
## `fields` windows across; the leaves of each stand as in `open` (degrees).
func bukharcha(size: Vector2, fields: int, paint: Color, open: Array, deep := 0.58) -> void:
	var dark := paint.lerp(WALNUT, 0.55)
	brackets(size.x - 0.24, 0.0, deep, dark, fields + 1)
	soft_box("painted", place(0, 0.02, deep * 0.5), Vector3(size.x + 0.10, 0.075, deep + 0.07), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark})
	soft_box("painted", place(0, 0.075, deep * 0.5), Vector3(size.x + 0.05, 0.035, deep + 0.03), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark * 1.3})
	soft_box("dark", place(0, size.y * 0.5, 0.02), Vector3(size.x - 0.06, size.y - 0.08, 0.02), {"edge": 0.0, "skip": [BACK]})
	soft_box("timber", place(0, size.y - 0.03, deep * 0.5), Vector3(size.x, 0.03, deep), {"edge": 0.0, "color": Color(0.6, 0.55, 0.5)})
	var sill := 0.60
	var head := size.y - 0.36
	var faces: Array = [[Transform3D(Basis.IDENTITY, Vector3(0, 0, deep)), size.x, fields]]
	for s: float in [-1.0, 1.0]:
		faces.append([Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * size.x * 0.5, 0, deep * 0.5)), deep, 1])
	for n in 3:
		var f: Array = faces[n]
		set_at(f[0], func() -> void:
			var wide: float = f[1]
			var count: int = f[2]
			var one := wide / count
			for i in count + 1:
				var x := (float(i) / count - 0.5) * wide
				turned("painted", place(x, 0.09, 0), [[0.0, 0.0], [0.046, 0.0], [0.046, 0.07], [0.028, 0.10], [0.038, 0.17], [0.027, 0.27], [0.026, sill], [0.034, sill + 0.03], [0.024, sill + 0.08], [0.023, head - 0.16], [0.036, head - 0.11], [0.044, head - 0.08], [0.038, size.y - 0.11]], 6 if coarse else 8, dark * 1.25)
			for y: float in [sill, head]:
				soft_box("painted", place(0, y, 0.004), Vector3(wide, 0.055, 0.062), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark * 1.25})
			for i in count:
				var x := (i + 0.5) * one - wide * 0.5
				# Below the sill: a carved board in a frame, with a flower in its middle.
				soft_box("painted", place(x, 0.34, -0.010), Vector3(one - 0.05, 0.46, 0.022), {"edge": 0.0, "color": paint * 0.90, "grain": Vector3.UP})
				soft_box("painted", place(x, 0.34, 0.004), Vector3(one - 0.17, 0.30, 0.018), {"edge": 0.0, "color": paint * 1.12, "grain": Vector3.UP})
				flower(Vector3(x, 0.34, 0.018), 0.085, paint * 1.55)
				# Over the leaves: pierced work, and a scalloped edge.
				quad("lattice", place(x, 0, 0.002), [Vector3(-one * 0.5, head, 0), Vector3(one * 0.5, head, 0), Vector3(one * 0.5, size.y - 0.06, 0), Vector3(-one * 0.5, size.y - 0.06, 0)], paint * 1.10)
				cusps(Vector2(one - 0.05, 0.20), Vector3(x, head - 0.215, 0.006), "painted", paint * 1.16, 5, 0.016)
				if n == 0:
					var stand: Vector2 = open[i % open.size()]
					set_at(place(x, (sill + head) * 0.5, -0.01), func() -> void: leaves(Vector2(one - 0.07, head - sill - 0.05), paint, stand, true, 0.0))
					if stand.x > 40.0:
						curtain(Vector2(one - 0.08, head - sill - 0.02), Vector3(x, head - 0.03, -deep * 0.45), [Color(0.32, 0.070, 0.045), Color(0.47, 0.34, 0.17), Color(0.075, 0.125, 0.205)][(i + n) % 3], 0.55)
				else:
					quad("lattice", place(x, 0, -0.004), [Vector3(-one * 0.5, sill, 0), Vector3(one * 0.5, sill, 0), Vector3(one * 0.5, head, 0), Vector3(-one * 0.5, head, 0)], paint * 0.95))
	soft_box("painted", place(0, size.y + 0.015, deep * 0.5), Vector3(size.x + 0.16, 0.075, deep + 0.12), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark * 1.15})
	hood(size.x + 0.36, size.y + 0.30, deep + 0.30, paint * 0.86, 0.22)


func flower(at: Vector3, r: float, paint: Color) -> void:
	for i in 6:
		var turn := TAU * i / 6.0
		soft_box("painted", Transform3D(Basis(Vector3.BACK, turn), at + Vector3(cos(turn), sin(turn), 0) * r * 0.58), Vector3(r * 0.66, r * 0.36, r * 0.16), {"edge": 0.0, "color": paint, "skip": [BACK]})
	soft_box("painted", Transform3D(Basis(Vector3.BACK, PI * 0.25), at), Vector3(r * 0.42, r * 0.42, r * 0.24), {"edge": 0.0, "color": paint * 1.2, "skip": [BACK]})


## A small five-sided bay (jharokha) under a ribbed half dome, resting on a turned bud of plaster.
## Its floor is at the origin.
func jharokha(wide: float, tall: float, paint: Color, stucco: Color, deep := 0.50) -> void:
	var dark := paint.lerp(WALNUT, 0.5)
	var ring := func(k: float, y: float, steps: int, rib := 0.0) -> Array:
		var row := []
		for i in steps + 1:
			var turn := PI - PI * i / steps
			var r := k * (1.0 + rib * absf(sin((PI - turn) * 5.0)))
			row.append(Vector3(cos(turn) * wide * 0.5 * r, y, sin(turn) * deep * r))
		return row
	var round_steps := 10 if coarse else 15
	# The bud it rests on, and its floor.
	var bud := []
	for level: Array in [[1.08, 0.0], [1.10, -0.05], [0.96, -0.09], [0.92, -0.16], [0.70, -0.30], [0.42, -0.44], [0.34, -0.50], [0.20, -0.58], [0.02, -0.66]]:
		bud.append(ring.call(level[0], level[1], round_steps, 0.05 if level[1] < -0.1 else 0.0))
	sheet("lahori_kept", bud, stucco)
	sheet("painted", [ring.call(0.0, 0.004, 5), ring.call(1.12, 0.004, 5)], dark)
	var corner: Array = ring.call(1.0, 0.0, 5)
	var head := tall - 0.34
	for i in 6:
		turned("painted", Transform3D(Basis.IDENTITY, corner[i] + Vector3(0, 0, 0.0)), [[0.036, 0.0], [0.036, 0.06], [0.022, 0.09], [0.030, 0.16], [0.020, 0.24], [0.020, head - 0.06], [0.032, head - 0.02], [0.036, head + 0.02], [0.030, tall]], 6, dark * 1.3)
	for i in 5:
		var a: Vector3 = corner[i]
		var b: Vector3 = corner[i + 1]
		var along := (b - a).normalized()
		var one := a.distance_to(b)
		set_at(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (a + b) * 0.5), func() -> void:
			soft_box("painted", place(0, 0.27, 0), Vector3(one - 0.04, 0.48, 0.024), {"edge": 0.0, "color": paint * 0.92, "grain": Vector3.UP})
			soft_box("painted", place(0, 0.27, 0.014), Vector3(one - 0.14, 0.32, 0.016), {"edge": 0.0, "color": paint * 1.16, "grain": Vector3.UP, "skip": [BACK]})
			soft_box("painted", place(0, 0.535, 0.004), Vector3(one, 0.050, 0.055), {"edge": 0.0, "color": dark * 1.4, "grain": Vector3.RIGHT})
			cusps(Vector2(one - 0.02, 0.30), Vector3(0, head - 0.02, 0.006), "painted", paint * 1.18, 5, 0.018)
			soft_box("painted", place(0, tall - 0.03, 0), Vector3(one + 0.02, 0.07, 0.045), {"edge": 0.0, "color": dark * 1.3, "grain": Vector3.RIGHT})
			if i in [0, 4]:
				quad("lattice", Transform3D.IDENTITY, [Vector3(-one * 0.5, 0.55, -0.004), Vector3(one * 0.5, 0.55, -0.004), Vector3(one * 0.5, head + 0.05, -0.004), Vector3(-one * 0.5, head + 0.05, -0.004)], paint * 1.05)
			elif i != 2:
				set_at(place(-one * 0.5 + 0.03 if i == 1 else one * 0.5 - 0.03, (0.56 + head) * 0.5, 0.0, Vector3(0, -24.0 if i == 1 else 204.0, 0)), func() -> void: leaf(Vector2(one - 0.07, head - 0.60), paint)))
	soft_box("dark", place(0, tall * 0.5 + 0.02, 0.014), Vector3(wide - 0.06, tall - 0.06, 0.02), {"edge": 0.0, "skip": [BACK]})
	# The eave slopes outwards, the dome stands behind it.
	sheet("painted", [ring.call(0.98, tall + 0.10, round_steps), ring.call(1.36, tall - 0.115, round_steps)], paint * 0.95, 0.018)
	wire("painted", ring.call(1.36, tall - 0.115, round_steps), 0.017, dark * 1.3, 4)
	var dome := []
	for level: Array in [[0.02, 0.86], [0.09, 0.80], [0.26, 0.72], [0.50, 0.60], [0.73, 0.44], [0.86, 0.27], [0.88, 0.13], [0.84, 0.05]]:
		dome.append(ring.call(level[0], tall + level[1], round_steps * (1 if coarse else 2), 0.045))
	sheet("lahori_kept", dome, stucco * 0.90)
	turned("brassware", Transform3D(Basis.IDENTITY, Vector3(0, tall + 0.84, 0.03)), [[0.0, 0.0], [0.030, 0.0], [0.016, 0.03], [0.034, 0.07], [0.012, 0.11], [0.018, 0.14], [0.0, 0.24]], 7)


## A balcony on brackets, with a rail of cast iron. Its floor is at the origin.
func balcony(wide: float, paint: Color, deep := 0.62, rail := 0.82) -> void:
	brackets(wide - 0.2, -0.05, deep, paint.lerp(WALNUT, 0.5), maxi(2, roundi(wide / 0.8)))
	soft_box("stone", place(0, -0.02, deep * 0.5), Vector3(wide + 0.08, 0.075, deep + 0.05), {"edge": 0.0, "color": Color(0.80, 0.72, 0.64)})
	var sides: Array = [[Transform3D(Basis.IDENTITY, Vector3(0, 0, deep - 0.03)), wide]]
	for s: float in [-1.0, 1.0]:
		sides.append([Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (wide * 0.5 - 0.02), 0, deep * 0.5)), deep])
	for side: Array in sides:
		set_at(side[0], func() -> void:
			var w: float = side[1]
			quad("lattice", Transform3D.IDENTITY, [Vector3(-w * 0.5, 0.05, 0), Vector3(w * 0.5, 0.05, 0), Vector3(w * 0.5, rail, 0), Vector3(-w * 0.5, rail, 0)], paint * 0.8)
			for y: float in [0.05, rail * 0.62, rail]:
				rod("painted", Vector3(-w * 0.5, y, 0), Vector3(w * 0.5, y, 0), 0.020 if y == rail else 0.010, paint * 1.1, 5)
			for i in 2:
				rod("painted", Vector3((i - 0.5) * w, 0.0, 0), Vector3((i - 0.5) * w, rail + 0.06, 0), 0.022, paint, 6))


# ---------------------------------------------------------------- shops

## A strip of sailcloth `long` from the wall outwards and `wide` along it, held by two poles.
func awning(wide: float, y: float, out: float, fall: float, dye: Color, striped := true) -> void:
	var kind := "sail_stripe" if striped else "sailcloth"
	var rows := []
	var across := 9 if coarse else 17
	for j in 7:
		var v := j / 6.0
		var row := []
		for i in across:
			var u := i / float(across - 1) - 0.5
			var sag := 0.060 * sin(PI * v) * (0.65 + 0.35 * cos(u * TAU * 2.0)) + 0.030 * (1.0 - 4.0 * u * u) * v
			row.append(Vector3(u * wide, y - fall * v - sag, 0.02 + out * v))
		rows.append(row)
	sheet(kind, rows, dye, 0.004)
	var hem := []
	for j in 2:
		var row := []
		for i in across * 2 - 1:
			var u := i / float(across * 2 - 2) - 0.5
			row.append(Vector3(u * wide, y - fall - 0.030 * (1.0 - 4.0 * u * u) - j * (0.10 + 0.055 * absf(sin(u * PI * roundf(wide / 0.22)))), out + 0.022 + 0.010 * sin(u * 29.0) * j))
		hem.append(row)
	sheet(kind, hem, dye * 0.92, 0.003)
	rod("reed", Vector3(-wide * 0.5 - 0.06, y - fall, out + 0.015), Vector3(wide * 0.5 + 0.06, y - fall, out + 0.015), 0.016, Color(0.55, 0.48, 0.38), 5)
	for s: float in [-1.0, 1.0]:
		rod("reed", Vector3(s * (wide * 0.5 - 0.03), y - fall, out), Vector3(s * (wide * 0.5 - 0.08), y - fall - 0.62, 0.03), 0.013, Color(0.55, 0.48, 0.38), 5)


## Sailcloth hung over the street from `a` to `b`, `wide` across, with patches.
func over_street(a: Vector3, b: Vector3, wide: float, sag: float, dye: Color, striped := false) -> void:
	var way := (b - a)
	var side := way.cross(Vector3.UP).normalized() * wide * 0.5
	var rows := []
	var long := 13 if coarse else 21
	for j in 9:
		var v := j / 8.0 * 2.0 - 1.0
		var row := []
		for i in long:
			var u := i / float(long - 1)
			var pull := 1.0 - 0.10 * sin(PI * u) * absf(v)
			row.append(a.lerp(b, u) + side * v * pull + Vector3(0, -sag * 4.0 * u * (1.0 - u) * (0.75 + 0.25 * (1.0 - v * v)) + 0.035 * sin(u * 13.0 + v * 2.0) * (1.0 - absf(v)) + 0.05 * absf(v) * sin(PI * u), 0))
		rows.append(row)
	sheet("sail_stripe" if striped else "sailcloth", rows, dye, 0.004)
	for s: float in [-1.0, 1.0]:
		slack("rope", a + side * s - way.normalized() * 0.35 + Vector3(0, 0.10, 0), a + side * s, 0.01, 0.007, Color.WHITE, 3)
		slack("rope", b + side * s + way.normalized() * 0.35 + Vector3(0, 0.10, 0), b + side * s, 0.01, 0.007, Color.WHITE, 3)


## Upright planks (takhte) that close a shop, in the grooves of its sill: `share` of them stand, the rest lean aside.
func planks(size: Vector2, foot: Vector3, paint: Color, share := 1.0) -> void:
	var count := maxi(3, roundi(size.x / 0.21))
	for i in count:
		if (i + 0.5) / count > share:
			continue
		var one := size.x / count
		soft_box("painted", place(foot.x - size.x * 0.5 + (i + 0.5) * one, foot.y + size.y * 0.5, foot.z + rng.randf_range(-0.006, 0.006), Vector3(0, 0, rng.randf_range(-0.4, 0.4))), Vector3(one - 0.008, size.y, 0.032),
				{"edge": 0.0, "grain": Vector3.UP, "color": vary(0.20, paint), "shift": Vector2(rng.randf() * 2.0, rng.randf())})
	for y: float in [0.28, 0.72]:
		soft_box("rust", place(foot.x - size.x * 0.5 + size.x * share * 0.5, foot.y + size.y * y, foot.z + 0.024), Vector3(size.x * share, 0.030, 0.010), {"edge": 0.0, "color": IRON})


## The inside of a shop behind opening `r` of a storey, `deep` metres to its back wall: lime walls, a board
## floor level with the sill, and shelves. Stands on the ground of the front.
func shop_room(r: Rect2, deep: float, tint: Color, shelves := 3) -> void:
	var w := r.size.x + 0.5
	var low := r.position.y
	var high := r.end.y + 0.25
	quad("lahori_kept", place(0, 0, -deep), [Vector3(r.get_center().x - w * 0.5, low, 0), Vector3(r.get_center().x + w * 0.5, low, 0), Vector3(r.get_center().x + w * 0.5, high, 0), Vector3(r.get_center().x - w * 0.5, high, 0)], tint * 0.72)
	for s: float in [-1.0, 1.0]:
		var x := r.get_center().x + s * w * 0.5
		var near := Vector3(x, low, -0.20)
		var back := Vector3(x, low, -deep)
		var up := Vector3(0, high - low, 0)
		quad("lahori_kept", Transform3D.IDENTITY, [back, near, near + up, back + up] if s < 0.0 else [near, back, back + up, near + up], tint * 0.80)
	soft_box("timber", place(r.get_center().x, low - 0.02, -deep * 0.5 - 0.05), Vector3(w, 0.045, deep), {"edge": 0.0, "cell": 0.4, "color": Color(0.85, 0.80, 0.74)})
	soft_box("timber", place(r.get_center().x, high + 0.02, -deep * 0.5 - 0.05), Vector3(w, 0.05, deep), {"edge": 0.0, "color": Color(0.5, 0.45, 0.4)})
	for i in shelves:
		var y := lerpf(low + 0.46, r.end.y - 0.22, float(i) / maxf(shelves - 1, 1))
		soft_box("timber", place(r.get_center().x, y, -deep + 0.15), Vector3(w - 0.03, 0.028, 0.28), {"edge": 0.0, "grain": Vector3.RIGHT, "color": Color(0.80, 0.74, 0.68)})
	for s: float in [-0.5, 0.0, 0.5]:
		soft_box("timber", place(r.get_center().x + s * (w - 0.08), (low + r.end.y) * 0.5, -deep + 0.27), Vector3(0.05, r.size.y, 0.05), {"edge": 0.0, "grain": Vector3.UP, "color": Color(0.70, 0.64, 0.58)})


## The timber frame of a shop's opening: posts, a beam with carving, a slab of stone to step over.
func shop_frame(r: Rect2, paint: Color) -> void:
	var c := r.get_center()
	var dark := paint.lerp(WALNUT, 0.4)
	for s: float in [-1.0, 1.0]:
		soft_box("painted", place(c.x + s * (r.size.x * 0.5 - 0.035), c.y, 0.0), Vector3(0.115, r.size.y, 0.15), {"edge": 0.0, "grain": Vector3.UP, "color": dark})
	soft_box("painted", place(c.x, r.end.y + 0.07, 0.03), Vector3(r.size.x + 0.34, 0.19, 0.13), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark * 1.1})
	soft_box("painted", place(c.x, r.end.y + 0.185, 0.05), Vector3(r.size.x + 0.42, 0.045, 0.18), {"edge": 0.0, "grain": Vector3.RIGHT, "color": dark * 1.35})
	var count := roundi(r.size.x / 0.24)
	for i in count:
		flower(Vector3(c.x + (i - (count - 1) * 0.5) * r.size.x / count, r.end.y + 0.07, 0.10), 0.058, paint * 1.5)
	soft_box("stone", place(c.x, r.position.y - 0.02, 0.03), Vector3(r.size.x + 0.16, 0.085, 0.28), {"edge": 0.0, "color": Color(0.76, 0.68, 0.60)})


## Bolts of cloth lying on a shelf, folded edge to the street.
func bolts(from: float, to: float, y: float, z: float, dyes: Array) -> void:
	var x := from
	while x < to - 0.05:
		var wide := rng.randf_range(0.20, 0.32)
		if rng.randf() < 0.10:
			x += wide
			continue
		var up := y
		for i in rng.randi_range(2, 4):
			var thick := rng.randf_range(0.055, 0.085)
			var dye: Color = dyes[rng.randi() % dyes.size()]
			soft_box("cloth", place(x + wide * 0.5 + rng.randf_range(-0.01, 0.01), up + thick * 0.5, z + rng.randf_range(-0.015, 0.015), Vector3(0, rng.randf_range(-4, 4), 0)), Vector3(wide - 0.02, thick, 0.24), {"edge": 0.0 if coarse else 0.018, "color": dye * rng.randf_range(0.85, 1.15)})
			up += thick
		x += wide


## A length of cloth hung for show from a rod at `top`.
func length_of_cloth(top: Vector3, wide: float, drop: float, dye: Color, kind := "sailcloth") -> void:
	var rows := []
	var across := 9 if coarse else 17
	for j in 8:
		var v := j / 7.0
		var row := []
		for i in across:
			var u := i / float(across - 1) - 0.5
			row.append(top + Vector3(u * wide * (1.0 - 0.07 * sin(PI * v)), -v * drop - 0.02 * sin(u * 7.0) * v, 0.018 * sin(u * 24.0 + top.x * 3.0) * (0.4 + v) + 0.015))
		rows.append(row)
	sheet(kind, rows, dye, 0.003)


# ---------------------------------------------------------------- what people have left standing

## A plain wooden chair with a cane seat, nobody in it. It looks along +z.
func chair(tone := TEAK) -> void:
	for x: float in [-1.0, 1.0]:
		pole("timber", [Vector3(x * 0.185, 0, 0.19), Vector3(x * 0.175, 0.43, 0.175)], [0.017, 0.021], 6, tone * 6.0)
		pole("timber", [Vector3(x * 0.170, 0, -0.215), Vector3(x * 0.165, 0.43, -0.175), Vector3(x * 0.170, 0.66, -0.200), Vector3(x * 0.178, 0.90, -0.262)], [0.017, 0.021, 0.019, 0.015], 6, tone * 6.0)
		rod("timber", Vector3(x * 0.178, 0.20, 0.18), Vector3(x * 0.168, 0.20, -0.195), 0.011, tone * 5.6, 5)
	for z: float in [0.178, -0.178]:
		rod("timber", Vector3(-0.18, 0.425, z), Vector3(0.18, 0.425, z), 0.021, tone * 6.2, 6)
	for x: float in [-0.17, 0.17]:
		rod("timber", Vector3(x, 0.425, -0.18), Vector3(x, 0.425, 0.18), 0.021, tone * 6.2, 6)
	rod("timber", Vector3(-0.17, 0.15, 0.182), Vector3(0.17, 0.15, 0.182), 0.011, tone * 5.6, 5)
	var rows := []
	for j in 5:
		var row := []
		for i in 5:
			row.append(Vector3((i / 4.0 - 0.5) * 0.35, 0.440 - 0.018 * sin(PI * i / 4.0) * sin(PI * j / 4.0), (j / 4.0 - 0.5) * 0.35))
		rows.append(row)
	sheet("cane", rows, Color(0.95, 0.88, 0.74), 0.006)
	for y: float in [0.60, 0.72, 0.86]:
		var bow := []
		for i in 6:
			var u := i / 5.0 * 2.0 - 1.0
			bow.append(Vector3(u * 0.172, y + 0.014 * (1.0 - u * u), lerpf(-0.192, -0.250, (y - 0.6) / 0.26) - 0.030 * (1.0 - u * u)))
		wire("timber", bow, 0.020 if y > 0.8 else 0.012, tone * 6.2, 5)


## A child's long shirt hung by its shoulders from a line that runs along x through the origin.
func shirt(size: float, dye: Color, drift := 0.0) -> void:
	for both: float in [1.0, -1.0]:
		var rows := []
		for level: Array in [[0.0, 0.17], [-0.03, 0.20], [-0.22, 0.165], [-0.42, 0.185], [-0.62, 0.225], [-0.74, 0.240]]:
			var row := []
			for i in 9:
				var u := i / 8.0 * 2.0 - 1.0
				var fall := -float(level[0]) / 0.74
				row.append(Vector3(u * float(level[1]), level[0], both * (0.012 + 0.030 * (1.0 - u * u) * fall) + drift * fall * fall + 0.014 * sin(u * 8.0 + dye.r * 20.0) * fall) * size)
			if both < 0.0:
				row.reverse()
			rows.append(row)
		sheet("cloth", rows, dye * rng.randf_range(0.94, 1.04))
	for s: float in [-1.0, 1.0]:
		var sleeve := [[Vector3(s * 0.15, 0.0, 0.0), Vector3(s * 0.20, -0.01, 0.0), Vector3(s * 0.40, -0.17, drift * 0.2)], [Vector3(s * 0.17, -0.15, 0.0), Vector3(s * 0.24, -0.16, 0.0), Vector3(s * 0.36, -0.30, drift * 0.3)]]
		if s < 0.0:
			for row: Array in sleeve:
				row.reverse()
		sheet("cloth", sleeve.map(func(row: Array) -> Array: return row.map(func(p: Vector3) -> Vector3: return p * size)), dye * 0.96, 0.006)
		soft_box("timber", place(s * 0.13 * size, 0.012, 0), Vector3(0.012, 0.055, 0.016), {"edge": 0.0, "color": Color(1.4, 1.2, 0.95)})


## A vase of flowers painted on a wall in three earth colours, as in old houses of the city. `tall` high.
func painted_vase(at: Vector3, tall: float, ink: Color, bloom: Color) -> void:
	set_at(place(at.x, at.y, at.z), func() -> void:
		var pot := [[], []]
		for i in 9:
			var v := i / 8.0
			var half := tall * (0.055 + 0.075 * sin(PI * pow(v, 0.7)))
			pot[0].append(Vector3(-half, v * tall * 0.30, 0))
			pot[1].append(Vector3(half, v * tall * 0.30, 0))
		sheet("matt", [pot[1], pot[0]], ink)
		for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var top := Vector3(s * tall * 0.26, tall * (0.90 - 0.20 * s * s), 0)
			var path := []
			for i in 5:
				var u := i / 4.0
				path.append(Vector3(top.x * pow(u, 1.4), lerpf(tall * 0.30, top.y, u), 0.001))
			wire("matt", path, tall * 0.0065, ink * 0.9, 4)
			for k in 6:
				var turn := TAU * k / 6.0
				soft_box("matt", Transform3D(Basis(Vector3.BACK, turn), top + Vector3(cos(turn), sin(turn), 0) * tall * 0.038), Vector3(tall * 0.050, tall * 0.030, 0.004), {"edge": 0.0, "color": bloom, "skip": [BACK]})
			for side: float in [-1.0, 1.0]:
				soft_box("matt", place(path[2].x + side * tall * 0.035, path[2].y, 0.001, Vector3(0, 0, side * 38.0)), Vector3(tall * 0.075, tall * 0.022, 0.004), {"edge": 0.0, "color": Color(0.060, 0.120, 0.075), "skip": [BACK]}))
