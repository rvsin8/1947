extends RefCounted
## What makes the plain house fronts a street in Lahore: painted and panelled doors in carved frames,
## shutters, screens and curtains at the windows, a bay window of pierced wood over the bend, spouts,
## lamp niches, and electric wires from pole to pole.
##
## A front is one side of a house: [middle of the house on the plan, its turn, its size, the side].

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")
const Marks := preload("res://scripts/world/detail/marks.gd")
const MeshKit := preload("res://scripts/core/mesh_kit.gd")
const Solid := preload("res://scripts/world/solid.gd")

const GROUND := -0.10

# Oil paints of the time, as they look after some summers. Colours of vertices are linear light.
const TEAL := Color(0.055, 0.155, 0.142)
const GREEN := Color(0.080, 0.145, 0.062)
const BLUE := Color(0.055, 0.115, 0.185)
const OXBLOOD := Color(0.165, 0.040, 0.026)
const OCHRE := Color(0.330, 0.185, 0.055)
const BARE := Color(0.165, 0.100, 0.055)

const WEST_HOUSE: Array = [Vector2(-11.15, -8.6), 0.0, Vector3(6.2, 3.5, 6.4), MeshKit.RIGHT]
const BEND_HOUSE: Array = [Vector2(-5.58, -16.62), 90.0, Vector3(5.2, 3.0, 5.05), MeshKit.LEFT]
const LANE_HOUSE: Array = [Vector2(2.6, -17.6), 0.0, Vector3(6.2, 3.5, 6.4), MeshKit.FRONT]
const DYERS_WEST: Array = [Vector2(-1.2, -28.0), 270.0, Vector3(6.6, 4.6, 6.8), MeshKit.RIGHT]
const DYERS_LOW: Array = [Vector2(8.05, -27.2), 0.0, Vector3(5.2, 3.0, 5.0), MeshKit.FRONT]
const DYERS_EAST: Array = [Vector2(17.4, -28.0), 0.0, Vector3(6.2, 3.5, 6.4), MeshKit.FRONT]
const DYERS_LONG: Array = [Vector2(12.1, -18.0), 180.0, Vector3(8.8, 3.3, 5.4), MeshKit.FRONT]
const NORTH_ROOMS: Array = [Vector2(0.0, -7.3), 0.0, Vector3(10.4, 3.35, 5.6), MeshKit.FRONT, 0.02]
const SOUTH_ROOMS: Array = [Vector2(0.0, 7.1), 180.0, Vector3(10.4, 3.05, 5.2), MeshKit.FRONT, 0.02]


## The middle of a front, looking straight at it: x across, y up, z out of the wall.
static func front(f: Array) -> Transform3D:
	var size: Vector3 = f[2]
	var foot := GROUND - 0.02 + (float(f[4]) + 0.10 if f.size() > 4 else 0.0)
	var middle := Transform3D(Basis(Vector3.UP, deg_to_rad(f[1])), Vector3(f[0].x, foot + size.y * 0.5, f[0].y))
	return AssetFactory._side(middle, size, f[3])


static func build(parent: Node3D, stage: Node3D) -> void:
	var kit := Craft.new(1849)
	_doors(kit)
	_windows(kit)
	_shop_front(kit)
	_spouts(kit, parent)
	_niches(kit, parent)
	kit.hang(parent, "Fronts")
	var high := Craft.new(1850)
	_upper_rooms(high)
	high.hang(parent, "UpperRooms")
	var poles := Craft.new(1851)
	_wires(poles, parent)
	poles.hang(parent, "Wires")
	_paint_leaves(stage)


# ---------------------------------------------------------------- doors

static func _doors(kit: Craft) -> void:
	for d: Array in [
			[NORTH_ROOMS, 2.0, TEAL, "arch"], [SOUTH_ROOMS, 1.7, BARE, "panels"], [WEST_HOUSE, 0.9, OXBLOOD, "panels"], [BEND_HOUSE, 0.6, BLUE, "arch"],
			[LANE_HOUSE, 0.8, GREEN, "arch"], [DYERS_WEST, 1.4, OCHRE, "panels"], [DYERS_LOW, 0.9, TEAL, "panels"], [DYERS_LONG, 0.4, BLUE, "panels"]]:
		var size: Vector3 = d[0][2]
		var r := AssetFactory._opening_rect(["door", d[1]], size.y)
		kit.set_at(front(d[0]) * Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, r.position.y, 0)), func() -> void:
			_panel_door(kit, r.size, d[2], d[3]))


## Two leaves with raised panels in a carved frame. Stands on the ground in the middle of its opening.
static func _panel_door(kit: Craft, size: Vector2, paint: Color, manner: String) -> void:
	_frame(kit,size,paint,manner)
	_leaves(kit,size,paint,manner)


static func _frame(kit: Craft, size: Vector2, paint: Color, manner: String) -> void:
	var half := size.x * 0.5
	var frame := paint.lerp(BARE, 0.45) * 0.92
	for s: float in [-1.0, 1.0]:
		# The outer frame, in three steps towards the opening.
		kit.box("painted", Vector3(s * (half + 0.075), size.y * 0.5 + 0.02, 0.028), Vector3(0.17, size.y + 0.04, 0.090), frame, Vector3.ZERO, 0.010)
		kit.box("painted", Vector3(s * (half - 0.020), size.y * 0.5, 0.004), Vector3(0.060, size.y, 0.075), frame * 1.10, Vector3.ZERO, 0.008)
		kit.box("painted", Vector3(s * (half + 0.075), 0.10, 0.045), Vector3(0.20, 0.24, 0.115), frame * 0.95, Vector3.ZERO, 0.010)
		# Carved lozenges up the posts.
		var y := 0.42
		while y < size.y - 0.12:
			kit.soft_box("painted", kit.place(s * (half + 0.075), y, 0.072, Vector3(0, 0, 45)), Vector3(0.062, 0.062, 0.020), {"edge": 0.008, "color": frame * 1.22})
			y += 0.155
	kit.box("painted", Vector3(0, size.y + 0.115, 0.045), Vector3(size.x + 0.44, 0.19, 0.125), frame, Vector3.ZERO, 0.012)
	kit.box("painted", Vector3(0, size.y + 0.228, 0.070), Vector3(size.x + 0.54, 0.045, 0.190), frame * 1.12, Vector3.ZERO, 0.010)
	# A row of rosettes over the door, the middle one larger.
	for i in 9:
		var x := (i - 4) * (size.x + 0.22) / 9.0
		var big := 0.066 if i == 4 else 0.046
		_rosette(kit, Vector3(x, size.y + 0.115, 0.108), big, frame * 1.25)
	# Dentils under the cornice.
	for i in 21:
		kit.box("painted", Vector3((i - 10) * (size.x + 0.42) / 21.0, size.y + 0.196, 0.125), Vector3(0.036, 0.022, 0.030), frame * 1.15, Vector3.ZERO, 0.0)

	if manner == "arch":
		# A scalloped arch in front of the leaves.
		_scallops(kit, Vector2(size.x - 0.07, 0.40), Vector3(0, size.y - 0.41, -0.012), frame * 1.05)



static func _leaves(kit: Craft, size: Vector2, paint: Color, manner: String) -> void:
	var head := size.y - (0.05 if manner=="arch" else 0.04)
	var leaf := size.x*0.5 - 0.055
	for s: float in [-1.0, 1.0]:
		var mid := s * (leaf * 0.5 + 0.006)
		kit.box("painted", Vector3(mid, head * 0.5 + 0.045, -0.066), Vector3(leaf, head - 0.06, 0.030), paint * kit.rng.randf_range(0.92, 1.05), Vector3.ZERO, 0.004)
		# Rails and stiles, and a raised panel in each field.
		var rows := [0.05, 0.50, 0.92, 1.40, head - 0.06]
		for x: float in [mid - leaf * 0.5 + 0.038, mid + leaf * 0.5 - 0.038]:
			kit.box("painted", Vector3(x, head * 0.5 + 0.045, -0.046), Vector3(0.076, head - 0.06, 0.030), paint * kit.rng.randf_range(0.94, 1.06), Vector3.ZERO, 0.005)
		for y: float in rows:
			kit.box("painted", Vector3(mid, clampf(y, 0.10, head - 0.06), -0.047), Vector3(leaf - 0.09, 0.085, 0.029), paint * kit.rng.randf_range(0.94, 1.06), Vector3.ZERO, 0.005)
		for k in rows.size() - 1:
			var low: float = maxf(rows[k], 0.10) + 0.075
			var high: float = minf(rows[k + 1], head - 0.06) - 0.075
			var tall := high - low
			if tall < 0.08:
				continue
			kit.soft_box("painted", kit.place(mid, (low + high) * 0.5, -0.050), Vector3(leaf - 0.225, tall, 0.026), {"edge": 0.012, "color": paint * 1.05, "grain": Vector3.UP, "shift": Vector2(k * 0.37, s)})
			if k == 1 or k == 3:
				_rosette(kit, Vector3(mid, (low + high) * 0.5, -0.034), 0.055, paint * 1.18)
		# Iron: studs along the rails, a ring to knock with.
		for y: float in [rows[1], rows[2], rows[3]]:
			for i in 4:
				kit.lump("rust", Vector3(mid + (i - 1.5) * (leaf - 0.10) / 3.4, y, -0.030), Vector3(0.020, 0.020, 0.014), Color(0.75, 0.72, 0.70), 6)
	kit.box("painted", Vector3(0.010, head * 0.5 + 0.045, -0.030), Vector3(0.042, head - 0.07, 0.030), paint * 1.08, Vector3.ZERO, 0.007)
	kit.ring("rust", Vector3(-0.10, 1.05, -0.012), Vector3.BACK, 0.042, 0.006, Color(0.9, 0.85, 0.8), 16)
	kit.lump("rust", Vector3(-0.10, 1.095, -0.022), Vector3(0.05, 0.05, 0.03), Color(0.9, 0.85, 0.8), 8)
	# The chain that shuts it from above.
	for i in 7:
		var u := i / 6.0
		kit.ring("rust", Vector3(0.045 + u * 0.06, 1.66 - u * 0.17 - 0.03 * sin(PI * u), -0.012), Vector3(1.0 if i % 2 == 0 else 0.0, 0.0, 0.0 if i % 2 == 0 else 1.0), 0.015, 0.0032, Color(0.8, 0.76, 0.72), 9, 4)


static func _rosette(kit: Craft, at: Vector3, r: float, paint: Color) -> void:
	for i in 8:
		var turn := TAU * i / 8.0
		kit.soft_box("painted", Transform3D(Basis(Vector3.BACK, turn), at + Vector3(cos(turn), sin(turn), 0) * r * 0.60), Vector3(r * 0.62, r * 0.34, r * 0.22), {"edge": r * 0.10, "color": paint})
	kit.lump("painted", at, Vector3(r * 0.5, r * 0.5, r * 0.42), paint * 1.08, 8)


## The spandrel of a cusped arch: a board `size` large whose lower edge is cut in scallops.
static func _scallops(kit: Craft, size: Vector2, foot: Vector3, paint: Color, kind := "painted", deep := 0.026) -> void:
	var steps := 48
	var front_rows := [[], []]
	var under := [[], []]
	for i in steps + 1:
		var u := float(i) / steps * 2.0 - 1.0
		# The big arch, and seven small bites along it that meet in points.
		var arch := pow(maxf(1.0 - pow(absf(u) / 0.96, 2.3), 0.0), 0.62)
		var bite := absf(sin((u * 0.5 + 0.5) * PI * 7.0))
		var y := clampf(arch * 0.80 + 0.13 * bite * smoothstep(1.0, 0.86, absf(u)), 0.0, 0.93) * size.y
		var x := u * size.x * 0.5
		front_rows[0].append(foot + Vector3(x, size.y, 0))
		front_rows[1].append(foot + Vector3(x, y, 0))
		under[0].append(foot + Vector3(x, y, 0))
		under[1].append(foot + Vector3(x, y, -deep))
	kit.sheet(kind, front_rows, paint)
	kit.sheet(kind, under, paint * 0.8)
	# A bead along the cut edge.
	var bead := []
	for p: Vector3 in under[0]:
		bead.append(p + Vector3(0, 0.004, 0.002))
	kit.wire(kind, bead, 0.0085, paint * 1.18, 5)


## The leaves that really open, in lane.gd, get a coat of paint as well.
static func _paint_leaves(stage: Node3D) -> void:
	for d: Array in [[stage.lane.home_door, TEAL], [stage.lane.neighbour_door, OCHRE]]:
		var coat := (Looks.of("painted") as ShaderMaterial).duplicate() as ShaderMaterial
		coat.set_shader_parameter("steady", 1.0)
		coat.set_shader_parameter("paint_all", d[1])
		for part: MeshInstance3D in (d[0] as Node3D).find_children("timber*", "MeshInstance3D", true, false):
			part.material_override = coat


# ---------------------------------------------------------------- windows

static func _windows(kit: Craft) -> void:
	# [front, x, paint, what is behind the bars, how far the shutters stand open (degrees)]
	for w: Array in [
			[NORTH_ROOMS, -1.3, TEAL, "curtain", [168.0, 150.0]], [SOUTH_ROOMS, -1.9, BARE, "screen", [172.0, 165.0]],
			[WEST_HOUSE, -1.5, OXBLOOD, "screen", [160.0, 172.0]], [BEND_HOUSE, -1.3, BLUE, "curtain", [170.0, 158.0]], [LANE_HOUSE, -1.4, GREEN, "blind", [165.0, 172.0]],
			[DYERS_WEST, -1.5, OCHRE, "screen", [170.0, 160.0]], [DYERS_LOW, -1.2, TEAL, "blind", [155.0, 170.0]],
			[DYERS_EAST, 1.6, GREEN, "curtain", [172.0, 164.0]], [DYERS_EAST, -1.4, GREEN, "screen", [166.0, 172.0]],
			[DYERS_LONG, -2.8, BLUE, "curtain", [168.0, 172.0]], [DYERS_LONG, 2.6, BLUE, "blind", [172.0, 160.0]]]:
		var size: Vector3 = w[0][2]
		var r := AssetFactory._opening_rect(["window", w[1]], size.y)
		kit.set_at(front(w[0]) * Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, r.get_center().y, 0)), func() -> void:
			_window(kit, r.size, w[2], w[3], w[4]))


static func _window(kit: Craft, size: Vector2, paint: Color, behind: String, open: Array) -> void:
	var half := size.x * 0.5
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var hinge := Vector3(s * (half + 0.012), 0, 0.030)
		# A leaf reaches from its hinge towards the middle when shut, and lies on the wall when open.
		var turn := deg_to_rad(float(open[i]))
		var along := Vector3(-s * cos(turn), 0, sin(turn))
		kit.set_at(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), hinge), func() -> void:
			_shutter(kit, Vector2(half + 0.004, size.y + 0.02), paint * kit.rng.randf_range(0.9, 1.1)))
	match behind:
		"screen":
			kit.quad("lattice", Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.115)), [Vector3(-half, -size.y * 0.5, 0), Vector3(half, -size.y * 0.5, 0), Vector3(half, size.y * 0.5, 0), Vector3(-half, size.y * 0.5, 0)], paint * 0.95)
		"curtain":
			_curtain(kit, size, [Color(0.36, 0.110, 0.060), Color(0.52, 0.42, 0.25), Color(0.10, 0.15, 0.21)][kit.rng.randi() % 3])
		"blind":
			_blind(kit, Vector2(size.x - 0.06, size.y * 0.62), Vector3(0, size.y * 0.5 - 0.02, -0.105))


## One wooden shutter, hinged at the origin and reaching along +x: two fields of slats in a frame.
static func _shutter(kit: Craft, size: Vector2, paint: Color) -> void:
	for x: float in [0.022, size.x - 0.022]:
		kit.box("painted", Vector3(x, 0, 0), Vector3(0.044, size.y, 0.026), paint, Vector3.ZERO, 0.004)
	for y: float in [-0.5, 0.02, 0.5]:
		kit.box("painted", Vector3(size.x * 0.5, y * (size.y - 0.05), 0), Vector3(size.x - 0.08, 0.050, 0.024), paint * 1.04, Vector3.ZERO, 0.004)
	for k in 2:
		var low := -size.y * 0.5 + 0.055 if k == 0 else 0.05
		var high := -0.012 if k == 0 else size.y * 0.5 - 0.055
		var count := roundi((high - low) / 0.040)
		for i in count:
			var y := lerpf(low, high, (i + 0.5) / count)
			kit.box("painted", Vector3(size.x * 0.5, y, 0), Vector3(size.x - 0.085, 0.040, 0.007), paint * kit.rng.randf_range(0.86, 1.10), Vector3(-38, 0, kit.rng.randf_range(-1.2, 1.2)), 0.0)
	kit.box("rust", Vector3(0.05, size.y * 0.36, 0.015), Vector3(0.11, 0.022, 0.005), Color(0.8, 0.76, 0.72))
	kit.box("rust", Vector3(0.05, -size.y * 0.36, 0.015), Vector3(0.11, 0.022, 0.005), Color(0.8, 0.76, 0.72))


## A cotton curtain on a string, pushed to one side.
static func _curtain(kit: Craft, size: Vector2, color: Color) -> void:
	var top := size.y * 0.5 - 0.13
	kit.slack("rope", Vector3(-size.x * 0.5, top + 0.02, -0.13), Vector3(size.x * 0.5, top + 0.02, -0.13), 0.012, 0.003)
	var rows := []
	for j in 14:
		var v := j / 13.0
		var row := []
		for i in 33:
			var u := i / 32.0
			var fold := sin(u * 40.0 + v * 1.4) * (0.010 + 0.014 * v)
			row.append(Vector3(lerpf(-size.x * 0.5 + 0.01, 0.08 + 0.05 * v, u), lerpf(top + 0.015, -size.y * 0.5 + 0.03, v) + 0.008 * sin(u * 9.0), -0.135 + fold))
		rows.append(row)
	kit.sheet("cloth", rows, color, 0.002)


## A blind of split reeds, tied with string, hanging down from `top`; its lower end is rolled up.
static func _blind(kit: Craft, size: Vector2, top: Vector3) -> void:
	var count := roundi(size.y / 0.0135)
	for i in count:
		var tone := kit.rng.randf_range(0.72, 1.15)
		kit.box("reed", top + Vector3(kit.rng.randf_range(-0.004, 0.004), -(i + 0.5) * size.y / count, kit.rng.randf_range(-0.002, 0.002)), Vector3(size.x, 0.0095, 0.006), Color(tone, tone * 0.96, tone * 0.86), Vector3.ZERO, 0.0)
	kit.pole("reed", [top + Vector3(-size.x * 0.5, -size.y - 0.02, 0.01), top + Vector3(size.x * 0.5, -size.y - 0.025, 0.01)], [0.030, 0.030], 9, Color(0.9, 0.86, 0.76))
	for x: float in [-0.36, 0.0, 0.36]:
		kit.box("rope", top + Vector3(x * size.x, -size.y * 0.5 - 0.02, 0.006), Vector3(0.006, size.y + 0.04, 0.004), Color(0.75, 0.68, 0.58), Vector3.ZERO, 0.0)


# ---------------------------------------------------------------- upstairs

static func _upper_rooms(kit: Craft) -> void:
	# Over the bend, where the lane first leads the eye: a room with a bay window of pierced wood.
	var bend := front(BEND_HOUSE)
	var roof: float = BEND_HOUSE[2].y * 0.5
	kit.set_at(bend * Transform3D(Basis.IDENTITY, Vector3(-0.35, roof, -1.75)), func() -> void:
		_storey(kit, Vector3(3.7, 2.65, 3.1), BLUE, true))
	# Over the green door on the way to the shop.
	var lane := front(LANE_HOUSE)
	kit.set_at(lane * Transform3D(Basis.IDENTITY, Vector3(1.05, LANE_HOUSE[2].y * 0.5, -1.95)), func() -> void:
		_storey(kit, Vector3(3.6, 2.55, 3.3), GREEN, true))
	# The dyers' tall house has its bay window low enough to look up into.
	kit.set_at(front(DYERS_WEST) * Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.62, 0)), func() -> void:
		_bay(kit, Vector2(1.55, 1.45), OCHRE))


## A room on a roof, `size` large, its front wall at +z. Stands on the roof.
static func _storey(kit: Craft, size: Vector3, paint: Color, bay: bool) -> void:
	var hole := Rect2(-0.62, -0.55, 1.24, 1.5)
	var middle := kit.place(0, size.y * 0.5, 0)
	var grids := kit.soft_box("wall", middle, size, {"edge": 0.07, "cell": 0.6, "holes": {MeshKit.FRONT: [hole]}, "skip": [MeshKit.TOP, MeshKit.BOTTOM]})
	var face := AssetFactory._side(middle, size, MeshKit.FRONT)
	kit.reveal("inside", face, hole, 0.30, "dark", grids[MeshKit.FRONT])
	kit.soft_box("earth", kit.place(0, size.y - 0.05, 0), Vector3(size.x - 0.2, 0.14, size.z - 0.2), {"edge": 0.0, "cell": 0.9})
	for side: int in [MeshKit.FRONT, MeshKit.BACK, MeshKit.RIGHT, MeshKit.LEFT]:
		var frame := AssetFactory._side(middle, size, side)
		var wide := size.x if side in [MeshKit.FRONT, MeshKit.BACK] else size.z
		kit.soft_box("parapet", frame * kit.place(0, size.y * 0.5 + 0.16, -0.14), Vector3(wide, 0.46, 0.28), {"edge": 0.10, "cell": 0.42})
		# A cornice of bricks set on their corners.
		var x := -wide * 0.5
		while x < wide * 0.5:
			kit.soft_box("band", frame * kit.place(x + 0.05, size.y * 0.5 - 0.10, 0.0, Vector3(0, 45, 0)), Vector3(0.105, 0.070, 0.105), {"edge": 0.008, "color": kit.vary(0.14)})
			x += 0.152
		for y: float in [-0.035, -0.165]:
			kit.soft_box("band", frame * kit.place(0, size.y * 0.5 + y, 0.0), Vector3(wide + 0.06, 0.052, 0.13 + 0.05 * (y + 0.165) / 0.13), {"edge": 0.008, "cell": 1.0, "grain": Vector3.RIGHT})
	if bay:
		kit.set_at(face * Transform3D(Basis.IDENTITY, Vector3(0, -0.58, 0)), func() -> void:
			_bay(kit, Vector2(1.7, 1.55), paint))


## A bay window standing out of the wall, its floor at y = 0: brackets, a carved apron, slim posts with
## scalloped arches between them, pierced screens below and shutters above, and a curved roof.
static func _bay(kit: Craft, size: Vector2, paint: Color) -> void:
	var deep := 0.62
	var half := size.x * 0.5
	var dark := paint.lerp(BARE, 0.55)
	# Brackets like horses' necks.
	for s: float in [-1.0, -0.33, 0.33, 1.0]:
		var path := []
		var fat := []
		for i in 9:
			var u := i / 8.0
			path.append(Vector3(s * (half - 0.10), -0.52 + 0.46 * pow(u, 1.5), 0.02 + (deep - 0.07) * pow(u, 0.62)))
			fat.append(0.036 + 0.018 * sin(PI * u))
		kit.pole("painted", path, fat, 7, dark)
		kit.lump("painted", Vector3(s * (half - 0.10), -0.53, 0.045), Vector3(0.085, 0.11, 0.085), dark * 1.1, 8)
	kit.box("painted", Vector3(0, -0.025, deep * 0.5), Vector3(size.x + 0.10, 0.06, deep + 0.06), dark, Vector3.ZERO, 0.010)
	kit.box("painted", Vector3(0, 0.012, deep * 0.5), Vector3(size.x + 0.16, 0.022, deep + 0.11), dark * 1.15, Vector3.ZERO, 0.006)
	# The roof: a shallow curve with a small overhang and a scalloped fringe.
	var rows := []
	for j in 9:
		var v := j / 8.0
		var row := []
		for i in 13:
			var u := i / 12.0 * 2.0 - 1.0
			row.append(Vector3(u * (half + 0.16 - 0.10 * sin(v * PI * 0.5)), size.y + 0.03 + 0.24 * sin(v * PI * 0.5) * (1.0 - 0.25 * u * u), deep + 0.17 - (deep + 0.17) * v))
		rows.append(row)
	rows.reverse()
	kit.sheet("painted", rows, paint * 0.95, 0.02)
	for s: float in [-1.0, 1.0]:
		kit.quad("painted", Transform3D.IDENTITY, [Vector3(s * (half + 0.11), size.y + 0.02, 0.0 if s < 0.0 else deep + 0.12), Vector3(s * (half + 0.11), size.y + 0.02, deep + 0.12 if s < 0.0 else 0.0),
				Vector3(s * (half + 0.08), size.y + 0.17, deep * 0.55), Vector3(s * (half + 0.06), size.y + 0.21, 0.0 if s < 0.0 else 0.0)], paint * 0.9)
	kit.box("painted", Vector3(0, size.y + 0.012, deep * 0.5), Vector3(size.x + 0.20, 0.05, deep + 0.14), dark, Vector3.ZERO, 0.010)
	for i in 13:
		var x := (i - 6) * (size.x + 0.18) / 13.0
		kit.lump("painted", Vector3(x, size.y - 0.045, deep + 0.075), Vector3(0.075, 0.10, 0.018), paint * 1.1, 8)
	# Front and two sides: three fields and one field.
	var faces: Array = [[Transform3D(Basis.IDENTITY, Vector3(0, 0, deep)), size.x, 3]]
	for s: float in [-1.0, 1.0]:
		faces.append([Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * half, 0, deep * 0.5)), deep, 1])
	for f: Array in faces:
		var wide: float = f[1]
		var fields: int = f[2]
		kit.set_at(f[0], func() -> void:
			for i in fields + 1:
				var x := (float(i) / fields - 0.5) * wide
				kit.turned("painted", kit.place(x, 0.03, 0), [[0.0, 0.0], [0.040, 0.0], [0.042, 0.05], [0.026, 0.07], [0.033, 0.13], [0.024, 0.22], [0.022, 0.60], [0.024, size.y * 0.72], [0.034, size.y * 0.77], [0.040, size.y * 0.80], [0.036, size.y - 0.02], [0.0, size.y - 0.02]], 9, dark * 1.12)
			kit.box("painted", Vector3(0, 0.57, 0.004), Vector3(wide, 0.050, 0.055), dark * 1.12, Vector3.ZERO, 0.006)
			for i in fields:
				var one := wide / fields
				var x := (i + 0.5) * one - wide * 0.5
				# Below: a carved board and a pierced screen.
				kit.box("painted", Vector3(x, 0.115, -0.004), Vector3(one - 0.05, 0.16, 0.020), paint, Vector3.ZERO, 0.006)
				_rosette(kit, Vector3(x, 0.115, 0.010), 0.055, paint * 1.2)
				kit.quad("lattice", Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), [Vector3(-one * 0.5, 0.20, 0), Vector3(one * 0.5, 0.20, 0), Vector3(one * 0.5, 0.55, 0), Vector3(-one * 0.5, 0.55, 0)], paint * 1.05)
				_scallops(kit, Vector2(one - 0.04, 0.30), Vector3(x, size.y - 0.32, 0.004), paint * 1.08, "painted", 0.018)
				# Above: shut on one side, a shutter ajar on the other.
				if (i + fields) % 2 == 0:
					kit.set_at(kit.place(x - one * 0.5 + 0.03, 0.60 + (size.y - 0.62) * 0.5, -0.03), func() -> void:
						_shutter(kit, Vector2(one - 0.06, size.y - 0.66), paint * 0.92)))
	kit.box("dark", Vector3(0, size.y * 0.5, 0.03), Vector3(size.x - 0.1, size.y - 0.1, 0.02))


# ---------------------------------------------------------------- the shop

## A striped awning over the counter, held up by two thin poles.
static func _shop_front(kit: Craft) -> void:
	kit.set_at(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(7.66, 0, -12.2)), func() -> void:
		var wide := 3.0
		var rows := []
		for j in 11:
			var v := j / 10.0
			var row := []
			for i in 41:
				var u := i / 40.0 - 0.5
				var sag := 0.055 * sin(PI * v) * (0.7 + 0.3 * cos(u * TAU * 2.0))
				row.append(Vector3(u * wide, lerpf(2.74, 2.36, v) - sag, 0.02 + 0.92 * v))
			rows.append(row)
		kit.sheet("awning", rows, Color(0.200, 0.045, 0.032), 0.004)
		var fringe := []
		for j in 3:
			var row := []
			for i in 81:
				var u := i / 80.0 - 0.5
				var bite := absf(sin(u * PI * 15.0))
				row.append(Vector3(u * wide, 2.36 - j * 0.5 * (0.10 + 0.05 * bite), 0.94 + 0.010 * sin(u * 31.0) * j))
			fringe.append(row)
		kit.sheet("awning", fringe, Color(0.185, 0.040, 0.030), 0.003)
		kit.rod("reed", Vector3(-wide * 0.5 - 0.05, 2.365, 0.935), Vector3(wide * 0.5 + 0.05, 2.365, 0.935), 0.016, Color(0.62, 0.56, 0.48), 7)
		for s: float in [-1.0, 1.0]:
			kit.rod("reed", Vector3(s * (wide * 0.5 - 0.02), 2.36, 0.93), Vector3(s * (wide * 0.5 - 0.10), 1.72, 0.03), 0.014, Color(0.62, 0.56, 0.48), 7))


# ---------------------------------------------------------------- walls

## Spouts of half-round tile that carry the rain off the roofs, and what they have left on the walls.
static func _spouts(kit: Craft, parent: Node3D) -> void:
	for s: Array in [[LANE_HOUSE, -2.5, 0.0], [LANE_HOUSE, 2.55, 0.0], [WEST_HOUSE, 2.3, 0.0], [WEST_HOUSE, -2.7, 0.0], [NORTH_ROOMS, -3.9, 0.0], [NORTH_ROOMS, 4.0, 0.0],
			[SOUTH_ROOMS, 3.6, 0.0], [SOUTH_ROOMS, -3.9, 0.0], [DYERS_LONG, -1.3, 0.0], [DYERS_LONG, 3.8, 0.0], [DYERS_WEST, 2.6, 0.0], [DYERS_EAST, 0.2, 0.0]]:
		var f := front(s[0])
		var y: float = s[0][2].y * 0.5 + 0.10
		var x: float = s[1]
		kit.set_at(f * Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(x, y, 0)), func() -> void:
			var rows := []
			for j in 6:
				var row := []
				for i in 9:
					var turn := PI + PI * i / 8.0
					row.append(Vector3(cos(turn) * 0.070, sin(turn) * 0.062, 0.52 - j * 0.13))
				rows.append(row)
			kit.sheet("clay", rows, Color(0.78, 0.72, 0.68), 0.014))
		Marks.on_wall(parent, "streaks", f, Vector2(x, y - 1.02), Vector2(0.62, 1.9), 0.85)


## Small arched niches for an oil lamp, black with its soot. The wall stays whole: the hollow is dark
## clay inside a raised rim.
static func _niches(kit: Craft, parent: Node3D) -> void:
	var walls: Array = [
		[front(NORTH_ROOMS), 0.62, 1.50 - 1.675], [front(NORTH_ROOMS), 3.30, 1.50 - 1.675], [front(SOUTH_ROOMS), 0.45, 1.46 - 1.525],
		[front(WEST_HOUSE), -0.10, 1.52 - 1.75], [front(BEND_HOUSE), -0.38, 1.50 - 1.5], [front(LANE_HOUSE), -0.35, 1.52 - 1.75],
		[front(DYERS_LONG), -0.90, 1.45 - 1.65], [front(DYERS_LOW), -0.20, 1.45 - 1.5],
		# Inside the neighbour's room, beside the door.
		[Transform3D(Basis(Vector3.UP, 0.0), Vector3(-10.4, 0.0, 2.47)), 0.0, 1.42],
	]
	for w: Array in walls:
		var f: Transform3D = w[0]
		kit.set_at(f * Transform3D(Basis.IDENTITY, Vector3(w[1], w[2], 0.0)), func() -> void:
			var rim := []
			var inside: Array = [[], []]
			for i in 17:
				var u := i / 16.0
				# Up the left side, over a pointed arch, down the right.
				var x := -0.105 * cos(PI * clampf((u - 0.25) / 0.5, 0.0, 1.0))
				var y := 0.0
				if u < 0.25:
					y = u / 0.25 * 0.17
				elif u > 0.75:
					y = (1.0 - u) / 0.25 * 0.17
				else:
					y = 0.17 + 0.125 * pow(sin(PI * (u - 0.25) / 0.5), 0.75)
				rim.append(Vector3(x, y, 0.012))
				inside[0].append(Vector3(x, y, 0.016))
				inside[1].append(Vector3(x * 0.2, minf(y, 0.02), 0.016))
			kit.wire("parapet", rim, 0.024, Color(1.04, 1.0, 0.96), 7)
			kit.sheet("dark", inside, Color(1.5, 1.3, 1.1))
			kit.box("parapet", Vector3(0, -0.012, 0.045), Vector3(0.30, 0.032, 0.105), Color(0.96, 0.92, 0.88), Vector3.ZERO, 0.010)
			_oil_lamp(kit, Vector3(0.012, 0.004, 0.055)))
		Marks.on_wall(parent, "soot", f, Vector2(w[1], float(w[2]) + 0.56), Vector2(0.52, 0.86), 0.85)


## A little clay dish with a wick.
static func _oil_lamp(kit: Craft, at: Vector3) -> void:
	kit.turned("clay", Transform3D(Basis.IDENTITY, at), [[0.0, 0.0], [0.020, 0.0], [0.040, 0.014], [0.044, 0.022], [0.038, 0.020], [0.018, 0.008], [0.0, 0.007]], 14)
	kit.rod("matt", at + Vector3(0.022, 0.012, 0.012), at + Vector3(0.044, 0.026, 0.022), 0.003, Color(0.10, 0.08, 0.06), 5)


# ---------------------------------------------------------------- wires

const POLES: Array = [Vector3(-7.66, GROUND, 7.30), Vector3(-7.60, GROUND, -11.70), Vector3(6.02, GROUND, -13.86), Vector3(-3.95, GROUND, -20.20), Vector3(13.4, GROUND, -20.95)]


## Wooden poles with iron arms and white insulators, and the wires between them and into the houses.
static func _wires(kit: Craft, parent: Node3D) -> void:
	var heads: Array = []
	for i in POLES.size():
		# At the second storey the two crossarms must clear the roof
		# and the open window. Keep the entire run above both children.
		var tall := 6.82 if i in [1,2] else 5.6
		var foot: Vector3 = POLES[i]
		var lean := Vector3([0.05, -0.04, 0.03, 0.05, -0.03][i], 0, [0.03, 0.04, -0.02, 0.03, 0.02][i])
		kit.pole("beam", [foot - Vector3(0, 0.2, 0), foot + Vector3(0, tall * 0.5, 0) + lean, foot + Vector3(0, tall, 0) + lean * 2.0], [0.088, 0.074, 0.060], 10, Color(0.86, 0.84, 0.84))
		Solid.post(parent, foot, 0.10, 2.4)
		var top := foot + Vector3(0, tall - 0.28, 0) + lean * 1.9
		var across := Vector3(1, 0, 0) if i in [0] else (Vector3(0.72, 0, 0.69) if i == 1 else Vector3(0, 0, 1))
		if i == 3:
			across = Vector3(0.7, 0, -0.7)
		var ends := []
		for level in 2:
			var arm := top - Vector3(0, level * 0.42, 0)
			kit.rod("rust", arm - across * 0.42, arm + across * 0.42, 0.018, Color(0.8, 0.78, 0.76))
			for s: float in [-1.0, 1.0]:
				var at := arm + across * s * 0.36
				_insulator(kit, at)
				ends.append(at + Vector3(0, 0.085, 0))
			kit.rod("rust", arm - across * 0.30, arm - Vector3(0, 0.24, 0), 0.010, Color(0.8, 0.78, 0.76))
		heads.append(ends)
		# A tin plate, the bands round the pole, and a foot of brick.
		kit.box("matt", foot + Vector3(0, 1.92, 0) + across.cross(Vector3.UP) * 0.085, Vector3(0.11, 0.15, 0.004), Color(0.42, 0.10, 0.07), Vector3(0, rad_to_deg(atan2(across.cross(Vector3.UP).x, across.cross(Vector3.UP).z)), 2))
		for y: float in [1.6, 3.4]:
			kit.ring("rust", foot + Vector3(0, y, 0) + lean * y / tall * 2.0, Vector3.UP, 0.082, 0.007, Color(0.7, 0.68, 0.66), 14)
	var black := Color(0.075, 0.068, 0.062)
	for run: Array in [[0, 1, 0.34], [1, 2, 0.26], [1, 3, 0.18], [3, 4, 0.34]]:
		for w in 4:
			kit.slack("matt", heads[run[0]][w], heads[run[1]][w], float(run[2]) + 0.05 * (w % 3), 0.008, black, 18)
	# From the pole at the bend over the wall into the courtyard, and down to the radio.
	var into := Vector3(-4.75, 3.62, -5.35)
	_bracket(kit, into, Vector3.LEFT)
	kit.slack("matt", heads[1][1], into + Vector3(-0.16, 0.09, 0), 0.16, 0.005, black)
	kit.slack("matt", heads[1][3], into + Vector3(-0.16, 0.09, 0.05), 0.20, 0.005, black)
	var brown := Color(0.20, 0.13, 0.085)
	var clip := func(path: Array) -> void:
		kit.wire("matt", path, 0.0065, brown, 5)
		for i in path.size() - 1:
			var long: float = path[i].distance_to(path[i + 1])
			for k in int(long / 0.45):
				kit.box("matt", (path[i] as Vector3).lerp(path[i + 1], (k + 0.5) / int(long / 0.45)), Vector3(0.022, 0.022, 0.022), Color(0.72, 0.68, 0.60))
	clip.call([Vector3(-4.70, 3.60, -5.30), Vector3(-4.42, 3.16, -4.48), Vector3(4.40, 3.13, -4.48), Vector3(4.475, 3.12, -4.40)])
	clip.call([Vector3(4.475, 3.12, -4.40), Vector3(4.478, 3.02, -1.42), Vector3(4.478, 1.18, -1.42), Vector3(4.55, 1.13, -1.27)])
	# To the shop, and to the house at the bend.
	_bracket(kit, Vector3(7.64, 3.05, -13.75), Vector3.LEFT)
	kit.slack("matt", heads[2][2], Vector3(7.50, 3.14, -13.75), 0.10, 0.005, black)
	_bracket(kit, Vector3(-3.6, 2.72, -13.98), Vector3.BACK)
	kit.slack("matt", heads[1][0], Vector3(-3.6, 2.81, -13.84), 0.16, 0.005, black)


static func _insulator(kit: Craft, at: Vector3) -> void:
	kit.rod("rust", at, at + Vector3(0, 0.05, 0), 0.006)
	kit.turned("gloss", Transform3D(Basis.IDENTITY, at + Vector3(0, 0.022, 0)), [[0.0, 0.0], [0.026, 0.0], [0.030, 0.012], [0.022, 0.026], [0.027, 0.036], [0.019, 0.052], [0.015, 0.060], [0.021, 0.070], [0.012, 0.080], [0.0, 0.082]], 10, Color(0.84, 0.82, 0.76))


static func _bracket(kit: Craft, at: Vector3, out: Vector3) -> void:
	kit.rod("rust", at, at + out * 0.17, 0.012, Color(0.8, 0.78, 0.76))
	kit.rod("rust", at - Vector3(0, 0.16, 0), at + out * 0.13, 0.009, Color(0.8, 0.78, 0.76))
	_insulator(kit, at + out * 0.15)
