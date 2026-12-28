extends RefCounted
## What grows: trees with limbs that branch out into their crowns, grass and weeds along the walls and
## over the open ground, creepers, plants in old tins, and the small stones between them.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")

## The pictures in tufts.webp.
enum Tuft { FRESH, MIXED, DRY, SEEDING, BROAD, WOODY, SCRUB, CREEPER }

# Doors, steps and people: nothing grows closer than this to them. [x, z, how far]
const CLEAR: Array = [[-5.0, 3.0, 0.95], [-7.8, 4.4, 0.95], [-7.9, -9.5, 0.8], [-4.9, -14.1, 0.9], [3.4, -14.3, 0.8], [-1.78, -14.2, 1.3], [7.6, -12.2, 1.9], [-6.55, 9.8, 1.5],
		[-3.9, -29.4, 0.9], [8.95, -24.7, 0.8], [11.7, -20.7, 0.8], [23.35, -18.55, 0.7], [22.4, -21.6, 1.2], [23.6, -14.6, 1.2]]


static func grow(parent: Node3D, stage: Node3D) -> void:
	_trees(stage)
	_grass(parent)
	_creepers(parent)
	_in_tins(parent)
	_stones(parent)


# ---------------------------------------------------------------- trees

static func _trees(stage: Node3D) -> void:
	var shapes := {}
	for tree: Node3D in stage.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("made_of") and n.get_meta("made_of")[0] == "tree"):
		var p: Dictionary = tree.get_meta("made_of")[1]
		if not shapes.has(p):
			shapes[p] = _tree(p)
		for part: Node in tree.get_children():
			tree.remove_child(part)
			part.free()
		var wood := MeshInstance3D.new()
		wood.name = "bark"
		wood.mesh = shapes[p][0]
		wood.material_override = Looks.of("bark")
		tree.add_child(wood)
		var leaves := MultiMeshInstance3D.new()
		leaves.name = "leaves"
		leaves.multimesh = shapes[p][1]
		leaves.material_override = AssetFactory._leaf_material()
		tree.add_child(leaves)


## The wood as a mesh and the leaves as many small sprays.
static func _tree(p: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.get("seed", 1)) * 77 + 5
	var kit := Craft.new(int(p.get("seed", 1)) + 300)
	var tall: float = p.get("tall", 7.0)
	var spread: float = p.get("spread", 3.0)
	var tint := Color(0.90, 0.86, 0.82)
	# The trunk: thick, buttressed at the foot, twisting a little on its way up.
	var fork := Vector3(rng.randf_range(-0.25, 0.25), tall * 0.29, rng.randf_range(-0.25, 0.25))
	var rows := []
	var ridges := rng.randf() * TAU
	for i in 25:
		# Strips from the foot up, so that the grain runs up the trunk.
		var turn := TAU * i / 24.0
		var row := []
		for j in 15:
			var v := j / 14.0
			var y := lerpf(-0.25, fork.y, v)
			var middle := Vector3(fork.x * v * v + 0.06 * sin(v * 5.0), y, fork.z * v * v + 0.05 * sin(v * 4.0 + 1.0))
			var fat := tall * lerpf(0.043, 0.031, v) * (1.0 + 0.95 * exp(-maxf(y + 0.02, 0.0) / 0.26))
			var rib := 1.0 + (0.16 * exp(-maxf(y, 0.0) / 0.7) + 0.055) * sin(turn * 5.0 + ridges + v * 1.6) + 0.04 * sin(turn * 9.0 - v * 5.0) + 0.04 * sin(turn * 2.0 + v * 9.0)
			row.append(middle + Vector3(cos(turn), 0, sin(turn)) * fat * rib)
		rows.append(row)
	kit.sheet("bark", rows, tint)

	# Limbs go out from the fork, each divides twice or three times, and every last twig carries leaves.
	var tips: Array[Vector3] = []
	var limbs := 5
	for i in limbs:
		var turn := TAU * (i + rng.randf_range(-0.22, 0.22)) / limbs + rng.randf() * 0.4
		var steep := rng.randf_range(0.55, 1.05) if i > 0 else 1.45
		var way := Vector3(cos(turn) * cos(steep), sin(steep), sin(turn) * cos(steep))
		var reach := lerpf(spread * 0.62, tall * 0.34, sin(steep)) * rng.randf_range(0.9, 1.1)
		_limb(kit, rng, fork - Vector3(0, 0.12, 0), way, reach, tall * 0.0185, 0, tips, tint, spread)
	return [kit.meshes()["bark"], _leaves(p, tips, fork, rng)]


static func _limb(kit: Craft, rng: RandomNumberGenerator, from: Vector3, way: Vector3, long: float, fat: float, level: int, tips: Array[Vector3], tint: Color, spread: float) -> void:
	# It leaves in one direction and bends up towards the light, with a kink here and there.
	var path := [from]
	var radii := [fat]
	var at := from
	var steps := 5 if level < 2 else 3
	var turn_to := way
	for i in steps:
		turn_to = (turn_to + Vector3(rng.randfn(), rng.randfn() * 0.6 + 0.32, rng.randfn()) * (0.16 + 0.05 * level)).normalized()
		at += turn_to * long / steps
		path.append(at)
		radii.append(fat * lerpf(1.0, 0.56, (i + 1.0) / steps))
	kit.pole("bark", path, radii, [10, 8, 6, 4][level], tint)
	if level == 3:
		tips.append(at)
		return
	if level > 0:
		tips.append(path[steps - 1])
	var sons := 3 if level < 2 else 4
	var first := rng.randf() * TAU
	for i in sons:
		var place: Vector3 = path[steps] if i < 2 else path[steps - 1 - (i % 2)]
		var side := turn_to.cross(Vector3.UP if absf(turn_to.y) < 0.95 else Vector3.RIGHT).normalized().rotated(turn_to, first + TAU * i / sons)
		var next := (turn_to + side * rng.randf_range(0.60, 1.05)).normalized()
		# The crown keeps to its width.
		var out := Vector2(place.x, place.z).length() / spread
		next = (next - Vector3(place.x, 0, place.z).normalized() * maxf(out - 0.75, 0.0) * 1.6).normalized()
		_limb(kit, rng, place, next, long * rng.randf_range(0.52, 0.72), fat * rng.randf_range(0.46, 0.58), level + 1, tips, tint, spread)


static func _leaves(p: Dictionary, tips: Array[Vector3], fork: Vector3, rng: RandomNumberGenerator) -> MultiMesh:
	var tall: float = p.get("tall", 7.0)
	var spread: float = p.get("spread", 3.0)
	var per := clampi(4200 / maxi(tips.size(), 1), 8, 40)
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 0.58
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = card
	many.instance_count = tips.size() * per
	var core := Vector3(fork.x, tall * 0.60, fork.z)
	var n := 0
	for tip in tips:
		for i in per:
			var way := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.12, rng.randfn()).normalized()
			var at := tip + way * absf(rng.randfn(0.0, 0.30)) * Vector3(1.0, 0.62, 1.0) * spread * 0.42
			var facing := (way + Vector3(rng.randfn(), rng.randfn() + 0.3, rng.randfn()) * 0.6).normalized()
			var basis := Basis.looking_at(facing, Vector3(0.1, 1.0, 0.05).normalized()).rotated(facing, rng.randf() * TAU)
			many.set_instance_transform(n, Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.62, 1.10)), at))
			var out := ((at - core).normalized() * 0.75 + way * 0.40 + Vector3(0, 0.22, 0)).normalized()
			many.set_instance_custom_data(n, Color(out.x * 0.5 + 0.5, out.y * 0.5 + 0.5, out.z * 0.5 + 0.5, rng.randf() * 0.999))
			var depth := clampf(((at - core) / Vector3(spread, tall * 0.36, spread)).length(), 0.0, 1.0)
			var light := lerpf(0.46, 1.08, depth) * rng.randf_range(0.84, 1.12)
			many.set_instance_color(n, Color(light, light * rng.randf_range(0.96, 1.03), light * 0.96))
			n += 1
	return many


# ---------------------------------------------------------------- grass and weeds

## [place, picture, height, width, colour, how much it moves, turn, hangs]
class Bed:
	var rows: Array[Array] = []

	func plant(at: Vector3, picture: int, tall: float, wide: float, shade: Color, turn: float, moves := 0.8, hangs := false) -> void:
		rows.append([at, picture, tall, wide, shade, turn, moves, hangs])

	func lay(parent: Node3D, title: String, card: Mesh, rng: RandomNumberGenerator, far: float) -> void:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.use_colors = true
		many.mesh = card
		many.instance_count = rows.size()
		for i in rows.size():
			var r := rows[i]
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r[5]).scaled_local(Vector3(r[3], r[2], r[3])), r[0]))
			many.set_instance_color(i, r[4])
			many.set_instance_custom_data(i, Color((float(r[1]) + 0.5) / 8.0, rng.randf(), r[6], 1.0 if r[7] else 0.0))
		var all := MultiMeshInstance3D.new()
		all.name = title
		all.multimesh = many
		all.material_override = Looks.of("tufts")
		all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			all.visibility_range_end = far
		parent.add_child(all)


## `count` upright cards crossing in the middle, 1 wide and 1 tall, standing on the origin; or hanging
## from it.
static func _cards(count: int, hangs := false) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in count:
		var turn := PI * i / count
		var way := Vector3(cos(turn), 0, sin(turn)) * 0.5
		var out := Vector3(-sin(turn), 0, cos(turn))
		var n := points.size()
		var low := -1.0 if hangs else 0.0
		points.append_array([-way + Vector3(0, low + 1.0, 0), way + Vector3(0, low + 1.0, 0), way + Vector3(0, low, 0), -way + Vector3(0, low, 0)])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		for k in 4:
			normals.append(out)
			colors.append(Color.WHITE)
		indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _free(p: Vector2) -> bool:
	return not CLEAR.any(func(c: Array) -> bool: return p.distance_to(Vector2(c[0], c[1])) < float(c[2]))


static func _grass(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1410
	var bed := Bed.new()
	# In the lanes only where wall and ground meet, in patches, and greener by the drain.
	for lane: Array in Ground.LANES:
		var r := Ground._rect(lane)
		var around := (r.size.x + r.size.y) * 2.0
		for i in int(around * 9.0):
			var u := rng.randf() * around
			var p := r.position
			if u < r.size.x:
				p += Vector2(u, 0)
			elif u < r.size.x + r.size.y:
				p += Vector2(r.size.x, u - r.size.x)
			elif u < r.size.x * 2.0 + r.size.y:
				p += Vector2(u - r.size.x - r.size.y, r.size.y)
			else:
				p += Vector2(0, u - r.size.x * 2.0 - r.size.y)
			p += (r.get_center() - p).normalized() * absf(rng.randfn(0.0, 0.07))
			# The lanes overlap: what is an edge of the one may be the middle of the other.
			if Ground._to_wall(p) > 0.22 or not _free(p):
				continue
			var patch := sin(p.x * 1.3 + 2.0) * sin(p.y * 0.9) + 0.5 * sin(p.x * 3.7 - p.y * 2.9)
			if patch + rng.randf_range(-0.5, 0.5) < 0.30:
				continue
			var damp := Ground._to_drain(p) < 0.8
			var picture: int = [Tuft.FRESH, Tuft.MIXED, Tuft.BROAD, Tuft.FRESH][rng.randi() % 4] if damp else [Tuft.DRY, Tuft.DRY, Tuft.MIXED, Tuft.SEEDING, Tuft.BROAD, Tuft.DRY][rng.randi() % 6]
			var tall := rng.randf_range(0.10, 0.27) * (1.25 if picture == Tuft.SEEDING else 1.0)
			var shade := rng.randf_range(0.55, 0.92)
			bed.plant(Vector3(p.x, Ground.height(p) - 0.012, p.y), picture, tall, tall * rng.randf_range(0.9, 1.3), Color(shade, shade * 0.97, shade * 0.88), rng.randf() * TAU, 0.5)
	# The open ground: thin where people and wheels go, thicker towards the edges and round the trunks.
	var open := Ground._rect(Ground.OPEN)
	for i in 5200:
		var p := open.position + Vector2(rng.randf(), rng.randf()) * open.size
		if not _free(p):
			continue
		var bare := smoothstep(0.05, 0.6, Ground._worn(p))
		var thick := 0.32 + 0.5 * sin(p.x * 0.8 + 1.0) * sin(p.y * 0.7) + 0.25 * sin(p.x * 2.3 - p.y * 1.7) + 0.55 * smoothstep(24.0, 30.0, p.x) + 0.6 * exp(-p.distance_to(Vector2(24.6, -24.4)) / 1.2) - 0.55 * exp(-pow(p.distance_to(Vector2(21.0, -18.5)) / 3.4, 2.0))
		if rng.randf() > thick * (1.0 - bare):
			continue
		var kind := rng.randf()
		var picture: int = Tuft.DRY if kind < 0.52 else (Tuft.MIXED if kind < 0.74 else (Tuft.SEEDING if kind < 0.90 else (Tuft.BROAD if kind < 0.955 else Tuft.WOODY)))
		var tall := rng.randf_range(0.10, 0.30) * (1.35 if picture in [Tuft.SEEDING, Tuft.WOODY] else 1.0)
		var shade := rng.randf_range(0.62, 1.0)
		bed.plant(Vector3(p.x, Ground.height(p) - 0.015, p.y), picture, tall, tall * rng.randf_range(0.9, 1.35), Color(shade, shade * 0.96, shade * 0.84), rng.randf() * TAU)
	# Thorny scrub further out.
	for i in 70:
		var p := Vector2(rng.randf_range(25.8, 44.0), rng.randf_range(-36.0, -4.0))
		var tall := rng.randf_range(0.5, 1.15)
		var shade := rng.randf_range(0.6, 0.9)
		bed.plant(Vector3(p.x, -0.15, p.y), Tuft.SCRUB if i % 3 > 0 else Tuft.WOODY, tall, tall * 1.25, Color(shade, shade, shade * 0.86), rng.randf() * TAU, 0.3)
	bed.lay(parent, "Grass", _cards(2), rng, 0.0)

	# Seeds that the wind has carried up onto the walls.
	var high := Bed.new()
	for w: Array in [[Vector3(-8.12, 2.52, 8.5), Vector3(0, 0, 1.4)], [Vector3(-11.2, 2.02, -1.5), Vector3(0, 0, 2.0)], [Vector3(-9.5, 2.22, 0.6), Vector3(1.4, 0, 0)], [Vector3(-9.5, 2.22, -3.6), Vector3(1.4, 0, 0)], [Vector3(-8.12, 2.42, -4.6), Vector3(0, 0, 0.9)],
			[Vector3(-4.72, 2.72, -1.5), Vector3(0, 0, 3.0)], [Vector3(3.8, 2.52, -24.75), Vector3(1.6, 0, 0)], [Vector3(12.5, 2.52, -24.75), Vector3(1.9, 0, 0)], [Vector3(-4.7, 2.82, -22.0), Vector3(0, 0, 2.7)], [Vector3(4.75, 3.62, 0.0), Vector3(0, 0, 4.2)]]:
		for i in 7:
			var tall := rng.randf_range(0.12, 0.30)
			var shade := rng.randf_range(0.6, 0.95)
			var at: Vector3 = w[0] + (w[1] as Vector3) * rng.randf_range(-1.0, 1.0) + Vector3(rng.randf_range(-0.08, 0.08), -0.035, rng.randf_range(-0.08, 0.08))
			high.plant(at, [Tuft.DRY, Tuft.DRY, Tuft.SEEDING, Tuft.MIXED, Tuft.WOODY][rng.randi() % 5], tall, tall * 1.1, Color(shade, shade * 0.97, shade * 0.86), rng.randf() * TAU, 1.0)
	high.lay(parent, "GrassOnWalls", _cards(2), rng, 40.0)


## Where a wall has shade and some water, something climbs over it.
static func _creepers(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bed := Bed.new()
	# [from, to, out of the wall, how thick]
	for w: Array in [[Vector3(1.8, 3.30, -10.355), Vector3(5.2, 3.30, -10.355), Vector3(0, 0, -1), 1.0], [Vector3(-10.955, 2.02, -3.2), Vector3(-10.955, 2.02, -1.4), Vector3(1, 0, 0), 0.8],
			[Vector3(-4.955, 2.72, -4.3), Vector3(-4.955, 2.72, -3.1), Vector3(-1, 0, 0), 0.7], [Vector3(5.6, 2.62, -20.835), Vector3(7.8, 2.62, -20.835), Vector3(0, 0, -1), 0.9]]:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var out: Vector3 = w[2]
		for i in int(a.distance_to(b) * 13.0 * float(w[3])):
			var u := rng.randf()
			var middle := 1.0 - absf(u * 2.0 - 1.0)
			var tall := rng.randf_range(0.45, 0.95) * (0.5 + 0.8 * middle)
			var at := a.lerp(b, u) + out * rng.randf_range(0.02, 0.13) + Vector3(0, rng.randf_range(-0.55, 0.05) * middle, 0)
			var shade := rng.randf_range(0.50, 0.95)
			bed.plant(at, Tuft.CREEPER, tall, tall * rng.randf_range(0.8, 1.2), Color(shade, shade, shade * 0.9), atan2(out.x, out.z) + rng.randf_range(-0.35, 0.35), 0.5, true)
		# Over the top of the wall.
		for i in int(a.distance_to(b) * 7.0):
			var at := a.lerp(b, rng.randf()) - out * rng.randf_range(-0.05, 0.30)
			var tall := rng.randf_range(0.16, 0.34)
			bed.plant(at + Vector3(0, -0.04, 0), Tuft.BROAD, tall, tall * 1.5, Color(0.72, 0.76, 0.60), rng.randf() * TAU, 0.4)
	bed.lay(parent, "Creepers", _cards(1, true), rng, 50.0)


## Old oil tins and cracked pots with something green in them.
static func _in_tins(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var kit := Craft.new(909)
	var bed := Bed.new()
	var paints: Array = [Color(0.055, 0.12, 0.13), Color(0.24, 0.045, 0.030), Color(0.34, 0.20, 0.05), Color(0.10, 0.14, 0.07)]
	for t: Array in [[-6.15, 0.32, -13.72, 0], [-6.98, 0.32, -13.75, 1], [-5.42, 0.32, -6.32, 0], [0.18, 0.28, -10.34, 1], [2.42, -0.06, -14.12, 1], [-8.0, -0.06, -7.55, 1],
			[4.72, 3.60, 2.7, 0], [4.76, 3.60, 3.2, 1], [4.70, 3.60, -3.6, 0], [2.4, 0.05, 4.12, 0], [-4.12, 0.05, 1.05, 1], [6.2, -0.06, -24.35, 1], [15.4, -0.06, -24.5, 0]]:
		var at := Vector3(t[0], t[1], t[2])
		var top := 0.21
		kit.set_at(Craft.place(at.x, at.y, at.z, Vector3(0, rng.randf_range(-20, 20), 0)), func() -> void:
			if t[3] == 0:
				kit.box("gloss", Vector3(0, 0.10, 0), Vector3(0.19, 0.20, 0.19), paints[rng.randi() % 4], Vector3.ZERO, 0.008)
				kit.box("rust", Vector3(0, 0.198, 0), Vector3(0.193, 0.008, 0.193))
				kit.box("dung", Vector3(0, 0.196, 0), Vector3(0.175, 0.016, 0.175), Color(0.62, 0.52, 0.42))
			else:
				kit.turned("clay", Transform3D.IDENTITY, [[0.0, 0.0], [0.075, 0.0], [0.115, 0.17], [0.128, 0.175], [0.130, 0.205], [0.112, 0.206], [0.104, 0.18], [0.0, 0.18]], 20)
				kit.turned("dung", Craft.place(0, 0.185, 0), [[0.108, 0.0], [0.0, 0.010]], 14, Color(0.62, 0.52, 0.42)))
		for i in 5:
			var tall := rng.randf_range(0.24, 0.42)
			var shade := rng.randf_range(0.65, 1.0)
			bed.plant(at + Vector3(rng.randf_range(-0.04, 0.04), top - 0.02, rng.randf_range(-0.04, 0.04)), Tuft.BROAD if i < 3 else Tuft.WOODY, tall, tall * 1.1, Color(shade * 0.92, shade, shade * 0.80), rng.randf() * TAU, 0.6)
	kit.hang(parent, "Tins")
	bed.lay(parent, "InTins", _cards(2), rng, 40.0)


static func _stones(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var kit := Craft.new(34)
	kit.lump("stone", Vector3.ZERO, Vector3(1.0, 0.62, 0.8), Color.WHITE, 7, 0.10)
	var spots: Array[Transform3D] = []
	var tries := 0
	while spots.size() < 620 and tries < 9000:
		tries += 1
		var p: Vector2
		if tries % 5 < 2:
			var lane: Array = Ground.LANES[rng.randi() % Ground.LANES.size()]
			p = Ground._rect(lane).position + Vector2(rng.randf(), rng.randf()) * Ground._rect(lane).size
			if rng.randf() > 1.25 * exp(-Ground._to_wall(p) / 0.22):
				continue
		else:
			p = Ground._rect(Ground.OPEN).position + Vector2(rng.randf(), rng.randf()) * Ground._rect(Ground.OPEN).size
		if not _free(p) and rng.randf() < 0.7:
			continue
		var big := 0.012 + 0.055 * pow(rng.randf(), 4.0)
		spots.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))).scaled(Vector3.ONE * big * 2.0), Vector3(p.x, Ground.height(p) + big * 0.15, p.y)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = kit.meshes()["stone"]
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		var tone := rng.randf_range(0.42, 0.85)
		many.set_instance_color(i, Color(tone, tone * 0.88, tone * 0.72))
	var all := MultiMeshInstance3D.new()
	all.name = "Stones"
	all.multimesh = many
	all.material_override = Looks.of("stone")
	all.visibility_range_end = 45.0
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(all)
