extends RefCounted
## Puts everyday things where they are used: in the courtyard, the lane, the shop, the neighbour's room,
## the dyers' lane and out by the carts. Whatever could be bumped into stands against a wall, clear of
## the ways in places.gd, and stops feet but hides nobody (Solid.Layer.EDGE).

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Marks := preload("res://scripts/world/detail/marks.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Things := preload("res://scripts/world/detail/things.gd")

const LANE := -0.10
const EDGE := Solid.Layer.EDGE


static func furnish(parent: Node3D, stage: Node3D) -> void:
	_courtyard(parent, stage)
	_lane(parent, stage)
	_shop(parent, stage)
	_neighbour(parent)
	_dyers(parent)
	_open_ground(parent)


## Shapes one thing at a place, turned and scaled.
static func _put(kit: Craft, at: Vector3, turn_deg: float, make: Callable, k := 1.0) -> void:
	kit.set_at(Craft.place(at.x, at.y, at.z, Vector3(0, turn_deg, 0), k), make)


# ---------------------------------------------------------------- at home

## Put away with the washing once the household starts to leave.
static func _dhurrie(parent: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/dhurrie.gdshader")
	mat.set_shader_parameter("noise_tex", preload("res://assets/textures/materials/noise.png"))
	mat.set_shader_parameter("weave_tex", preload("res://assets/textures/materials/weave.webp"))
	mat.set_shader_parameter("weave_normal", preload("res://assets/textures/materials/weave_normal.jpg"))
	var weave := PlaneMesh.new()
	weave.size = Vector2(1.62, 1.12)
	weave.subdivide_width = 14
	weave.subdivide_depth = 10
	var matting := MeshInstance3D.new()
	matting.name = "Dhurrie"
	matting.mesh = weave
	matting.position = Vector3(2.78, 0.013, 0.24)
	matting.rotation_degrees.y = -6.0
	matting.extra_cull_margin = 0.09
	matting.material_override = mat
	matting.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(matting)


static func _courtyard(parent: Node3D, stage: Node3D) -> void:
	_dhurrie(stage.july)
	var kit := Craft.new(11)
	_put(kit, Vector3(2.86, 0.045, 4.02), 188.0, func() -> void: Things.pump(kit))
	Solid.post(parent, Vector3(2.86, 0, 4.02), 0.16, 0.9, EDGE)
	Marks.on_wall(parent, "patch", Transform3D(Basis(Vector3.UP, PI), Vector3(2.9, 0, 4.5)), Vector2(0, 0.35), Vector2(1.2, 0.8), 0.45, Color(0.6, 0.55, 0.5))

	# The kitchen corner: a mud stove and what belongs to it.
	_put(kit, Vector3(4.05, 0.05, 1.62), -90.0, func() -> void: Things.quern(kit))
	Solid.post(parent, Vector3(4.05, 0, 1.62), 0.30, 0.3, EDGE)
	_put(kit, Vector3(-3.46, 0.045, -4.18), 30.0, func() -> void: Things.griddle(kit))
	kit.set_at(Craft.place(-2.10, 0.20, -4.34, Vector3(-72, 8, 0)), func() -> void: Things.plate(kit, 0.17))
	kit.set_at(Craft.place(-2.36, 0.17, -4.36, Vector3(-74, -6, 0)), func() -> void: Things.plate(kit, 0.14))
	_put(kit, Vector3(-3.42, 0.055, -3.72), 0.0, func() -> void: Things.basket(kit, 0.17, 0.16))
	kit.set_at(Craft.place(-3.42, 0.055, -3.72), func() -> void: Things.heaped(kit, 0.115, 0.12, 0.062, 13, Color(0.40, 0.16, 0.085), "gloss"))
	_put(kit, Vector3(-2.24, 0.045, -3.84), 0.0, func() -> void: Things.bowl(kit, 0.10))
	kit.set_at(Craft.place(-2.24, 0.06, -3.84), func() -> void: Things.heap(kit, 0.085, 0.05, Color(0.95, 0.86, 0.66)))
	# A board to roll bread on, its pin across it.
	kit.turned("timber", Craft.place(-2.50, 0.05, -3.62), [[0.0, 0.0], [0.03, 0.0], [0.03, 0.02], [0.125, 0.022], [0.128, 0.040], [0.0, 0.041]], 24)
	kit.set_at(Craft.place(-2.50, 0.107, -3.62, Vector3(90, 35, 0)), func() -> void: kit.turned("timber", Transform3D.IDENTITY, [[0.0, -0.16], [0.006, -0.155], [0.009, -0.11], [0.015, 0.0], [0.009, 0.11], [0.006, 0.155], [0.0, 0.16]], 10, Color(1.1, 1.05, 1.0)))
	Marks.on_wall(parent, "soot", Transform3D(Basis.IDENTITY, Vector3(-2.90, 0, -4.5)), Vector2(0, 1.02), Vector2(1.25, 1.75), 0.88)
	Marks.on_ground(parent, "ash", Vector3(-2.88, 0.05, -3.62), Vector2(1.2, 0.9), 12.0, 0.8)
	Solid.box(parent, Vector3(-2.90, 0.15, -4.08), Vector3(0.62, 0.30, 0.58), 0.0, EDGE)
	Solid.post(parent, Vector3(-3.42, 0, -3.72), 0.17, 0.2, EDGE)

	# Along the wall towards the lane: a spinning wheel with a basket of cotton, a shelf, brooms.
	_put(kit, Vector3(-3.98, 0.035, -0.45), 86.0, func() -> void: Things.spinning_wheel(kit))
	Solid.box(parent, Vector3(-3.98, 0.3, -0.45), Vector3(0.36, 0.6, 0.98), 0.0, EDGE)
	_put(kit, Vector3(-4.10, 0.05, 0.46), 0.0, func() -> void: Things.basket(kit, 0.19, 0.17))
	kit.set_at(Craft.place(-4.10, 0.05, 0.46), func() -> void: Things.heaped(kit, 0.13, 0.12, 0.085, 14, Color(0.72, 0.68, 0.60), "yarn", 0.8))
	Solid.post(parent, Vector3(-4.10, 0, 0.46), 0.18, 0.2, EDGE)
	kit.set_at(Craft.place(-4.36, 0.03, 4.10, Vector3(6, 74, -9)), func() -> void: Things.broom(kit, 1.12))
	var west := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-4.50, 0, 0))
	kit.set_at(west * Transform3D(Basis.IDENTITY, Vector3(1.55, 1.42, 0.0)), func() -> void: _shelf(kit, 1.25))
	kit.set_at(west * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI), Vector3(-0.35, 1.42, 0.035)), func() -> void: Things.winnowing_tray(kit))
	kit.rod("timber", west * Vector3(-0.35, 1.64, -0.02), west * Vector3(-0.35, 1.66, 0.09), 0.011)
	kit.set_at(west * Transform3D(Basis.IDENTITY, Vector3(-1.42, 1.62, 0.02)), func() -> void: Things.on_peg(kit, Color(0.42, 0.37, 0.28), 0.62, 0.92))
	# What the little sister has drawn, and what she has left lying.
	Marks.on_wall(parent, "chalk_house", west, Vector2(-0.62, 0.62), Vector2(0.78, 0.58), 0.80)
	_put(kit, Vector3(0.32, 0.035, 3.86), 24.0, func() -> void: Things.clay_bullock(kit), 1.15)
	_put(kit, Vector3(0.10, 0.035, 3.96), 200.0, func() -> void: Things.toy_cart(kit), 1.15)
	_put(kit, Vector3(0.62, 0.04, 4.05), -35.0, func() -> void: Things.doll(kit), 1.25)
	_put(kit, Vector3(0.44, 0.03, 3.62), 0.0, func() -> void: Things.top_string(kit), 1.2)
	# The top can be spun, and somebody has put his shoes away under the bed: only for one morning.
	var toy := Craft.new(439)
	Things.top(toy)
	stage.top = toy.hang(parent, "Top")
	stage.top.scale = Vector3.ONE * 1.2
	var pair := Craft.new(440)
	Things.shoes(pair)
	stage.shoes = pair.hang(parent, "Shoes")
	stage.shoes.position = Vector3(2.52, 0.035, -1.78)
	stage.shoes.rotation_degrees.y = -28.0
	# By the door of the southern rooms, and under their window.
	kit.set_at(Craft.place(1.02, 1.50, 4.47, Vector3(0, 180, 0)), func() -> void: Things.on_peg(kit, Color(0.10, 0.16, 0.20), 0.50, 0.85))
	_put(kit, Vector3(-0.62, 0.05, 4.18), 0.0, func() -> void: Things.basket(kit, 0.23, 0.26, Color(0.9, 0.84, 0.78)))
	Solid.post(parent, Vector3(-0.62, 0, 4.18), 0.23, 0.3, EDGE)
	kit.set_at(Craft.place(-0.62, 0.26, 4.18), func() -> void: Things.folded(kit, [Color(0.46, 0.40, 0.30), Color(0.20, 0.035, 0.028)], Vector2(0.26, 0.20)))
	# Strings of chillies and garlic under the beam-ends by the rooms' door.
	for s: Array in [[3.02, 2.30, 0.62], [3.18, 2.32, 0.52]]:
		_put(kit, Vector3(s[0], s[1], -4.40), 0.0, func() -> void: Things.chillies(kit, s[2]))
	_put(kit, Vector3(3.36, 2.30, -4.41), 0.0, func() -> void: Things.garlic(kit, 0.50))
	kit.rod("twig", Vector3(2.92, 2.315, -4.40), Vector3(3.46, 2.315, -4.40), 0.012)
	kit.hang(parent, "Courtyard")

	# In July the stove is lit; in August it has been cold since morning, and the pot stands upside down.
	var july := Craft.new(12)
	_put(july, Vector3(-2.90, 0.035, -4.08), 4.0, func() -> void: Things.stove(july, true))
	_put(july, Vector3(-2.90, 0.335, -4.12), 0.0, func() -> void: Things.pot(july))
	for t: Array in [[3.42, 4.12, 0.0], [3.50, 3.52, 0.0]]:
		_put(july, Vector3(t[0], 0.045, t[1]), t[2], func() -> void: Things.tumbler(july))
	july.hang(stage.july, "Hearth")
	var august := Craft.new(13)
	_put(august, Vector3(-2.90, 0.035, -4.08), 4.0, func() -> void: Things.stove(august, false))
	august.set_at(Craft.place(-2.62, 0.29, -3.58, Vector3(180, 0, 0)), func() -> void: Things.pot(august, 1.0, "brassware", false))
	august.hang(stage.august, "ColdHearth")


## A plank on two brackets with brass on it, plates leaning at the back.
static func _shelf(kit: Craft, long: float) -> void:
	kit.box("timber", Vector3(0, 0, 0.10), Vector3(long, 0.026, 0.20))
	for s: float in [-1.0, 1.0]:
		kit.box("timber", Vector3(s * long * 0.36, -0.075, 0.075), Vector3(0.030, 0.13, 0.12), Color(0.9, 0.88, 0.86), Vector3(0, 0, 0), 0.006)
	# A paper edging cut in points.
	var points := []
	for i in 25:
		points.append(Vector3((i / 24.0 - 0.5) * long, -0.016 - (0.062 if i % 2 == 1 else 0.022), 0.203))
	var line := []
	for i in 25:
		line.append(Vector3((i / 24.0 - 0.5) * long, 0.013, 0.203))
	kit.sheet("matt", [line, points], Color(0.52, 0.42, 0.26), 0.001)
	var x := -long * 0.5 + 0.12
	var n := 0
	while x < long * 0.5 - 0.10:
		var here := x
		if n % 3 == 0:
			kit.set_at(Craft.place(here, 0.145, 0.030, Vector3(78, 0, 0)), func() -> void: Things.plate(kit, 0.128))
			kit.set_at(Craft.place(here + 0.02, 0.013, 0.135), func() -> void: Things.tumbler(kit, 0.095))
		elif n % 3 == 1:
			kit.set_at(Craft.place(here, 0.013, 0.10), func() -> void: Things.bowl(kit, 0.068))
		else:
			kit.set_at(Craft.place(here, 0.013, 0.09), func() -> void: Things.tumbler(kit, 0.125))
		x += [0.19, 0.165, 0.17][n % 3]
		n += 1


# ---------------------------------------------------------------- the lane

static func _lane(parent: Node3D, stage: Node3D) -> void:
	var kit := Craft.new(21)
	# Dung cakes slapped on the sunny side of the courtyard wall to dry, each with the marks of a hand.
	var wall := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-4.94, 0, -2.0))
	for row in 5:
		for i in 13:
			if kit.rng.randf() < 0.17:
				continue
			var at := Vector3((i - 6.0) * 0.205 + 0.10 * (row % 2) + kit.rng.randf_range(-0.02, 0.02), 0.66 + row * 0.195 + kit.rng.randf_range(-0.02, 0.02), 0.012)
			kit.set_at(wall * Transform3D(Basis(Vector3.BACK, kit.rng.randf_range(-0.5, 0.5)), at), func() -> void:
				kit.lump("dung", Vector3.ZERO, Vector3(0.182, 0.176, 0.046) * kit.rng.randf_range(0.92, 1.06), kit.vary(0.30), 14, 0.05)
				for f in 4:
					kit.lump("dung", Vector3((f - 1.5) * 0.026, 0.012 - 0.008 * absf(f - 1.5), 0.021), Vector3(0.016, 0.088, 0.010), Color(0.42, 0.38, 0.34), 6))
	# A pile of dry ones, ready to burn.
	for i in 26:
		var turn := i * 2.399
		var level := i / 9
		var out := 0.17 * sqrt(float(i % 9) / 9.0) * (1.0 - level * 0.16)
		kit.lump("dung", Vector3(-5.10 + cos(turn) * out * 0.5, LANE + 0.10 + level * 0.075, -3.65 + sin(turn) * out * 1.4), Vector3(0.18, 0.045, 0.18), kit.vary(0.3), 11, 0.06)
	kit.set_at(Craft.place(-7.80, LANE + 0.02, 3.42, Vector3(7, 100, 6)), func() -> void: Things.broom(kit, 1.0))
	# On the benches along the way.
	_put(kit, Vector3(-5.46, 0.32, -5.05), 10.0, func() -> void: Things.basket(kit, 0.20, 0.15))
	kit.set_at(Craft.place(-5.46, 0.32, -5.05), func() -> void: Things.heaped(kit, 0.14, 0.10, 0.066, 14, LEAF_GREEN, "gloss"))
	_put(kit, Vector3(0.42, 0.32, -14.10), -5.0, func() -> void: Things.folded(kit, [Things.UNDYED, Things.INDIGO, Color(0.36, 0.055, 0.035), Things.UNDYED * 0.9], Vector2(0.42, 0.30)))
	_put(kit, Vector3(1.62, 0.32, -14.12), 0.0, func() -> void: Things.basket(kit, 0.19, 0.18))
	kit.set_at(Craft.place(1.62, 0.32, -14.12), func() -> void: Things.heaped(kit, 0.13, 0.13, 0.08, 12, Color(0.72, 0.68, 0.60), "yarn", 0.8))
	_put(kit, Vector3(-2.35, 0.28, -10.34), 0.0, func() -> void: Things.pot(kit, 0.9))
	_put(kit, Vector3(-0.72, 0.28, -10.35), 40.0, func() -> void: Things.winnowing_tray(kit), 0.95)
	kit.set_at(Craft.place(-0.72, 0.30, -10.35), func() -> void: Things.heap(kit, 0.12, 0.030, Color(1.0, 0.82, 0.50)))
	# Hung up by the shelter, and a jug for whoever is thirsty.
	kit.set_at(Craft.place(-8.28, 1.42, -3.08, Vector3(0, 90, 0)), func() -> void: Things.on_peg(kit, Color(0.50, 0.44, 0.32), 0.40, 0.70))
	_put(kit, Vector3(-10.86, LANE + 0.02, -0.45), 0.0, func() -> void: Things.basket(kit, 0.24, 0.30))
	Solid.post(parent, Vector3(-10.86, LANE, -0.45), 0.24, 0.3, EDGE)
	kit.hang(parent, "LaneThings")
	Marks.on_wall(parent, "patch", wall, Vector2(0.0, 1.05), Vector2(3.1, 1.5), 0.40, Color(0.55, 0.47, 0.38))

	# Not in the corner north of the neighbour's door: that is where a child can listen unseen.
	var july := Craft.new(22)
	_put(july, Vector3(-7.55, LANE + 0.01, 6.52), 90.0, func() -> void: Things.bicycle(july))
	Solid.box(stage.lane.july, Vector3(-7.62, 0.35, 6.52), Vector3(0.34, 0.9, 1.75), 0.0, EDGE)
	july.hang(stage.lane.july, "Bicycle")
	Marks.on_ground(parent, "chalk_squares", Vector3(-6.72, LANE, -4.05), Vector2(0.92, 2.3), 4.0, 0.55, Color(1.0, 0.95, 0.86))
	for s: Array in [["spill", Vector3(-5.7, LANE, -7.1), Vector2(1.3, 1.1), 30.0], ["spill", Vector3(6.0, LANE, -11.1), Vector2(1.2, 1.0), 110.0], ["ash", Vector3(-7.45, LANE, -5.2), Vector2(0.9, 0.7), 0.0], ["spill", Vector3(-7.4, LANE, -4.55), Vector2(1.0, 0.9), 200.0]]:
		Marks.on_ground(parent, s[0], s[1], s[2], s[3], 0.62)


const LEAF_GREEN := Color(0.13, 0.20, 0.045)


# ---------------------------------------------------------------- the shop

static func _shop(parent: Node3D, stage: Node3D) -> void:
	var kit := Craft.new(31)
	# On the counter, at both ends. Its middle stays free for whoever is served.
	var top := 1.084
	var lots: Array = [[-13.24, 0.075, 0.21, Color(0.62, 0.12, 0.05), 0.024], [-13.06, 0.068, 0.18, Color(0.55, 0.34, 0.06), 0.020], [-12.90, 0.060, 0.155, Color(0.50, 0.42, 0.28), 0.026], [-11.16, 0.075, 0.21, Color(0.30, 0.13, 0.05), 0.026], [-11.34, 0.064, 0.17, Color(0.10, 0.19, 0.07), 0.018]]
	for j: Array in lots:
		_put(kit, Vector3(7.86, top, j[0]), 0.0, func() -> void: Things.jar(kit, j[1], j[2], j[3], j[4]))
	var tints: Array = [Things.TURMERIC * 0.85, Things.CHILLI * 0.95, Color(0.42, 0.27, 0.11), Color(0.95, 0.90, 0.80)]
	for i in 4:
		var at := Vector3(7.60, top, -13.26 + i * 0.165 + (1.62 if i > 1 else 0.0))
		_put(kit, at, 0.0, func() -> void: Things.bowl(kit, 0.076))
		_put(kit, at + Vector3(0, 0.022, 0), 0.0, func() -> void: Things.heap(kit, 0.068, 0.062, tints[i]))
	_put(kit, Vector3(7.90, top, -11.62), 78.0, func() -> void: Things.weights(kit))
	_put(kit, Vector3(7.92, top, -12.62), 95.0, func() -> void: Things.ledger(kit), 0.85)
	kit.hang(stage.lane.july, "OnTheCounter", 30.0)

	var goods := Craft.new(32)
	# Hung from a pole under the roof, over the ends of the counter.
	goods.rod("twig", Vector3(8.02, 2.20, -13.6), Vector3(8.02, 2.20, -10.8), 0.017)
	for s: Array in [[-13.35, "red", 0.56], [-13.20, "red", 0.46], [-13.02, "white", 0.40], [-11.36, "white", 0.44], [-11.20, "red", 0.56], [-11.05, "red", 0.44]]:
		_put(goods, Vector3(8.02, 2.19, s[0]), 0.0, func() -> void:
			if s[1] == "red":
				Things.chillies(goods, s[2])
			else:
				Things.garlic(goods, s[2]))
	for i in 3:
		_put(goods, Vector3(8.02, 2.12 - 0.04 * i, -12.86 + i * 0.07), 0.0, func() -> void:
			goods.rod("rope", Vector3(0, 0.07, 0), Vector3(0, -0.02, 0), 0.003)
			goods.lump("rope", Vector3(0, -0.10, 0), Vector3(0.05, 0.18, 0.05), Color(1.05, 0.95, 0.75), 9))
	# On the floor and along the side walls: oilcans, baskets, sugar cones in paper, brooms for sale.
	for t: Array in [[10.15, -13.86, 4.0, Color(0.30, 0.045, 0.030)], [10.42, -13.84, -6.0, Color(0.055, 0.12, 0.085)], [10.28, -13.85, 8.0, Color(0.42, 0.24, 0.05)]]:
		var stacked: bool = t[0] == 10.28
		_put(goods, Vector3(t[0], 0.10 + (0.345 if stacked else 0.0), t[1]), t[2], func() -> void: Things.oil_tin(goods, t[3]))
	for b: Array in [[9.35, -10.62, 0.22, 0.20, Color(0.40, 0.16, 0.085), 0.062], [9.85, -10.60, 0.20, 0.18, Color(0.44, 0.31, 0.14), 0.070]]:
		_put(goods, Vector3(b[0], 0.12, b[1]), 0.0, func() -> void:
			Things.basket(goods, b[2], b[3])
			Things.heaped(goods, float(b[2]) * 0.72, float(b[3]) * 0.75, b[5], 17, b[4], "gloss"))
	for i in 5:
		_put(goods, Vector3(10.5 + 0.16 * (i % 3), 0.12, -10.55 + 0.15 * (i / 3)), 0.0, func() -> void:
			goods.turned("matt", Transform3D.IDENTITY, [[0.0, 0.0], [0.062, 0.0], [0.066, 0.02], [0.030, 0.20], [0.012, 0.25], [0.020, 0.27], [0.0, 0.265]], 14, Color(0.10, 0.13, 0.26) * goods.vary(0.15)))
	for i in 3:
		goods.set_at(Craft.place(11.30, 0.12, -10.42 + i * 0.02, Vector3(5, 20.0 * i, -6 + 5 * i)), func() -> void: Things.broom(goods, 1.05))
	# Rope in coils, a hanging row of ladles and strainers.
	for i in 3:
		goods.ring("rope", Vector3(8.75 + 0.02 * i, 1.72 + 0.015 * i, -14.03), Vector3.BACK, 0.125 + 0.012 * i, 0.012, Color(1.0, 0.92, 0.76), 26, 6)
	for i in 4:
		var x := 9.35 + i * 0.13
		goods.rod("metal", Vector3(x, 1.95, -14.05), Vector3(x, 1.64, -14.04), 0.0045, Color(0.36, 0.34, 0.30))
		goods.lump("metal", Vector3(x, 1.62, -14.02), Vector3(0.082, 0.05, 0.055), Color(0.36, 0.34, 0.30), 12)
	goods.hang(parent, "ShopGoods", 30.0)


# ---------------------------------------------------------------- across the lane

static func _neighbour(parent: Node3D) -> void:
	var kit := Craft.new(41)
	var floor_y := 0.02
	_put(kit, Vector3(-10.15, floor_y + 0.012, 4.35), 4.0, func() -> void:
		Things.rug(kit, Vector2(1.95, 1.25), [Color(0.25, 0.040, 0.030), Color(0.50, 0.42, 0.28), Color(0.040, 0.065, 0.145), Color(0.50, 0.42, 0.28), Color(0.25, 0.040, 0.030), Color(0.33, 0.19, 0.045)]))
	# The north wall, over the bed and the child's place: a shelf with brass.
	kit.set_at(Craft.place(-11.55, 1.62, 2.475), func() -> void: _shelf(kit, 1.35))
	# Pegs with clothes on them, and a rolled mat.
	var south := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 6.725))
	kit.set_at(south * Transform3D(Basis.IDENTITY, Vector3(10.05, 1.72, 0.0)), func() -> void: Things.on_peg(kit, Color(0.55, 0.48, 0.36), 0.66, 1.0))
	kit.set_at(south * Transform3D(Basis.IDENTITY, Vector3(10.85, 1.76, 0.0)), func() -> void: Things.on_peg(kit, Color(0.13, 0.20, 0.10), 0.60, 0.88))
	kit.set_at(south * Transform3D(Basis.IDENTITY, Vector3(9.05, 1.70, 0.0)), func() -> void: Things.on_peg(kit, Color(0.28, 0.052, 0.040), 0.56, 0.80, "line_print"))
	kit.pole("reed", [Vector3(-12.28, floor_y, 6.56), Vector3(-12.33, floor_y + 1.35, 6.60)], [0.062, 0.062], 14, Color(0.95, 0.88, 0.70))
	for y: float in [0.3, 1.05]:
		kit.ring("rope", Vector3(-12.30, floor_y + y, 6.58), Vector3.UP, 0.064, 0.006, Color.WHITE, 16)
	# A fan of palm leaf, a sieve, a string of onions along the west wall.
	var west := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-12.405, 0, 0))
	kit.set_at(west * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-4.95, 1.50, 0.02)), func() -> void:
		kit.turned("cane", Transform3D.IDENTITY, [[0.0, 0.0], [0.17, 0.0], [0.176, 0.05], [0.170, 0.05], [0.164, 0.008], [0.0, 0.008]], 24, Color(0.9, 0.82, 0.7)))
	kit.set_at(west * Transform3D(Basis.IDENTITY, Vector3(-5.35, 1.72, 0.03)), func() -> void: Things.garlic(kit, 0.46))
	kit.set_at(west * Transform3D(Basis.IDENTITY, Vector3(-4.45, 1.50, 0.018)), func() -> void:
		var rows := []
		for r: float in [0.02, 0.09, 0.16]:
			var row := []
			for i in 21:
				var turn := lerpf(-0.25, PI + 0.25, i / 20.0)
				row.append(Vector3(cos(turn) * r, sin(turn) * r, 0.006 + 0.004 * (i % 2)))
			rows.append(row)
		rows.reverse()
		kit.sheet("cane", rows, Color(1.05, 0.95, 0.72), 0.002)
		kit.rod("reed", Vector3(0, 0.03, 0.01), Vector3(0, -0.26, 0.012), 0.008))
	# A little store of brass and baskets under the shelf by the door.
	_put(kit, Vector3(-8.68, floor_y + 0.02, 5.78), 0.0, func() -> void: Things.basket(kit, 0.18, 0.20))
	kit.set_at(Craft.place(-8.68, floor_y + 0.02, 5.78), func() -> void: Things.heaped(kit, 0.12, 0.15, 0.064, 12, Color(0.44, 0.31, 0.14), "gloss"))
	kit.hang(parent, "NeighbourThings", 20.0)
	Marks.on_wall(parent, "soot", Transform3D(Basis(Vector3.UP, 0.0), Vector3(-9.35, 0, 2.47)), Vector2(0, 1.1), Vector2(0.8, 1.4), 0.55)


# ---------------------------------------------------------------- the dyers

static func _dyers(parent: Node3D) -> void:
	var kit := Craft.new(51)
	# Yarn fresh from the vats, on poles along the sunny wall.
	var colours: Array = [Things.INDIGO, Things.INDIGO * 1.9, Things.MADDER, Things.TURMERIC * 0.9, Things.LEAF, Things.UNDYED]
	for rack: Array in [[Vector3(10.85, 1.86, -24.30), Vector3(14.10, 1.84, -24.30), 22], [Vector3(2.45, 1.80, -24.34), Vector3(5.25, 1.82, -24.34), 18]]:
		var a: Vector3 = rack[0]
		var b: Vector3 = rack[1]
		kit.pole("beam", [a - Vector3(0.12, 0, 0), a.lerp(b, 0.5) - Vector3(0, 0.02, 0), b + Vector3(0.12, 0, 0)], [0.026, 0.028, 0.024], 9)
		for p: Vector3 in [a, a.lerp(b, 0.5), b]:
			kit.pole("beam", [Vector3(p.x, LANE - 0.1, p.z - 0.05), Vector3(p.x, p.y + 0.14, p.z - 0.045)], [0.036, 0.029], 8)
			kit.ring("rope", Vector3(p.x, p.y, p.z - 0.022), Vector3(0.4, 1, 0).normalized(), 0.045, 0.006, Color.WHITE, 12)
		var n: int = rack[2]
		var hue := 0
		for i in n:
			if kit.rng.randf() < 0.42:
				hue = kit.rng.randi() % colours.size()
			if kit.rng.randf() < 0.08:
				continue
			var at := a.lerp(b, (i + 0.5) / n)
			_put(kit, at + Vector3(kit.rng.randf_range(-0.012, 0.012), -0.018, 0), kit.rng.randf_range(-6, 6), func() -> void: Things.skein(kit, colours[hue], kit.rng.randf_range(0.72, 0.84)))
	# Baskets of wet cloth, sticks for stirring, mallets, small pots of colour.
	for b: Array in [[-4.10, -20.65, Things.INDIGO * 1.7], [7.25, -21.02, Things.MADDER * 1.2], [13.35, -20.98, Things.TURMERIC]]:
		_put(kit, Vector3(b[0], LANE + 0.02, b[1]), 0.0, func() -> void:
			Things.basket(kit, 0.29, 0.27, Color(0.86, 0.80, 0.74))
			for i in 7:
				var turn := i * 2.399
				kit.lump("cloth", Vector3(cos(turn) * 0.11, 0.25 + 0.03 * (i % 2), sin(turn) * 0.11), Vector3(0.24, 0.12, 0.20), Color(b[2]) * kit.vary(0.25), 12, 0.16))
		Solid.post(parent, Vector3(b[0], LANE, b[1]), 0.28, 0.4, EDGE)
	for v: Array in [[-3.95, -23.6, 24.0], [3.6, -24.05, -30.0], [6.6, -21.35, 70.0]]:
		var foot := Vector3(v[0], LANE + 0.18, v[1])
		var lean := Vector3(sin(deg_to_rad(v[2])), 0, cos(deg_to_rad(v[2]))) * 0.36
		kit.pole("twig", [foot - lean * 0.5, foot + lean * 1.0 + Vector3(0, 0.92, 0)], [0.018, 0.015], 8, Color(0.8, 0.76, 0.70))
	for p: Array in [[8.95, -24.30, Things.TURMERIC], [9.17, -24.36, Things.MADDER], [9.02, -24.10, Things.INDIGO * 1.6], [1.30, -24.42, Things.MADDER]]:
		_put(kit, Vector3(p[0], LANE + 0.02, p[1]), 0.0, func() -> void:
			Things.bowl(kit, 0.105, "clay", Color(0.9, 0.86, 0.82))
			Things.heap(kit, 0.085, 0.045, p[2]))
	_put(kit, Vector3(13.0, LANE + 0.02, -24.28), 0.0, func() -> void: Things.folded(kit, [Things.UNDYED, Things.UNDYED * 0.92, Things.UNDYED * 1.05, Things.UNDYED * 0.95], Vector2(0.44, 0.32)))
	kit.hang(parent, "DyersThings", 45.0)
	# What has slopped over, round every vat, and drips under the yarn.
	for v: Array in [[-3.95, -23.6, Things.INDIGO], [-3.95, -21.9, Things.MADDER], [0.3, -24.1, Things.INDIGO], [3.6, -24.05, Things.TURMERIC], [6.6, -21.35, Things.MADDER], [11.6, -24.0, Things.LEAF], [13.2, -24.0, Things.INDIGO]]:
		var tint: Color = v[2]
		Marks.on_ground(parent, "spill", Vector3(v[0], LANE, v[1]), Vector2(1.9, 1.7), float(v[0]) * 70.0, 0.75, Color(tint.r * 5.0 + 0.25, tint.g * 5.0 + 0.25, tint.b * 5.0 + 0.25).clamp())


# ---------------------------------------------------------------- by the carts

static func _open_ground(parent: Node3D) -> void:
	var kit := Craft.new(61)
	_put(kit, Vector3(23.35, LANE + 0.02, -18.55), 0.0, func() -> void: Things.campfire(kit))
	Solid.post(parent, Vector3(23.35, LANE, -18.55), 0.36, 0.3, EDGE)
	kit.set_at(Craft.place(23.36, LANE + 0.155, -18.53, Vector3(3, 0, -4)), func() -> void: Things.pot(kit, 0.95, "brassware", true))
	_put(kit, Vector3(24.35, LANE + 0.02, -19.85), 30.0, func() -> void: Things.fodder(kit, 0.62, 0.26))
	_put(kit, Vector3(24.75, LANE + 0.02, -16.35), 80.0, func() -> void: Things.fodder(kit, 0.70, 0.34))
	_put(kit, Vector3(24.55, LANE + 0.02, -17.55), 100.0, func() -> void: Things.trough(kit))
	Solid.box(parent, Vector3(24.55, 0.1, -17.55), Vector3(0.5, 0.5, 1.1), 0.0, EDGE)
	_put(kit, Vector3(18.05, LANE + 0.02, -23.75), 0.0, func() -> void: Things.coop(kit))
	Solid.post(parent, Vector3(18.05, LANE, -23.75), 0.34, 0.5, EDGE)
	# What people have brought: bedding, pots tied together, a lantern's worth of oil, a wheel to spin.
	_put(kit, Vector3(20.55, LANE + 0.02, -24.05), -14.0, func() -> void: Things.folded(kit, [Color(0.40, 0.34, 0.25), Things.MADDER, Things.UNDYED, Things.INDIGO * 2.0, Color(0.40, 0.30, 0.12)], Vector2(0.72, 0.46)))
	_put(kit, Vector3(21.15, LANE + 0.02, -24.25), 0.0, func() -> void: Things.basket(kit, 0.25, 0.28))
	for i in 3:
		kit.set_at(Craft.place(21.10 + 0.09 * i, LANE + 0.28 + 0.03 * i, -24.28 + 0.08 * (i % 2), Vector3(20 * i, 40 * i, 12)), func() -> void: Things.pot(kit, 0.72, "brassware", false))
	_put(kit, Vector3(21.05, LANE + 0.02, -13.65), 20.0, func() -> void: Things.spinning_wheel(kit))
	_put(kit, Vector3(20.35, LANE + 0.02, -13.35), 12.0, func() -> void: Things.folded(kit, [Things.UNDYED, Color(0.24, 0.12, 0.05), Things.MADDER, Things.UNDYED], Vector2(0.70, 0.44)))
	_put(kit, Vector3(19.72, LANE + 0.02, -13.30), 0.0, func() -> void: Things.pot(kit, 1.15))
	_put(kit, Vector3(19.40, LANE + 0.02, -13.12), 0.0, func() -> void: Things.bucket(kit))
	_put(kit, Vector3(22.62, LANE + 0.02, -18.95), 0.0, func() -> void: Things.tumbler(kit))
	_put(kit, Vector3(22.72, LANE + 0.02, -18.10), 0.0, func() -> void: Things.tumbler(kit))
	_put(kit, Vector3(23.95, LANE + 0.02, -18.15), 0.0, func() -> void: Things.griddle(kit))
	kit.hang(parent, "Belongings", 45.0)
	Solid.box(parent, Vector3(20.75, 0.1, -24.2), Vector3(1.4, 0.5, 0.6), 0.0, EDGE)
	Solid.box(parent, Vector3(20.55, 0.1, -13.5), Vector3(2.2, 0.5, 0.7), 0.0, EDGE)
	# A bed set up on its side against the wind, more bundles, a cartload.
	for made: Array in [["manji", Vector3(20.7, 0.40, -12.72), Vector3(-80, 4, 0), {}], ["bundle", Vector3(21.75, LANE + 0.02, -20.15), Vector3(0, 20, 0), {"size": 0.27, "cloth": "madder"}], ["bundle", Vector3(22.2, LANE + 0.02, -13.25), Vector3(0, 80, 0), {"size": 0.25, "cloth": "khes"}],
			["bundle", Vector3(22.75, LANE + 0.02, -13.05), Vector3(0, 10, 0), {"size": 0.22, "cloth": "turmeric"}], ["bedroll", Vector3(19.0, LANE + 0.02, -24.35), Vector3(0, 6, 0), {}]]:
		var piece := AssetFactory.create(made[0], made[3])
		piece.position = made[1]
		piece.rotation_degrees = made[2]
		parent.add_child(piece)
	Marks.on_ground(parent, "ash", Vector3(23.35, LANE, -18.55), Vector2(1.7, 1.5), 40.0, 0.9)
	for s: Array in [[21.2, -21.9, 1.5], [18.2, -17.0, 1.2], [23.2, -16.2, 1.6]]:
		Marks.on_ground(parent, "spill", Vector3(s[0], LANE, s[1]), Vector2(s[2], float(s[2]) * 0.8), float(s[0]) * 50.0, 0.5)
