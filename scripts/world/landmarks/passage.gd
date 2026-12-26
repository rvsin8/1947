extends Node3D
## A compressed, fictional ride. The railway is attested, the timing and scenery inferred.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Station := preload("res://scripts/world/rail/station_shapes.gd")
const Train := preload("res://scripts/world/rail/train_shapes.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Solid := preload("res://scripts/world/solid.gd")
const TIME := 24.0
const MINUTES := 90.0
const LAHORE := Vector3(-46, -3.74, 294.5)
const AMRITSAR := Vector3(-24, 0, 108)
const CITIES := ["Lahore", "Amritsar"]
const DISTANCE := 240.0
# Macfarquhar, Amritsar District, p. 175. Order is attested, distances compressed.
const DISTRICT := ["Atari", "Gurusar Sutlani", "Khasa", "Chheharta"]
const BOARDS := [-6.0, 25.0, 53.0, 82.0]
var coach := Node3D.new()
var elapsed := 0.0
var eastbound: bool


static func rank(amritsar: bool) -> Vector3:
	return AMRITSAR if amritsar else LAHORE


static func stand(parent: Node3D, amritsar: bool) -> void:
	var p := rank(amritsar)
	var cart := Craft.new(713)
	cart.here = Craft.place(p.x, p.y, p.z, Vector3(0, 180, 0))
	Station.tonga(cart, Color("354e4d") if amritsar else Color("773b2d"))
	cart.here = Craft.place(p.x - 1.5, p.y, p.z)
	Things.basket(cart, 0.31, 0.34)
	cart.here = Craft.place(p.x - 1.5, p.y + 0.24, p.z)
	Things.folded(cart, [Color("426086"), Color("f6d284")])
	cart.hang(parent, "StationCart")
	Solid.box(parent, p + Vector3(0, 0.7, -0.65), Vector3(1.64, 1.4, 3.04))
	Solid.post(parent, p + Vector3.LEFT * 1.5, 0.3, 0.46)
	var tree := Factory.create("tree", {"tall": 9.2, "spread": 5.2, "seed": 7})
	tree.position = p + Vector3(-4, 0, 2)
	parent.add_child(tree)
	Solid.post(parent, tree.position, 0.32, 4)


func _init(to_amritsar: bool) -> void:
	eastbound = to_amritsar
	name = "RailPassage"


func _district_line(land: Craft) -> void:
	# Run the parallel track beyond the visible district to avoid a dead end.
	for x in [-120, 0, 120]:
		land.set_at(Craft.place(x, 0, 5.1), func(): Station.track(land, -60, 60))
	for i in DISTRICT.size():
		var x: float = BOARDS[i]
		land.box("earth", Vector3(x, 0.1, -5.15), Vector3(16, 0.46, 6), Color("cdb290"))
		land.box("matt", Vector3(x, 0.34, -2.34), Vector3(16, 0.06, 0.36), Color("eddab4"))
		land.set_at(Craft.place(x, 0.33, -6.5), func(): Station.name_board(land, 5.6))
		var sign := Station.letters(DISTRICT[i], 0.32, Color("30251a"))
		sign.position = Vector3(x, 2.28, -6.39)
		add_child(sign)
		land.set_at(Craft.place(x - 5, 0.33, -5.4), func(): Station.bench(land, 2.2))
		land.set_at(Craft.place(x + 4, 0.33, -5.9), func(): Things.basket(land, 0.35, 0.44))


func passing() -> String:
	# Change at the midpoint so a one-frame fields caption cannot flash between signs.
	var x := coach.position.x
	if x < BOARDS.front() - 14.0 or x > BOARDS.back() + 14.0:
		return ""
	for i in range(1, DISTRICT.size()):
		if x < (BOARDS[i - 1] + BOARDS[i]) * 0.5:
			return DISTRICT[i - 1]
	return DISTRICT.back()


func _ready() -> void:
	var car := Craft.new(47)
	car.steady = true
	Train.coach(car, false)
	car.here = Craft.place(1.42, Train.FLOOR + 0.46, 0.94)
	Things.basket(car, 0.24, 0.28)
	car.hang(coach, "ThirdClass")
	add_child(coach)
	var land := Craft.new(62)
	land.box(
		"ground", Vector3(0, -0.29, 0), Vector3(650, 0.42, 560), Color("b7a474"), Vector3.ZERO, 0
	)
	for offset in [-120, 0, 120]:
		land.set_at(Craft.place(offset, 0, 0), func(): Station.track(land, -60, 60))
	_district_line(land)
	for end in [-1, 1]:
		var x: float = end * DISTANCE / 2
		land.box("matt", Vector3(x, 0.42, -6.1), Vector3(44, 1.00, 8), Color("b8a181"))
		land.box("matt", Vector3(x, 0.92, -2.24), Vector3(44, 0.04, 0.26), Color("efd5aa"))
		Station.iron_roof(land, x - 20, x + 20, Vector2(-12.6, 5.15), Vector2(-2.3, 4.55))
		for dx in [-17, -11, -5, 3, 9, 15]:
			land.set_at(Craft.place(x + dx, 0.92, -7), func(): Station.post(land, 3.8))
		land.set_at(Craft.place(x - 5, 0.92, -5), func(): Station.bench(land, 2.3))
		land.set_at(Craft.place(x - 0.6, 0.92, -5.7), func(): Station.name_board(land, 4.8))
		var sign := Station.letters(CITIES[1 if end > 0 else 0], 0.36, Color("2c251f"))
		sign.position = Vector3(x - 0.6, 2.87, -5.58)
		add_child(sign)
		var doors: Array = []
		for bay in [-10, -5, 0, 5, 10]:
			doors.append(["door", bay])
			doors.append(["window", bay + 1.85])
		var house := Factory.create("house", {"size": Vector3(27, 6, 7), "openings": {0: doors}})
		land.set_at(Craft.place(x + 5, 0.93, -4.2), func(): Things.basket(land, 0.42, 0.46))
		land.set_at(Craft.place(x + 6, 0.93, -4.2), func(): Things.pot(land))
		land.set_at(Craft.place(x - 9, 0.93, -4), func(): Things.bicycle(land))
		house.position = Vector3(x, 0, -16)
		add_child(house)
	# Staggered irrigation banks, a stand of trees and two settlements.
	for side in [-1, 1]:
		for plot in [
			[-83, 32, "8a9857"],
			[-45, 41, "a78d49"],
			[1, 48, "718457"],
			[50, 47, "c7a15c"],
			[87, 24, "989453"]
		]:
			var length: float = plot[1]
			land.box(
				"ground",
				Vector3(plot[0], -0.03, side * 38 + (2 if side > 0 else 0)),
				Vector3(length, 0.11, 60 if side > 0 else 64),
				Color(plot[2]),
				Vector3.ZERO,
				0
			)
			land.box(
				"earth",
				Vector3(plot[0] + length / 2, 0, side * 38 + (2 if side > 0 else 0)),
				Vector3(1.1, 0.6, 60 if side > 0 else 64),
				Color("b99168")
			)
		for i in 11:
			var at := Vector3(i * 19 - 95, 0, 8.4 if side > 0 else -8.6)
			land.rod("timber", at, at + Vector3.UP * 5.4, 0.09)
			land.box("timber", at + Vector3.UP * 5, Vector3(0.12, 0.11, 1.2))
			if i < 10:
				land.wire(
					"iron",
					[at + Vector3.UP * 5, at + Vector3(9.5, 4.4, 0), at + Vector3(19, 5, 0)],
					0.012,
					Color("43352c"),
					4
				)
	land.box("matt", Vector3(-22.5, 0.03, -38), Vector3(3.7, 0.05, 64), Color("629294"))
	for at in [Vector3(-49, 0, -11), Vector3(35, 0, -12), Vector3(61, 0, 11)]:
		var cart := Factory.create("cart")
		cart.position = at
		cart.rotation.y = 0.8
		add_child(cart)
		land.set_at(Craft.place(at.x + 1.7, 0, at.z), func(): Things.fodder(land, 0.96, 1.55))
	for at in [
		Vector3(-72, 0, -30),
		Vector3(-61, 0, -34),
		Vector3(-51, 0, -30),
		Vector3(26, 0, 28),
		Vector3(39, 0, 32),
		Vector3(57, 0, -24),
		Vector3(70, 0, -28)
	]:
		var house := Factory.create("house", {"size": Vector3(9, 4.2, 8), "far": true})
		house.position = at
		add_child(house)
	var grove: Array[Transform3D] = []
	for x in [-126, -101, -95, -82, -74, -42, -28, -24, 0, 5, 17, 27, 41, 52, 79, 83, 90, 101, 118]:
		for side in [-1, 1]:
			grove.append(
				Craft.place(x + side * 2, 0, side * (12 + absf(sin(x)) * 10), Vector3(0, x * 3, 0))
			)
	add_child(Factory.create_grove({"seed": 13, "tall": 9.4, "spread": 4.8}, grove))
	land.hang(self, "Line")
	advance(0)


func advance(delta: float) -> void:
	elapsed = minf(TIME, elapsed + delta)
	var t := smoothstep(0, TIME, elapsed)
	coach.position = Vector3((t - 0.5) * DISTANCE * (1 if eastbound else -1), 0.256, 0)


func description() -> String:
	var station := passing()
	if station != "":
		return "Passing " + station
	if elapsed < 5:
		return "From the cart to a wooden carriage. We find a place by the window."
	if elapsed < TIME - 5:
		return (
			"Through the fields toward Amritsar"
			if eastbound
			else "Through the fields toward Lahore"
		)
	return (
		"A cart will take us to the temple bank."
		if eastbound
		else "A cart will take us to Hazuri Bagh."
	)
