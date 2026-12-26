extends RefCounted
## Shapes for the small things that a family can carry, and the cloth they are laid in: a part of
## AssetFactory's catalogue. Everything stands on y = 0; lengths in metres.

const MeshKit := preload("res://scripts/core/mesh_kit.gd")


const NEW_IRON := Color(3.4, 3.3, 3.1)


## Builds `asset` into `kit`; false if this file does not know it.
static func shape(kit: MeshKit, asset: String, p: Dictionary) -> bool:
	match asset:
		"open_cloth":
			_open_cloth(kit)
		"house_key":
			_house_key(kit)
		"seed_twist":
			_seed_twist(kit)
		"folded_blanket":
			_folded_blanket(kit, p)
		"tied_papers":
			_tied_papers(kit)
		"rag_doll":
			_rag_doll(kit)
		"nailed_board":
			_nailed_board(kit)
		_:
			return false
	return true


static func _at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## A board across the dyers' gate, held by three nails: their heads in front, their points behind.
static func _nailed_board(kit: MeshKit) -> void:
	kit.stiff = true
	kit.soft_box("timber", _at(0, 0, 0, Vector3(0, 0, 0.16)), Vector3(1.55, 0.15, 0.030),
			{"edge": 0.006, "cell": 0.4, "grain": Vector3.RIGHT, "color": Color(1.42, 1.34, 1.20)})
	for x: float in [-0.62, 0.05, 0.60]:
		var y := x * tan(0.16)
		kit.soft_box("iron", _at(x, y, 0.020, Vector3(0, 0, x * 3.0)), Vector3(0.034, 0.034, 0.014), {"edge": 0.005, "color": NEW_IRON})
		kit.pole("iron", [Vector3(x, y, 0.0), Vector3(x, y, -0.32), Vector3(x, y, -0.355)], [0.0075, 0.0075, 0.001], 6, NEW_IRON)


## A square of cloth laid open on a bed, its corners turned up a little.
static func _open_cloth(kit: MeshKit) -> void:
	var rows := []
	for j in 17:
		var row := []
		for i in 17:
			var u := i / 16.0 * 2.0 - 1.0
			var v := j / 16.0 * 2.0 - 1.0
			var corner := pow(absf(u * v), 3.0)
			var y := 0.012 + 0.009 * sin(u * 6.0 + v * 2.5) * sin(v * 5.0 - u) + 0.06 * corner
			row.append(Vector3(u * (0.60 - 0.05 * v * v), y, v * (0.46 - 0.04 * u * u)))
		rows.append(row)
	kit.sheet("madder", rows, Color.WHITE, 0.004)


## An old iron door key, as long as a hand, hanging by its ring. The ring is at the top.
static func _house_key(kit: MeshKit) -> void:
	kit.stiff = true
	var ring := []
	var thin := []
	for i in 19:
		var turn := TAU * i / 18.0
		ring.append(Vector3(sin(turn) * 0.024, 0.150 + cos(turn) * 0.027, 0))
		thin.append(0.0048)
	kit.pole("iron", ring, thin, 7)
	kit.pole("iron", [Vector3(0, 0.124, 0), Vector3(0, 0.0, 0)], [0.0062, 0.0055], 9)
	kit.turned("iron", _at(0, 0.108, 0), [[0.0, 0.0], [0.010, 0.002], [0.010, 0.012], [0.0, 0.014]], 12)
	kit.soft_box("iron", _at(0.017, 0.030, 0), Vector3(0.026, 0.012, 0.005), {"edge": 0.001})
	kit.soft_box("iron", _at(0.014, 0.010, 0), Vector3(0.020, 0.013, 0.005), {"edge": 0.001})
	kit.pole("rope", [Vector3(0, 0.174, 0), Vector3(-0.012, 0.198, 0.002), Vector3(0, 0.222, 0), Vector3(0.012, 0.198, -0.002), Vector3(0, 0.174, 0)], [0.002, 0.002, 0.002, 0.002, 0.002], 5)


## Seeds in a scrap of cloth, tied off with thread.
static func _seed_twist(kit: MeshKit) -> void:
	kit.stiff = true
	kit.turned("turmeric", _at(0, 0, 0), [[0.0, 0.0], [0.030, 0.003], [0.047, 0.020], [0.046, 0.040], [0.030, 0.058], [0.011, 0.068], [0.013, 0.076], [0.030, 0.098], [0.022, 0.096], [0.0, 0.074]], 18)
	kit.turned("rope", _at(0, 0.066, 0), [[0.010, 0.0], [0.0145, 0.003], [0.0145, 0.008], [0.010, 0.011]], 12)
	for s: Array in [[0.075, 0.02], [0.062, -0.045], [-0.068, 0.038]]:
		kit.soft_box("grain", _at(s[0], 0.004, s[1], Vector3(0, s[0] * 40.0, 0)), Vector3(0.013, 0.007, 0.008), {"edge": 0.003})


static func _folded_blanket(kit: MeshKit, p: Dictionary) -> void:
	kit.stiff = p.get("held", false)
	var y := 0.0
	for fold in 4:
		kit.soft_box("khes", _at(kit.rng.randf_range(-0.012, 0.012), y + 0.022, kit.rng.randf_range(-0.008, 0.008)), Vector3(0.50 - fold * 0.008, 0.046, 0.34),
				{"edge": 0.021, "cell": 0.08, "color": kit.vary(0.04)})
		y += 0.041


## Letters on a board. The child recognises the cross stroke on Mother’s sevens.
static func _tied_papers(kit: MeshKit) -> void:
	kit.stiff = true
	kit.soft_box("timber", _at(0, 0.004, 0), Vector3(0.25, 0.007, 0.17), {"edge": 0.002, "grain": Vector3.RIGHT})
	for i in 5:
		kit.soft_box("letter_paper", _at(kit.rng.randf_range(-0.006, 0.006), 0.013 + i * 0.009, kit.rng.randf_range(-0.005, 0.005), Vector3(0, kit.rng.randf_range(-0.05, 0.05), 0)),
				Vector3(0.235, 0.008, 0.155), {"edge": 0.002, "color": kit.vary(0.05)})
	kit.soft_box("letter_paper", _at(0.01, 0.061, 0.0, Vector3(0, 0.12, 0)), Vector3(0.15, 0.005, 0.10), {"edge": 0.002, "color": Color(0.96, 0.90, 0.78)})
	var ink := Color(0.06, 0.09, 0.16)
	kit.pole("letter_paper", [Vector3(0.046, 0.064, -0.041), Vector3(0.063, 0.064, -0.043), Vector3(0.054, 0.064, -0.019)], [0.001, 0.0013, 0.001], 5, ink)
	kit.pole("letter_paper", [Vector3(0.051, 0.064, -0.03), Vector3(0.064, 0.064, -0.032)], [0.001, 0.001], 5, ink)
	for row in 4:
		for word in (3 if row == 3 else 5):
			var x := -0.047 + word * 0.023
			var points := []
			var widths := []
			for j in 9:
				var u := x + 0.002 * j
				var z := 0.005 + row * 0.009 - u * 0.12
				points.append(Vector3(u, 0.064, z + kit.rng.randf_range(-0.002, 0.002)))
				widths.append(0.00055)
			kit.pole("letter_paper", points, widths, 4, ink)
	var thin := [0.0022, 0.0022, 0.0022, 0.0022, 0.0022]
	kit.pole("rope", [Vector3(-0.127, 0.0, 0), Vector3(-0.124, 0.056, 0), Vector3(0, 0.068, 0), Vector3(0.124, 0.056, 0), Vector3(0.127, 0.0, 0)], thin, 5)
	kit.pole("rope", [Vector3(0, 0.0, -0.087), Vector3(0, 0.056, -0.084), Vector3(0, 0.069, 0), Vector3(0, 0.056, 0.084), Vector3(0, 0.0, 0.087)], thin, 5)


## A doll sewn from what was left over: no face, two arms, a red skirt, and a blue scarf over the back
## of the head.
static func _rag_doll(kit: MeshKit) -> void:
	kit.stiff = true
	kit.turned("madder", _at(0, 0, 0), [[0.0, 0.004], [0.058, 0.0], [0.064, 0.008], [0.050, 0.050], [0.032, 0.088], [0.023, 0.104], [0.0, 0.108]], 18)
	kit.turned("indigo", _at(0, 0.094, 0), [[0.0, 0.0], [0.024, 0.002], [0.029, 0.022], [0.027, 0.044], [0.013, 0.058], [0.0, 0.060]], 16)
	kit.turned("quilt", _at(0, 0.146, 0.002), [[0.0, 0.0], [0.013, 0.001], [0.026, 0.015], [0.029, 0.031], [0.022, 0.048], [0.010, 0.056], [0.0, 0.057]], 18)
	kit.turned("indigo", _at(0, 0.146, -0.0085), [[0.0, -0.004], [0.017, 0.0], [0.028, 0.014], [0.031, 0.033], [0.024, 0.052], [0.011, 0.061], [0.0, 0.062]], 18)
	for side: float in [-1.0, 1.0]:
		kit.pole("indigo", [Vector3(side * 0.018, 0.140, 0), Vector3(side * 0.044, 0.122, 0.010), Vector3(side * 0.056, 0.100, 0.018)], [0.011, 0.010, 0.009], 9)
		kit.pole("quilt", [Vector3(side * 0.054, 0.104, 0.016), Vector3(side * 0.063, 0.082, 0.024)], [0.0085, 0.0075], 9)
