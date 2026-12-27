extends RefCounted
## Shapes for the lane, the corner shop and what people carry: the second half of AssetFactory's
## catalogue. Every asset faces +z and stands on y = 0 unless it says otherwise. Lengths in metres.

const MeshKit := preload("res://scripts/core/mesh_kit.gd")


## Builds `asset` into `kit`; false if this file does not know it.
static func shape(kit: MeshKit, asset: String, p: Dictionary) -> bool:
	match asset:
		"door_leaf":
			_door_leaf(kit, p)
		"door_frame":
			for side: float in [-1.0, 1.0]:
				kit.soft_box("timber", _at(side * (float(p.get("wide", 1.07)) * 0.5 + 0.085), 0.98, 0), Vector3(0.17, 2.16, 0.13),
						{"edge": 0.010, "cell": 0.5, "grain": Vector3.UP, "shift": Vector2(side, side), "color": kit.vary(0.1)})
			kit.soft_box("timber", _at(0, 2.02, -0.002), Vector3(float(p.get("wide", 1.07)) + 0.1, 0.10, 0.126), {"edge": 0.010, "cell": 0.5, "grain": Vector3.RIGHT})
		"gate_leaf":
			_gate_leaf(kit, p)
		"gate_frame":
			_gate_frame(kit, p)
		"bar":
			kit.stiff = true
			kit.soft_box("timber", _at(0, 0, 0), Vector3(p.get("long", 2.2), 0.11, 0.085),
					{"edge": 0.012, "cell": 0.5, "grain": Vector3.RIGHT})
		"lane_floor":
			_lane_floor(kit, p)
		"plinth":
			_plinth(kit, p)
		"room_roof":
			_room_roof(kit, p)
		"lining":
			var size: Vector2 = p.get("size", Vector2(3.0, 2.6))
			kit.soft_box("limewash", _at(0, size.y * 0.5, 0.01), Vector3(size.x, size.y, 0.02), {"edge": 0.0, "cell": 0.55, "skip": [MeshKit.BACK, MeshKit.BOTTOM]})
		"doorstep":
			kit.soft_box("brickwork", _at(0, 0.02, 0), Vector3(p.get("wide", 1.5), 0.20, 0.46), {"edge": 0.02, "cell": 0.4})
		"shop_inside":
			_shop_inside(kit, p)
		"shutter":
			_shutter(kit, p)
		"sack":
			_sack(kit, p)
		"cloth_line":
			_cloth_line(kit, p)
		"lantern":
			_lantern(kit, p)
		"bundle":
			_bundle(kit, p)
		"bedroll":
			_bedroll(kit, p)
		"newspaper":
			_newspaper(kit, p)
		"cart":
			_cart(kit)
		"vat":
			_vat(kit, p)
		"stool":
			_stool(kit)
		"parcel":
			kit.stiff = true
			kit.soft_box("newsprint", _at(0, 0.035, 0), Vector3(0.13, 0.07, 0.09), {"edge": 0.02, "cell": 0.03})
			kit.pole("rope", [Vector3(-0.067, 0.036, 0), Vector3(0, 0.074, 0), Vector3(0.067, 0.036, 0)], [0.002, 0.002, 0.002], 5)
		_:
			return false
	return true


static func _at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## One leaf of a plank door, hinged at the origin and reaching along +x. Seen from both sides.
static func _door_leaf(kit: MeshKit, p: Dictionary) -> void:
	var wide: float = p.get("wide", 0.53)
	var tall: float = p.get("tall", 1.98)
	var boards := maxi(roundi(wide / 0.125), 3)
	kit.stiff = true
	for b in boards:
		var w := wide / boards
		kit.soft_box("timber", _at((b + 0.5) * w, tall * 0.5 + 0.05, kit.rng.randf_range(-0.003, 0.003)), Vector3(w - 0.006, tall, 0.030),
				{"edge": 0.005, "grain": Vector3.UP, "shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.13)})
	for h: float in [0.16, 0.50, 0.86]:
		for face: float in [-1.0, 1.0]:
			kit.soft_box("timber", _at(wide * 0.5, 0.05 + tall * h, face * 0.026), Vector3(wide - 0.05, 0.095, 0.026),
					{"edge": 0.006, "grain": Vector3.RIGHT, "shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.12)})
	for face: float in [-1.0, 1.0]:
		var hand := Vector3(wide * 0.88, 0.05 + tall * 0.50, face * 0.045)
		kit.soft_box("iron", _at(hand.x, hand.y, hand.z), Vector3(0.045, 0.045, 0.016), {"edge": 0.004})
		var ring := []
		for i in 13:
			ring.append(hand + Vector3(sin(TAU * i / 12.0) * 0.036, cos(TAU * i / 12.0) * 0.036 - 0.034, face * 0.010))
		var thin := []
		thin.resize(13)
		thin.fill(0.005)
		kit.pole("iron", ring, thin, 6)
	for h: float in [0.22, 0.80]:
		kit.soft_box("iron", _at(wide * 0.22, 0.05 + tall * h, 0.043), Vector3(wide * 0.40, 0.030, 0.006), {"edge": 0.002})


## One heavy leaf of a lane gate, hinged at the origin and reaching along +x.
static func _gate_leaf(kit: MeshKit, p: Dictionary) -> void:
	var wide: float = p.get("wide", 1.2)
	var tall: float = p.get("tall", 2.3)
	kit.stiff = true
	var boards := maxi(roundi(wide / 0.17), 4)
	for b in boards:
		var w := wide / boards
		var top := tall - absf(kit.rng.randfn(0.0, 0.03))
		kit.soft_box("timber", _at((b + 0.5) * w, top * 0.5 + 0.06, kit.rng.randf_range(-0.004, 0.004)), Vector3(w - 0.008, top, 0.042),
				{"edge": 0.007, "grain": Vector3.UP, "shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.18, Color(0.88, 0.86, 0.84))})
	for h: float in [0.14, 0.50, 0.84]:
		kit.soft_box("timber", _at(wide * 0.5, tall * h + 0.06, 0.040), Vector3(wide - 0.03, 0.13, 0.045),
				{"edge": 0.009, "grain": Vector3.RIGHT, "shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.12)})
		for x: float in [0.12, 0.38, 0.64, 0.90]:
			kit.soft_box("iron", _at(wide * x, tall * h + 0.06, 0.066), Vector3(0.026, 0.026, 0.014), {"edge": 0.006})
	kit.soft_box("timber", _at(wide * 0.5, tall * 0.32 + 0.06, 0.038, Vector3(0, 0, 0.62)), Vector3(wide * 0.98, 0.10, 0.036),
			{"edge": 0.008, "grain": Vector3.RIGHT, "color": kit.vary(0.12)})


## Posts and a crossbeam to hang a lane gate on, with hooks for a bar.
static func _gate_frame(kit: MeshKit, p: Dictionary) -> void:
	var wide: float = p.get("wide", 2.5)
	var tall: float = p.get("tall", 2.45)
	for s: float in [-1.0, 1.0]:
		kit.soft_box("timber", _at(s * (wide * 0.5 + 0.07), tall * 0.5 - 0.1, 0), Vector3(0.17, tall + 0.2, 0.20),
				{"edge": 0.015, "cell": 0.6, "grain": Vector3.UP, "color": kit.vary(0.1)})
		if p.get("hooks", false):
			kit.soft_box("iron", _at(s * (wide * 0.5 - 0.18), 1.02, 0.115), Vector3(0.05, 0.05, 0.13), {"edge": 0.006})
			kit.soft_box("iron", _at(s * (wide * 0.5 - 0.18), 1.09, 0.175), Vector3(0.05, 0.13, 0.02), {"edge": 0.006})
	kit.soft_box("timber", _at(0, tall + 0.08, 0), Vector3(wide + 0.62, 0.21, 0.24), {"edge": 0.02, "cell": 0.6, "grain": Vector3.RIGHT})


## Trodden earth between two walls, dished towards an open drain along one side.
static func _lane_floor(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector2 = p.get("size", Vector2(3.0, 10.0))
	var drain: float = p.get("drain", 0.0)  # Where the drain runs, across the lane; 0 for none.
	var nx := maxi(roundi(size.x / 0.24), 6)
	var nz := maxi(roundi(size.y / 0.34), 6)
	var seed_shift := kit.rng.randf() * 9.0
	var rows := []
	for j in nz + 1:
		var row := []
		for i in nx + 1:
			var x := (float(i) / nx - 0.5) * size.x
			var z := (float(j) / nz - 0.5) * size.y
			var to_wall := size.x * 0.5 - absf(x)
			var y := 0.06 * pow(1.0 - clampf(to_wall / 0.45, 0.0, 1.0), 2.0)
			y += 0.014 * sin(x * 2.1 + z * 0.7 + seed_shift) * cos(z * 1.1 - seed_shift) + 0.008 * sin(x * 4.7 - z * 3.1)
			if drain != 0.0:
				y -= 0.075 * exp(-pow((x - drain) / 0.13, 2.0))
			row.append(Vector3(x, y, z))
		rows.append(row)
	kit.sheet("ground", rows)
	if drain != 0.0:
		var z := -size.y * 0.5
		while z < size.y * 0.5:
			for s: float in [-1.0, 1.0]:
				var length := kit.rng.randf_range(0.20, 0.25)
				if kit.rng.randf() < 0.88:
					kit.soft_box("band", _at(drain + s * 0.19, -0.012, z + length * 0.5, Vector3(kit.rng.randf_range(-0.05, 0.05), kit.rng.randf_range(-0.06, 0.06), 0)),
							Vector3(0.095, 0.07, length - 0.012), {"edge": 0.012, "grain": Vector3.BACK, "color": kit.vary(0.2, Color(0.80, 0.78, 0.76))})
			z += 0.24
	for i in roundi(size.x * size.y * 1.5):
		var spot := Vector2(kit.rng.randf_range(-0.48, 0.48) * size.x, kit.rng.randf_range(-0.49, 0.49) * size.y)
		if i % 3 != 0:
			spot.x = signf(spot.x) * (size.x * 0.5 - absf(kit.rng.randfn(0.0, 0.2)) - 0.05)
		var r := kit.rng.randf_range(0.007, 0.024) * (1.6 if i % 13 == 0 else 1.0)
		kit.soft_box("earth", _at(spot.x, 0.022 + r * 0.3, spot.y, Vector3(kit.rng.randf(), kit.rng.randf(), kit.rng.randf()) * TAU),
				Vector3(r * 2.4, r * 1.5, r * 2.0), {"edge": r * 0.6, "color": kit.vary(0.22)})


## A raised ledge along a house front, brick below and plaster on top, where people sit.
static func _plinth(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector3 = p.get("size", Vector3(2.0, 0.42, 0.55))
	kit.soft_box("brickwork", _at(0, size.y * 0.5 - 0.06, 0), Vector3(size.x, size.y + 0.12, size.z), {"edge": 0.035, "cell": 0.4, "skip": [MeshKit.BOTTOM]})


## Roof of a room seen from below as well: round beams, a mud slab on them, a low wall round the edge.
static func _room_roof(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector2 = p.get("size", Vector2(5, 5))
	kit.soft_box("earth", _at(0, 0.02, 0), Vector3(size.x - 0.2, 0.20, size.y - 0.2), {"edge": 0.0, "cell": 0.8})
	var count := roundi(size.x / 0.62)
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * (size.x - 0.8)
		var fat := kit.rng.randf_range(0.055, 0.070)
		kit.pole("beam", [Vector3(x, -0.14, -size.y * 0.5 + 0.3), Vector3(x + kit.rng.randf_range(-0.03, 0.03), -0.15, 0), Vector3(x, -0.14, size.y * 0.5 - 0.3)], [fat, fat * 0.96, fat * 0.9], 9, kit.vary(0.14))
	for s: float in [-1.0, 1.0]:
		kit.soft_box("parapet", _at(0, 0.24, s * (size.y * 0.5 - 0.17)), Vector3(size.x, 0.62, 0.34), {"edge": 0.11, "cell": 0.45})
		kit.soft_box("parapet", _at(s * (size.x * 0.5 - 0.17), 0.24, 0), Vector3(0.34, 0.60, size.y - 0.4), {"edge": 0.11, "cell": 0.45})


## Shelves, tins, jars, sacks and a hanging pair of scales. Faces the counter, along +z.
static func _shop_inside(kit: MeshKit, p: Dictionary) -> void:
	var wide: float = p.get("wide", 3.0)
	for level in 4:
		var y := 0.62 + level * 0.44
		kit.soft_box("timber", _at(0, y, 0.16), Vector3(wide, 0.032, 0.32), {"edge": 0.006, "cell": 0.6, "grain": Vector3.RIGHT, "color": kit.vary(0.12)})
		var x := -wide * 0.5 + 0.14
		while x < wide * 0.5 - 0.12:
			var pick := kit.rng.randf()
			var at := Vector3(x, y + 0.016, 0.16 + kit.rng.randf_range(-0.03, 0.03))
			if pick < 0.40:
				var tall := kit.rng.randf_range(0.17, 0.27)
				var tone: Color = [Color(1.5, 1.35, 0.8), Color(2.0, 1.1, 0.8), Color(1.2, 1.35, 1.5), Color(1.6, 1.6, 1.5)][kit.rng.randi() % 4]
				kit.soft_box("tin", _at(at.x, at.y + tall * 0.5, at.z), Vector3(0.15, tall, 0.15), {"edge": 0.010, "color": kit.vary(0.12, tone)})
				x += 0.19
			elif pick < 0.75:
				var k := kit.rng.randf_range(0.42, 0.62)
				kit.turned("clay", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), at), [[0.0, 0.0], [0.10, 0.0], [0.16, 0.06], [0.18, 0.18], [0.155, 0.30],
						[0.105, 0.345], [0.110, 0.375], [0.125, 0.385], [0.10, 0.40], [0.0, 0.40]], 16, kit.vary(0.18))
				x += 0.21
			elif pick < 0.93:
				kit.soft_box("newsprint", _at(at.x, at.y + 0.055, at.z, Vector3(0, kit.rng.randf_range(-0.3, 0.3), 0)), Vector3(0.12, 0.11, 0.09), {"edge": 0.018, "color": kit.vary(0.1)})
				x += 0.16
			else:
				x += 0.14
	for x: float in [-wide * 0.5, 0.0, wide * 0.5]:
		kit.soft_box("timber", _at(x, 1.15, 0.15), Vector3(0.045, 2.30, 0.30), {"edge": 0.006, "grain": Vector3.UP, "color": kit.vary(0.1)})
	# The scales, hung from the ceiling over the counter.
	var hang := Vector3(p.get("scales", 0.85), 1.86, 1.95)
	kit.pole("iron", [hang + Vector3(0, 0.75, 0), hang], [0.004, 0.004], 5)
	kit.pole("iron", [hang + Vector3(-0.24, 0.018, 0), hang + Vector3(0, 0.0, 0), hang + Vector3(0.24, -0.018, 0)], [0.007, 0.010, 0.007], 7)
	for s: float in [-1.0, 1.0]:
		var end := hang + Vector3(s * 0.24, -s * 0.018, 0)
		for i in 3:
			var turn := TAU * i / 3.0 + 0.4
			kit.pole("iron", [end, end + Vector3(cos(turn) * 0.105, -0.34, sin(turn) * 0.105)], [0.0018, 0.0018], 4)
		kit.turned("brass", _at(end.x, end.y - 0.372, end.z), [[0.0, 0.0], [0.05, 0.003], [0.095, 0.018], [0.112, 0.036], [0.106, 0.036], [0.088, 0.022], [0.0, 0.008]], 20)


## A shop front shut for the night with upright planks and two crossbars. One plank stands a crack open.
static func _shutter(kit: MeshKit, p: Dictionary) -> void:
	var size: Vector2 = p.get("size", Vector2(2.5, 1.2))
	var boards := roundi(size.x / 0.21)
	var w := size.x / boards
	for b in boards:
		var gap := 0.022 if b == boards / 2 else 0.004
		kit.soft_box("timber", _at(-size.x * 0.5 + (b + 0.5) * w, size.y * 0.5, kit.rng.randf_range(-0.005, 0.005)), Vector3(w - gap, size.y, 0.032),
				{"edge": 0.006, "cell": 0.6, "grain": Vector3.UP, "shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.16, Color(0.92, 0.90, 0.88))})
	for h: float in [0.24, 0.76]:
		kit.soft_box("timber", _at(0, size.y * h, 0.036), Vector3(size.x + 0.10, 0.10, 0.040), {"edge": 0.008, "cell": 0.6, "grain": Vector3.RIGHT, "color": kit.vary(0.1)})


## A full sack, slumped on its base and rolled open at the top.
static func _sack(kit: MeshKit, p: Dictionary) -> void:
	var tall: float = p.get("tall", 0.55)
	var fat: float = p.get("fat", 0.22)
	var phase := kit.rng.randf() * TAU
	var rows := []
	for ring: Array in [[0.55, 0.0], [0.95, 0.03], [1.12, 0.16], [1.10, 0.36], [1.0, 0.60], [0.93, 0.80], [0.98, 0.92], [1.10, 0.97], [1.13, 1.0], [1.04, 1.02], [0.90, 0.985], [0.84, 0.94]]:
		var row := []
		for i in 29:
			var turn := -TAU * i / 28.0
			var lump := 1.0 + 0.055 * sin(turn * 3.0 + phase + ring[1] * 4.0) + 0.03 * sin(turn * 7.0 - phase)
			row.append(Vector3(cos(turn) * fat * ring[0] * lump, tall * ring[1], sin(turn) * fat * ring[0] * lump))
		rows.append(row)
	rows.reverse()
	kit.sheet("sacking", rows, kit.vary(0.10), 0.004)
	kit.turned(p.get("full_of", "grain"), _at(0, tall * 0.93, 0), [[fat * 0.93, -0.03], [fat * 0.62, 0.028], [fat * 0.30, 0.055], [0.0, 0.062]], 22, kit.vary(0.08))


## A rope between two points `long` apart along x, `high` up, with cloths hung over it.
## `cloths`: [material, distance along, width, drop].
static func _cloth_line(kit: MeshKit, p: Dictionary) -> void:
	var long: float = p.get("long", 3.0)
	var high: float = p.get("high", 2.05)
	var slack: float = p.get("slack", 0.10)
	var rope := []
	var thin := []
	for i in 13:
		var u := i / 12.0
		rope.append(Vector3((u - 0.5) * long, high - slack * 4.0 * u * (1.0 - u), 0))
		thin.append(0.0055)
	kit.pole("rope", rope, thin, 6)
	for c: Array in p.get("cloths", [["quilt", 1.5, 1.2, 1.5]]):
		var middle: float = float(c[1]) - long * 0.5
		var wide: float = c[2]
		var drop: float = c[3]
		var phase := kit.rng.randf() * TAU
		var rows := []
		for j in 24:
			var down := lerpf(-0.42, drop, j / 23.0)
			var hang := clampf(down / drop, 0.0, 1.0)
			var row := []
			for i in 31:
				var u := i / 30.0 - 0.5
				var x := middle + u * wide * (1.0 - 0.05 * hang - 0.05 * sin(PI * hang))
				var along := clampf(x / long + 0.5, 0.0, 1.0)
				var top := high - slack * 4.0 * along * (1.0 - along) + 0.008
				var fold := (sin(u * 12.0 + phase + hang * 0.6) * 0.62 + sin(u * 23.0 + phase * 1.7 - hang) * 0.38) * (0.010 + 0.060 * smoothstep(0.0, 1.0, absf(hang)))
				var over := 0.013 * clampf(down / 0.03, -1.0, 1.0)
				row.append(Vector3(x, top - absf(down) - (0.035 * sin(u * 3.1 + phase) + 0.05 * u * sin(phase * 2.0)) * hang, over + fold))
			rows.append(row)
		kit.sheet(c[0], rows, kit.vary(0.05), 0.003)
	if p.get("posts", false):
		for s: float in [-1.0, 1.0]:
			kit.pole("beam", [Vector3(s * long * 0.5, -0.1, 0.01), Vector3(s * long * 0.5 + 0.02, high * 0.5, 0), Vector3(s * long * 0.5, high + 0.12, 0)], [0.042, 0.038, 0.032], 8, kit.vary(0.1))


## A hand lantern hanging from its ring at the origin, or standing on y = 0 with `stand`. With `peg`
## it hangs from an iron peg in a wall that far away along +x.
static func _lantern(kit: MeshKit, p: Dictionary) -> void:
	kit.stiff = true
	if p.has("peg"):
		var far: float = p["peg"]
		kit.pole("iron", [Vector3(-0.012, 0.030, 0), Vector3(0.0, 0.006, 0), Vector3(far * 0.4, 0.010, 0), Vector3(far, 0.022, 0)], [0.004, 0.005, 0.006, 0.007], 7)
	var foot := 0.0 if p.get("stand", false) else -0.36
	var tin := Color(1.25, 1.12, 0.95)
	kit.turned("tin", _at(0, foot, 0), [[0.0, 0.0], [0.070, 0.0], [0.074, 0.010], [0.070, 0.045], [0.046, 0.058], [0.040, 0.068], [0.0, 0.068]], 20, tin)
	kit.turned("lit_glass" if p.get("lit", false) else "dull_glass", _at(0, foot, 0), [[0.034, 0.068], [0.050, 0.098], [0.054, 0.130], [0.046, 0.165], [0.033, 0.188]], 20)
	if p.get("lit", false):
		kit.turned("flame", _at(0, foot + 0.072, 0), [[0.0, 0.0], [0.008, 0.006], [0.012, 0.020], [0.007, 0.042], [0.0, 0.062]], 10)
	kit.turned("tin", _at(0, foot, 0), [[0.033, 0.188], [0.046, 0.194], [0.044, 0.208], [0.026, 0.222], [0.024, 0.244], [0.034, 0.250], [0.0, 0.262]], 18, tin)
	for s: float in [-1.0, 1.0]:
		kit.pole("tin", [Vector3(s * 0.066, foot + 0.03, 0), Vector3(s * 0.078, foot + 0.12, 0), Vector3(s * 0.060, foot + 0.215, 0), Vector3(s * 0.028, foot + 0.24, 0)],
				[0.0055, 0.0055, 0.0055, 0.0045], 7, tin)
	var bow := []
	var thin := []
	for i in 11:
		var turn := PI * i / 10.0
		bow.append(Vector3(cos(turn) * 0.064, foot + 0.235 + sin(turn) * 0.125, 0))
		thin.append(0.0026)
	kit.pole("iron", bow, thin, 5)


## Belongings knotted into a square of cloth.
static func _bundle(kit: MeshKit, p: Dictionary) -> void:
	kit.stiff = p.get("held", false)
	var r: float = p.get("size", 0.24)
	var cloth: String = p.get("cloth", "madder")
	var phase := kit.rng.randf() * TAU
	var rows := []
	for j in 15:
		var v := j / 14.0
		var out := sin(PI * pow(v, 0.80)) * (1.0 - 0.22 * v) + 0.05
		var row := []
		for i in 33:
			var turn := -TAU * i / 32.0
			var pleat := 1.0 + 0.045 * sin(turn * 4.0 + phase) + (0.10 * sin(turn * 9.0 + phase) + 0.05 * sin(turn * 15.0)) * smoothstep(0.55, 1.0, v)
			row.append(Vector3(cos(turn) * r * out * pleat * 1.08, r * 1.45 * v, sin(turn) * r * out * pleat))
		rows.append(row)
	rows.reverse()
	kit.sheet(cloth, rows, kit.vary(0.05), 0.0)
	# The knot, and its ears.
	kit.turned(cloth, _at(0, r * 1.36, 0), [[0.0, 0.0], [r * 0.15, 0.01], [r * 0.20, r * 0.12], [r * 0.14, r * 0.24], [0.0, r * 0.27]], 12, Color(0.92, 0.92, 0.92))
	for k in 4:
		var turn := phase + k * PI * 0.5 + kit.rng.randf_range(-0.3, 0.3)
		var way := Vector3(cos(turn), 0, sin(turn))
		var ear := []
		for j in 7:
			var u := j / 6.0
			var across := way.cross(Vector3.UP)
			var mid := Vector3(0, r * 1.50, 0) + way * r * 0.62 * u + Vector3(0, r * (0.30 * u - 0.55 * u * u), 0)
			var half := r * 0.17 * sin(PI * clampf(u * 0.86 + 0.14, 0.0, 1.0)) + 0.002
			ear.append([mid - across * half, mid + Vector3(0, half * 0.35, 0), mid + across * half])
		kit.sheet(cloth, ear, Color.WHITE, 0.003)


## Quilts rolled up and roped, lying along x.
static func _bedroll(kit: MeshKit, p: Dictionary) -> void:
	var rows := []
	for j in 41:
		var turn := j / 40.0 * TAU * 2.6
		var r := 0.055 + 0.040 * turn / TAU
		var row := []
		for i in 13:
			var u := i / 12.0 - 0.5
			var pinch := 1.0 - 0.10 * (exp(-pow((absf(u) - 0.27) / 0.05, 2.0)))
			row.append(Vector3(u * 0.92, 0.165 + sin(turn) * r * pinch, cos(turn) * r * pinch))
		rows.append(row)
	kit.sheet(p.get("cloth", "khes"), rows, Color.WHITE, 0.010)
	for x: float in [-0.25, 0.25]:
		var ring := []
		var thin := []
		for i in 17:
			var turn := TAU * i / 16.0
			ring.append(Vector3(x, 0.165 + sin(turn) * 0.150, cos(turn) * 0.150))
			thin.append(0.007)
		kit.pole("rope", ring, thin, 6)


## Two pages of small grey print, folded along the middle and sagging a little. No title, no date.
static func _newspaper(kit: MeshKit, p: Dictionary) -> void:
	kit.stiff = p.get("held", false)
	var wide: float = p.get("wide", 0.62)
	var tall: float = p.get("tall", 0.42)
	var flat: bool = p.get("flat", false)
	var rows := []
	for j in 9:
		var v := j / 8.0
		var row := []
		for i in 21:
			var u := i / 20.0 - 0.5
			var bend := 0.10 * absf(u) - 0.035 * sin(absf(u) * TAU) + 0.02 * v * sin(u * 9.0)
			if flat:
				row.append(Vector3(u * wide, 0.012 + 0.10 * bend + 0.010 * sin(v * 5.0 + u * 7.0), (v - 0.5) * tall))
			else:
				row.append(Vector3(u * wide, tall * (1.0 - v), bend + 0.03 * v))
		rows.append(row)
	kit.sheet("newsprint", rows, Color.WHITE, 0.001)


## A two-wheeled bullock cart at rest, its pole propped on the ground in front (+z).
static func _cart(kit: MeshKit) -> void:
	var tilt := Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.80, 0))
	for x: float in [-0.52, 0.0, 0.52]:
		kit.soft_box("timber", tilt * _at(x, -0.02, -0.05), Vector3(0.09, 0.10, 2.5), {"edge": 0.012, "cell": 0.6, "grain": Vector3.BACK, "color": kit.vary(0.1)})
	for i in 15:
		kit.soft_box("timber", tilt * _at(0, 0.05, -1.25 + i * 0.165), Vector3(1.24, 0.028, 0.150), {"edge": 0.006, "grain": Vector3.RIGHT,
				"shift": Vector2(kit.rng.randf() * 2.0, kit.rng.randf()), "color": kit.vary(0.16)})
	kit.pole("timber", [tilt * Vector3(0, -0.05, 0.9), tilt * Vector3(0, -0.10, 2.2), tilt * Vector3(0, -0.12, 3.6)], [0.062, 0.054, 0.045], 9)
	kit.pole("timber", [tilt * Vector3(-0.72, -0.06, 3.5), tilt * Vector3(0, 0.0, 3.5), tilt * Vector3(0.72, -0.06, 3.5)], [0.036, 0.046, 0.036], 9)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.15, -0.4, 0.4, 1.0]:
			kit.pole("beam", [tilt * Vector3(s * 0.58, 0.04, z), tilt * Vector3(s * 0.66, 0.62, z)], [0.022, 0.018], 7, kit.vary(0.1))
		kit.pole("beam", [tilt * Vector3(s * 0.66, 0.60, -1.28), tilt * Vector3(s * 0.66, 0.60, 1.12)], [0.022, 0.022], 7)
		kit.pole("beam", [tilt * Vector3(s * 0.63, 0.34, -1.28), tilt * Vector3(s * 0.63, 0.34, 1.12)], [0.018, 0.018], 7)
		# A spoked wheel.
		var hub := Vector3(s * 0.80, 0.68, 0)
		var rim := []
		var fat := []
		for i in 29:
			var turn := TAU * i / 28.0
			rim.append(hub + Vector3(0, sin(turn) * 0.62, cos(turn) * 0.62))
			fat.append(0.044)
		kit.pole("timber", rim, fat, 7, Color(0.86, 0.84, 0.82))
		for i in 10:
			var turn := TAU * i / 10.0 + 0.2
			kit.pole("timber", [hub, hub + Vector3(0, sin(turn) * 0.60, cos(turn) * 0.60)], [0.030, 0.022], 6, kit.vary(0.1))
		kit.pole("timber", [hub + Vector3(-0.11, 0, 0), hub + Vector3(0.11, 0, 0)], [0.085, 0.070], 12)
	kit.pole("timber", [Vector3(-0.86, 0.68, 0), Vector3(0.86, 0.68, 0)], [0.035, 0.035], 8)


## A dyer's vat: a wide clay tub, full nearly to the rim.
static func _vat(kit: MeshKit, p: Dictionary) -> void:
	kit.turned("clay", _at(0, -0.06, 0), [[0.0, 0.0], [0.34, 0.0], [0.41, 0.08], [0.44, 0.30], [0.42, 0.50], [0.46, 0.56], [0.45, 0.60], [0.39, 0.585], [0.37, 0.50]], 30, kit.vary(0.12, Color(0.82, 0.80, 0.80)))
	var dye: Color = p.get("dye", Color(0.10, 0.14, 0.32))
	kit.turned("dye", _at(0, 0.445, 0), [[0.385, 0.0], [0.2, 0.002], [0.0, 0.002]], 26, dye)
	kit.pole("twig", [Vector3(0.10, 0.36, 0.08), Vector3(-0.24, 0.95, -0.22)], [0.018, 0.014], 7)


static func _stool(kit: MeshKit) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.turned("timber", _at(sx * 0.17, 0, sz * 0.17), [[0.0, 0.0], [0.020, 0.0], [0.024, 0.03], [0.020, 0.12], [0.028, 0.20], [0.030, 0.29], [0.0, 0.305]], 10, kit.vary(0.1))
	for s: float in [-1.0, 1.0]:
		kit.pole("timber", [Vector3(s * 0.17, 0.25, -0.18), Vector3(s * 0.17, 0.25, 0.18)], [0.017, 0.017], 8)
		kit.pole("timber", [Vector3(-0.18, 0.25, s * 0.17), Vector3(0.18, 0.25, s * 0.17)], [0.017, 0.017], 8)
	var rows := []
	for j in 7:
		var row := []
		for i in 7:
			var u := i / 6.0 * 2.0 - 1.0
			var v := j / 6.0 * 2.0 - 1.0
			row.append(Vector3(u * 0.185, 0.272 - 0.022 * (1.0 - u * u) * (1.0 - v * v), v * 0.185))
		rows.append(row)
	kit.sheet("weave", rows, Color.WHITE, 0.012)
