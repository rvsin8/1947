extends Node3D
## A fictional stretch of platform in Amritsar, away from Lahore's collisions.
## Local zero is the floor, opposite the desk. The carriage stands behind us.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Shapes := preload("res://scripts/world/rail/station_shapes.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const Solid := preload("res://scripts/world/solid.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Person := preload("res://scripts/world/person.gd")

const ORIGIN := Vector3(320, 0, 0)
const WATER := Vector3(-4.8, 0.75, -2.65)
const BENCH := Vector3(4.8, 0.53, -2.65)
const BOOK := Vector3(0, 0.92, -2.15)
const INK := Color(0.13, 0.08, 0.045)
var tailor: Person
var daughter: Person
var register: Node3D
var cover: Node3D
var paper: Node3D
var clerk: Person
var carrier: Person
var cup: Node3D
var shirt: Node3D
var thread: Node3D


func build() -> void:
	name = "Amritsar"
	position = ORIGIN
	var kit := Craft.new(13847)
	Solid.box(self, Vector3(0, -0.25, 0), Vector3(38, 0.50, 8))
	for x in range(-15, 15):
		for z in range(-4, 4):
			kit.box("stone", Vector3(x * 1.24 + 0.62, -0.065, z + 0.5), Vector3(1.234, 0.13, 0.994), kit.vary(0.10) * 0.92)
	Solid.box(self, Vector3(0, 1, 3.96), Vector3(38, 2, 0.1), 0.0, Solid.Layer.EDGE)
	Solid.box(self, Vector3(0, 2, -3.92), Vector3(38, 4, 0.22))
	kit.box(Shapes.BRICK, Vector3(0, 2, -4.04), Vector3(38, 4.0, 0.36), Color(0.92, 0.81, 0.69))
	kit.box(Shapes.TRIM, Vector3(0, 0.54, -3.85), Vector3(38, 1.08, 0.13), Color(0.72, 0.65, 0.50))
	kit.box("timber", Vector3(0, 1.12, -3.77), Vector3(38, 0.08, 0.12), Shapes.TEAK)
	Shapes.iron_roof(kit, -18.0, 18.0, Vector2(-4.4, 4.1), Vector2(2.1, 3.65))
	for x: float in [-15.0, -9.0, -3.0, 3.0, 9.0, 15.0]:
		kit.set_at(Craft.place(x, 0, 1.35), func() -> void: Shapes.post(kit, 3.66))
		Solid.post(self, Vector3(x, 0, 1.35), 0.14, 3.65)
		kit.box("painted", Vector3(x, 2, -3.77), Vector3(1.52, 1.52, 0.09), Shapes.TEAK)
		for i in 13:
			kit.box("painted", Vector3(x, 1.34 + i * 0.108, -3.68), Vector3(1.36, 0.094, 0.08), Color(0.13, 0.31, 0.29), Vector3(-22, 0, 0))
	for side: float in [-1.0, 1.0]:
		Solid.box(self, Vector3(side * 7.45, 1, 0), Vector3(0.5, 2, 8), 0.0, Solid.Layer.EDGE)
		for j in 6:
			kit.set_at(Craft.place(side * 7.65, 0, -3.0 + j * 1.17, Vector3(0, j * 17, 0)), func() -> void:
				Things.folded(kit, [Color("694c33"), Color("665844"), Color("363c47")], Vector2(0.8, 0.9)))
		kit.set_at(Craft.place(side * 13, 0, -2.75), func() -> void: Shapes.bench(kit, 3.6))
	# Sign and book.
	kit.box("painted", Vector3(0, 2.74, -3.71), Vector3(3.62, 0.72, 0.12), Color(0.98, 0.84, 0.53))
	var letters := Shapes.letters("AMRITSAR", 0.34, INK)
	letters.position = Vector3(0, 2.74, -3.63)
	add_child(letters)
	_table(kit, BOOK, 2.18)
	_register_book()
	kit.set_at(Craft.place(0.93, BOOK.y, BOOK.z), func() -> void: Things.tumbler(kit))
	kit.set_at(Craft.place(BENCH.x, 0, BENCH.z), func() -> void: Shapes.bench(kit, 2.75))
	Solid.box(self, Vector3(BENCH.x, 0.33, BENCH.z), Vector3(2.75, 0.66, 0.6))
	var cloth := Craft.new(87)
	cloth.steady = true
	Things.folded(cloth, [Color("325370")])
	cloth.soft_box("cloth", Craft.place(0, 0.068, 0), Vector3(0.39, 0.056, 0.29), {"edge": 0.012, "cell": 0.09, "color": Color("4273aa")})
	cloth.box("cloth", Vector3(0.067, 0.098, 0), Vector3(0.15, 0.006, 0.17), Color("5688ba"))
	var red := Color("c33620")
	var cream := Color("ffebbd")
	cloth.rod("cloth", Vector3(0.01, 0.105, 0.04), Vector3(0.122, 0.105, 0.04), 0.007, cream)
	cloth.rod("cloth", Vector3(0.056, 0.105, 0.04), Vector3(0.056, 0.105, -0.055), 0.004, cream)
	for i in 12:
		var z := -0.05 + i * 0.006
		cloth.rod("cloth", Vector3(0.063, 0.105, z), Vector3(0.067 + i * 0.004, 0.105, z), 0.0035, red)
	for side in [-1, 1]:
		for n in 13:
			var z := -0.077 + n * 0.012
			cloth.rod("cloth", Vector3(0.067 + side * 0.07, 0.102, z), Vector3(0.067 + side * 0.07, 0.102, z + 0.006), 0.001, cream)
	shirt = cloth.hang(self, "BlueShirt", 0.0, false)
	shirt.transform = Craft.place(BENCH.x, 0.46, BENCH.z, Vector3(0, 12, 0))
	var loose := Craft.new(88)
	loose.steady = true
	loose.wire("cloth", [Vector3.ZERO, Vector3(0.012,0.008,-0.009), Vector3(0.024,0.012,-0.005), Vector3(0.033,0.003,-0.019)], 0.0018, red)
	thread = loose.hang(shirt, "LooseThread", 0.0, false)
	thread.position = Vector3(0.063, 0.105, -0.05)
	kit.set_at(Craft.place(5.65, 0, -2.12), func() -> void: Things.shoes(kit))
	_table(kit, WATER, 1.9)
	for x: float in [-5.37, -4.87]:
		var jar := AssetFactory.create("ghara", {"shape": "round", "scale": 0.78})
		add_child(jar)
		jar.position = Vector3(x, WATER.y, WATER.z)
	var brass := Craft.new()
	Things.tumbler(brass, 0.15)
	cup = brass.hang(self, "WaterCup")
	cup.position = WATER + Vector3(0.49, 0, 0.12)
	# A low stack of cloth beside the westbound family.
	kit.set_at(Craft.place(3.09, 0, -2.82, Vector3(0, -12, 0)), func() -> void:
		Things.folded(kit, [Color("693735"), Color("bd863d"), Color("16635e")], Vector2(0.53, 0.38)))
	tailor = _person("tailor", "keeper", Vector3(2.52, 0, -2.88))
	daughter = _person("daughter", "girl_up", Vector3(1.82, 0, -2.53))
	daughter.rotation.y = 0.58
	tailor.rotation.y = -0.38
	tailor.gaze = daughter
	daughter.gaze = tailor
	kit.hang(self, "Platform")
	for at: Vector3 in [BOOK + Vector3(-0.76, 0, 0), WATER + Vector3(0.76, 0, -0.13), BENCH + Vector3(-0.89, -0.07, 0)]:
		var lamp := AssetFactory.create("lantern", {"lit": true, "stand": true})
		add_child(lamp)
		lamp.position = at
		var light := OmniLight3D.new()
		light.position.y = 0.26
		light.light_color = Color(1, 0.74, 0.47)
		light.light_energy = 1.45
		light.omni_range = 4.5
		lamp.add_child(light)
	clerk = _person("clerk", "reader", Vector3(0, 0, -3.09))
	paper = clerk.carry("newspaper", Vector3(0, 1.02, 0.37), {"wide": 0.46, "tall": 0.33}, Vector3(24, 0, 0))
	carrier = _person("carrier", "aunt", Vector3(-5.98, 0, -2.12))
	carrier.rotation.y = 0.84
	var people := []
	for side: float in [-1.0, 1.0]:
		for i in 24:
			var at := Vector3(side * kit.rng.randf_range(8.3, 16.8), 0, kit.rng.randf_range(-2.3, 3.5))
			people.append([["keeper", "aunt", "girl_up", "lampman", "elder_up"][i % 5], at, kit.rng.randf_range(-180.0, 180.0)])
	Crowd.gather(self, "Queues", people, 40.0, false)


## Each half turns about the spine at half the thickness of the closed book.
func _register_book() -> void:
	var base := Craft.new()
	base.steady = true
	var blank := _paper_material()
	var paper_tint := Color("efdca9")
	for half in 2:
		var page := Craft.new()
		page.steady = true
		var side := 1.0 if half == 0 else -1.0
		page.box("cloth", Vector3(0.118, -0.017 * side, 0), Vector3(0.236, 0.005, 0.46), Color("811d19"))
		page.box("matt", Vector3(0.117, -0.008 * side, 0), Vector3(0.224, 0.014, 0.445), paper_tint)
		if half == 0:
			register = page.hang(self, "Register")
			register.position = BOOK + Vector3(-0.06, 0.020, 0.02)
		else:
			cover = page.hang(register, "Cover")
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.223, 0.443)
		var sheet := MeshInstance3D.new()
		sheet.name = "Sheet"
		sheet.mesh = plane
		sheet.material_override = blank
		sheet.position = Vector3(0.117, 0.0005 * side, 0)
		sheet.rotation.z = PI if half else 0.0
		(register if half == 0 else cover).add_child(sheet)
	base.rod("matt", Vector3(0.234, 0.006, -0.11), Vector3(0.27, 0.006, 0.11), 0.006, Color("ab6321"))
	base.rod("matt", Vector3(0.27, 0.006, 0.11), Vector3(0.272, 0.006, 0.125), 0.003, INK)
	base.hang(self, "Pencil").position = BOOK + Vector3(0, 0, 0.02)


func open_book() -> void:
	if not is_zero_approx(cover.rotation.z):
		return
	create_tween().tween_property(cover, "rotation:z", PI, 0.64).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Draw ink and rules into a single surface so thin strokes survive at a distance.
static func _stroke(sheet: Image, points: Array, width: int, colour: Color) -> void:
	for i in range(1, points.size()):
		var start: Vector2 = points[i - 1]
		var finish: Vector2 = points[i]
		var steps := maxi(1, ceili(start.distance_to(finish)))
		for j in steps + 1:
			var p := Vector2i(start.lerp(finish, float(j) / steps))
			sheet.fill_rect(Rect2i(p.x - width, p.y - width, width * 2 + 1, width * 2 + 1), colour)


static func ruled_sheet(kind := "") -> Image:
	var sheet := Image.create_empty(256, 512, false, Image.FORMAT_RGB8)
	sheet.fill(Color("eed8ae"))
	for x in 20:
		sheet.fill_rect(Rect2i(x, 0, 1, 512), Color("ac855a").lerp(Color("eed8ae"), x / 20.0))
	for i in 10:
		sheet.fill_rect(Rect2i(14, 42 + 47 * i, 230, 3), Color("b0a087"))
	sheet.fill_rect(Rect2i(27, 18, 3, 476), Color("bd7461"))
	if kind == "mine":
		for x: int in [81, 194]:
			var y := 128 if x == 81 else 155
			_stroke(sheet, [Vector2(x - 39, 304), Vector2(x - 37, y), Vector2(x + 36, y + 2), Vector2(x + 37, 305)], 4, INK)
			_stroke(sheet, [Vector2(x - 44, y - 12), Vector2(x + 45, y - 10)], 4, INK)
			_stroke(sheet, [Vector2(x, y), Vector2(x + 2, 306)], 2, INK)
			for step in 2:
				sheet.fill_rect(Rect2i(x - 43 - step * 4, 304 + step * 13, 86 + step * 8, 6), INK)
			sheet.fill_rect(Rect2i(x - 13, 236, 9, 13), INK)
	elif kind != "":
		_stroke(sheet, [Vector2(137, 25), Vector2(135, 482)], 2, INK)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1947
		for column in (1 if kind == "message" else 2):
			for row in 3:
				var path := []
				for i in rng.randi_range(11, 16):
					path.append(Vector2(40 + column * 108 + i * 6, 74 + row * 47 + rng.randf_range(-12, 9)))
				_stroke(sheet, path, 3, INK)
		if kind == "sail":
			_stroke(sheet, [Vector2(42, 325), Vector2(61, 351), Vector2(101, 351), Vector2(122, 325), Vector2(42, 325)], 3, INK)
			_stroke(sheet, [Vector2(74, 325), Vector2(74, 244), Vector2(115, 304), Vector2(74, 304)], 4, Color("992e24"))
	return sheet


static func _paper_material(kind := "") -> StandardMaterial3D:
	var sheet := ruled_sheet(kind)
	sheet.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(sheet)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 1.0
	return mat


func enter_report(kind: String) -> void:
	var sheet := register.get_node("Sheet") as MeshInstance3D
	sheet.material_override = _paper_material(kind)
	sheet.set_meta("entry", kind)


func clear_register() -> void:
	if paper.get_parent() != clerk:
		return
	paper.reparent(self)
	var start := paper.position
	var finish := BOOK + Vector3(0.54, 0.008, 0.10)
	var move := create_tween()
	move.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_method(func(t: float) -> void:
		clerk.lower_paper(t)
		paper.position = start.lerp(finish, t) + Vector3.UP * 0.045 * sin(PI * t)
		paper.rotation_degrees.x = lerpf(24.0, -90.0, t)
		paper.scale.z = lerpf(1.0, 0.08, smoothstep(0.58, 1.0, t))
	, 0.0, 1.0, 0.78)


## The stacks of bedding leave a narrow passage alongside the front queue.
func ask_at_front() -> void:
	carrier.gaze = null
	carrier.walk([Vector3(-6.83, 0, -1.65), Vector3(-6.88, 0, 1.94)], 1.56)


func bring_word(child: Node3D) -> void:
	carrier.walk([Vector3(-6.55, 0, 0.85), Vector3(-6.25, 0, -3.37),
			Vector3(-3.54, 0, -3.37), Vector3(-0.91, 0, -3.08)], 1.67)
	clerk.gaze = carrier
	await carrier.arrived
	carrier.turn_to(child.global_position)
	carrier.gaze = child


func _person(role: String, figure: String, at: Vector3) -> Person:
	var p := Person.new(role, figure)
	add_child(p)
	p.stand(at, 0.0)
	p.be(true)
	return p


func _table(kit: Craft, top: Vector3, width: float) -> void:
	kit.box("timber", top - Vector3.UP * 0.045, Vector3(width, 0.09, 0.82))
	Solid.box(self, top * Vector3(1, 0.5, 1), Vector3(width, top.y, 0.82))
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			kit.box("timber", top + Vector3(side * (width / 2 - 0.1), -top.y / 2, end * 0.30), Vector3(0.09, top.y, 0.09))


## The girl's hands are clasped. Wind the birthday marks round her forearm,
## leaving the new mark on the loose end where she can touch it.
func tie_strip(mark: String) -> void:
	if mark not in ["height", "door"] or daughter.has_node("WristStrip"):
		return
	var kit := Craft.new(1947)
	kit.steady = true
	var linen := Color("ffdf99")
	var axis := Vector3(0.30, 0.90, -0.34).normalized()
	for i in range(-3, 4):
		kit.ring("cloth", axis * i * 0.006, axis, 0.0235 + i * 0.0005, 0.005, linen, 16)
	var knot := Vector3(0.006, 0.01, 0.026)
	kit.lump("cloth", knot, Vector3(0.035, 0.027, 0.023), linen)
	kit.set_at(Transform3D(Basis(Vector3.BACK, 0.29) * Basis(Vector3.RIGHT, -0.25), knot), func() -> void:
		kit.box("cloth", Vector3(0, -0.08, 0), Vector3(0.046, 0.16, 0.004), linen)
		for x: float in [-0.019, 0.019]:
			kit.rod("cloth", Vector3(x, 0, 0.003), Vector3(x, -0.16, 0.003), 0.001, Color("8f6129"))
		for y: float in [-0.028, -0.055, -0.073]:
			kit.rod("cloth", Vector3(-0.014, y, 0.003), Vector3(0.014, y, 0.003), 0.002, Color("284261"))
		for side: float in [-1.0, 1.0]:
			var dy := 0.011 * side
			kit.rod("cloth", Vector3(-0.016, -0.115 + dy, 0.004), Vector3(0.016, -0.115 + (dy if mark == "height" else -dy), 0.004), 0.003, Color("c2241b")))
	var strip := kit.hang(daughter, "WristStrip", 0.0, false)
	strip.position = Vector3(0.041, 0.615, 0.128)
