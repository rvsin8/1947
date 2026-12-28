extends Node3D
## The quarter around the railway station: the road that comes down from the south gate, the forecourt,
## the station with its clock, the platform and the tracks. It stands only while the story needs it.
## build() puts it up over a few frames; clear() takes it away and gives the far houses back.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const MeshKit := preload("res://scripts/core/mesh_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Gather := preload("res://scripts/world/gather.gd")
const Keepings := preload("res://scripts/world/detail/keepings.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Slate := preload("res://scripts/world/rail/slate.gd")
const Shapes := preload("res://scripts/world/rail/station_shapes.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const Boarding := preload("boarding.gd")
const Byway := preload("res://scripts/world/landmarks/byway.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const TrainShapes := preload("res://scripts/world/rail/train_shapes.gd")
const Ways := preload("res://scripts/world/ways.gd")
const OldCityRoad := preload("res://scripts/world/old_city/rail_approach.gd")

const STREET := -0.12
const FLOOR := 0.78  ## Of the hall and the platform.
const FRONT := 40.0
const BACK := 46.0
const EDGE := 52.9  ## Where the platform ends over the track.
const MIDDLE := -8.0
const WEST := -27.0
const EAST := 12.0
const PLATFORM_WEST := -46.0
const PLATFORM_EAST := 22.0
const CLOCK := Vector3(-8.0, 6.78, 39.93)
## Whoever waits "under the clock" stands about here.
const UNDER_CLOCK := Vector3(-8.0, STREET, 36.7)
const BOARD := Vector3(-6.1, 2.42, 45.42)
const BOARD_SIZE := Vector2(2.30, 1.36)
## Everything of the far town that stands in here makes room.
const ROOM := Rect2(-56.0, 19.0, 104.0, 51.0)
## Further along both tracks. Otherwise the town's distant houses are
## close enough to come through the windows as the carriage leaves.
const RIGHT_OF_WAY := Rect2(-174.0, 43.8, 348.0, 23.0)
const TERRACE := Rect2(40.0, 31.0, 42.0, 13.0)
const EDGE_LAYER := Solid.Layer.EDGE
const INK := Color(0.045, 0.040, 0.036)

# The houses along the station road: [middle, size, side that faces a road, doors and windows on it
# [kind, across, sill], colour of the door, manner].
const HOUSES: Array = [
	[Vector2(-16.3, 21.4), Vector3(6.4, 5.4, 6.6), MeshKit.RIGHT, [["door", 0.9], ["window", -1.7], ["window", 1.5, 3.5], ["window", -1.5, 3.5]], Fronts.BLUE, "arch"],
	[Vector2(-16.6, 28.6), Vector3(6.8, 3.6, 6.2), MeshKit.RIGHT, [["door", -1.2], ["window", 1.4]], Fronts.OCHRE, "panels"],
	[Vector2(-22.4, 37.1), Vector3(6.0, 4.8, 5.6), MeshKit.RIGHT, [["door", 1.2], ["window", -1.3], ["window", 0.2, 3.1]], Fronts.GREEN, "panels"],
	[Vector2(12.4, 20.3), Vector3(6.2, 3.5, 6.2), MeshKit.LEFT, [["door", 1.0], ["window", -1.4]], Fronts.TEAL, "panels"],
	[Vector2(12.6, 28.4), Vector3(6.6, 5.6, 6.8), MeshKit.LEFT, [["door", -1.3], ["window", 1.3], ["window", -1.2, 3.7], ["window", 1.4, 3.7]], Fronts.OXBLOOD, "arch"],
	[Vector2(20.6, 15.5), Vector3(7.4, 5.0, 6.0), MeshKit.RIGHT, [["door", 0.8], ["window", -1.5]], Fronts.BARE, "panels"],
	[Vector2(20.8, 23.4), Vector3(8.0, 3.3, 6.4), MeshKit.RIGHT, [["window", 1.2], ["door", -1.4]], Fronts.GREEN, "panels"],
	[Vector2(20.4, 30.6), Vector3(6.6, 4.4, 5.8), MeshKit.FRONT, [["door", 1.2], ["window", -1.4]], Fronts.BLUE, "arch"],
]
# Walls between them: from, to (x, z), height.
const WALLS: Array = [
	[-13.05, 15.9, -13.05, 18.3, 2.8], [-13.2, 24.5, -13.2, 25.7, 2.6],
	[7.9, 15.4, 8.8, 17.4, 2.7], [9.35, 23.2, 9.35, 25.2, 2.5], [15.8, 31.5, 17.3, 31.5, 2.9],
	[24.25, 9.2, 24.25, 12.7, 2.7], [24.5, 18.3, 24.5, 20.4, 2.6], [24.5, 26.4, 24.5, 33.4, 2.3], [23.9, -4.7, 23.9, 0.8, 2.4],
	[17.0, -12.3, 17.0, -9.4, 2.6], [17.0, -9.45, 18.6, -9.45, 2.6], [25.5, -10.6, 31.3, -10.6, 1.9],
	[31.2, -10.6, 31.2, 6.0, 2.1], [31.2, 6.0, 31.2, 22.5, 2.3], [31.2, 22.5, 31.2, 38.5, 2.1], [31.2, 38.5, 31.2, 53.2, 2.1],
	[12.0, 45.9, 20.0, 45.9, 1.9], [20.0, 45.9, 27.9, 45.9, 1.9],
	[-52.0, 64.0, -26.0, 64.0, 2.9], [-26.0, 64.0, 0.0, 64.0, 2.7], [0.0, 64.0, 26.0, 64.0, 2.9], [26.0, 64.0, 52.0, 64.0, 2.6],
	[-27.2, 45.8, -46.0, 45.8, 2.4],
	# Either side of the small square outside the south gate, where one could look, and walk, between the houses.
	[-8.35, 9.75, -10.75, 9.75, 2.7], [5.2, 9.65, 8.1, 9.65, 2.6],
]
## The houses of the streets (STREETS in lahore_stage.gd) that the child can come up to on the way to the station.
const NEARBY := Rect2(-18.0, -12.0, 44.0, 42.0)

var byway: Byway
var train: Train
var signal_arm: Node3D
## Those on the platform, and those in the train.
var waiting: Node3D
var aboard: Node3D
var building := false

var _unwanted := false
var boarding := Boarding.new()
var _hands: Array = []  # [the hour hand, the minute hand] of every clock
var _hidden: Array = []  # [the many of a kind, which one, where it stood]
var _still: Array[Node3D] = []
var _doorway: Array[StaticBody3D] = []


## Puts everything up. Between the parts a picture is drawn, so that a browser's page stays awake.
func build(stage: Node3D, walk_to_garden := false) -> void:
	name = "Station"
	building = true
	stage.add_child(self)
	if walk_to_garden:
		byway = Byway.new()
		add_child(byway)
	_make_room(stage)
	for part: Callable in [_build_road, _build_ground, _build_front, _build_hall, _build_platform, _build_line, _build_yard, OldCityRoad.dress.bind(self), _build_people]:
		part.call()
		await get_tree().process_frame
	_build_solids()
	_harden_streets(stage)
	Keepings.on_the_platform(self)
	if byway:
		byway.begin()
		await get_tree().process_frame
	if Gather.wanted():
		Gather.join(self, _still)
	train = Train.new()
	add_child(train)
	train.build()
	_fill_train()
	boarding.fit(self)
	await get_tree().process_frame
	show_time(7 * 60)
	building = false
	if _unwanted:
		clear()


func clear() -> void:
	if building:
		# Whoever leaves the story now has to let the masons finish.
		_unwanted = true
		visible = false
		return
	for h: Array in _hidden:
		(h[0] as MultiMesh).set_instance_transform(h[1], h[2])
	_hidden.clear()
	queue_free()


## Turns the hands of the clocks. They move on once a minute.
func show_time(minute: float) -> void:
	var m := floorf(minute)
	# Continue can bring up the station after the handbell. The minute
	# that released the line won't be struck again on that morning.
	if m >= Train.LEAVES - 5 and train.standing and is_zero_approx(signal_arm.rotation.z):
		free_line(true)
	for pair: Array in _hands:
		(pair[0] as Node3D).rotation.z = -TAU * m / 720.0
		(pair[1] as Node3D).rotation.z = -TAU * fposmod(m, 60.0) / 60.0


## The platform's edge stops the child, except where a door of the train stands open.
func open_doorway(on: bool) -> void:
	for body in _doorway:
		body.collision_layer = 0 if on else EDGE_LAYER


func _make_room(stage: Node3D) -> void:
	for many: MultiMeshInstance3D in stage.get_node("Town").find_children("*", "MultiMeshInstance3D", true, false):
		var mesh := many.multimesh
		for i in mesh.instance_count:
			var at := mesh.get_instance_transform(i)
			var p := Vector2(at.origin.x,at.origin.z)
			var away := byway != null and (Rect2(-181,-185,120,222).has_point(p) or Rect2(-68,7,36,32).has_point(p))
			if ROOM.has_point(p) or RIGHT_OF_WAY.has_point(p) or TERRACE.has_point(p) or away:
				_hidden.append([mesh, i, at])
				mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), at.origin - Vector3(0, 40, 0)))


# ---------------------------------------------------------------- the road

## A kit for what was built with a ruler.
static func _kit(chance: int) -> Craft:
	var kit := Craft.new(chance)
	kit.steady = true
	return kit


func _group(title: String) -> Node3D:
	var made := Node3D.new()
	made.name = title
	add_child(made)
	_still.append(made)
	return made


func _put(parent: Node3D, asset: String, at: Vector3, turn_deg := 0.0, params := {}, coarse := false) -> Node3D:
	var made := AssetFactory.create(asset, params, coarse)
	made.position = at
	made.rotation_degrees.y = turn_deg
	parent.add_child(made)
	return made


func _wall(parent: Node3D, a: Vector2, b: Vector2, tall: float) -> void:
	var way := (b - a).normalized()
	var turn := atan2(-way.y, way.x)
	var middle := (a + b) * 0.5
	var long := a.distance_to(b)
	_put(parent, "wall", Vector3(middle.x, STREET, middle.y), rad_to_deg(turn),
			{"size": Vector3(long + 0.10, tall - STREET, 0.42), "shift": Vector2(fposmod(a.x * 0.83 + a.y * 0.37, 3.0), 0)}, Gather.wanted())
	Solid.box(self, Vector3(middle.x, tall * 0.5, middle.y), Vector3(long, tall, 0.42), turn)


func _build_road() -> void:
	var road := _group("Road")
	var kit := Craft.new(1301)
	for h: Array in HOUSES:
		var at: Vector2 = h[0]
		var size: Vector3 = h[1]
		_put(road, "house", Vector3(at.x, STREET, at.y), 0.0, {"near": true, "size": size, "openings": {h[2]: h[3]}, "beams": [h[2]],
				"mumti": Vector2(signf(at.x) * -1.2, 0.9)})
		Solid.box(self, Vector3(at.x, size.y * 0.5, at.y), size)
		for o: Array in h[3]:
			var r := AssetFactory._opening_rect(o, size.y)
			var paint: Color = h[4]
			kit.set_at(Fronts.front([at, 0.0, size, h[2]]) * Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, r.position.y, 0)), func() -> void:
				if o[0] == "door":
					Fronts._panel_door(kit, r.size, paint, h[5])
				else:
					_shutters(kit, r.size, paint))
	kit.hang(self, "RoadFronts", 60.0)
	if not byway:
		_wall(road,Vector2(-20.0,31.6),Vector2(-20.0,34.55),2.8)
	for w: Array in WALLS:
		_wall(road, Vector2(w[0], w[1]), Vector2(w[2], w[3]), w[4])
	for t: Array in [[4.6, 34.6, 20.0, 0], [34.6, 2.0, 130.0, 1], [35.2, 15.5, 200.0, 0], [34.8, 27.5, 60.0, 1], [35.6, 41.0, 310.0, 0], [-23.4, 30.4, 90.0, 1], [16.4, 40.2, 240.0, 1]]:
		_put(road, "tree", Vector3(t[0], STREET, t[1]), t[2], [{"tall": 8.6, "spread": 3.5, "seed": 1}, {"tall": 6.8, "spread": 2.9, "seed": 2}][t[3]])
	Solid.post(self, Vector3(4.6, STREET, 34.6), 0.32, 3.0)
	Solid.post(self, Vector3(16.4, STREET, 40.2), 0.30, 3.0)


## Two boarded leaves, one of them ajar.
func _shutters(kit: Craft, size: Vector2, paint: Color) -> void:
	for s: float in [-1.0, 1.0]:
		kit.set_at(Craft.place(s * size.x * 0.5, 0, 0.03, Vector3(0, s * (24.0 if s > 0.0 else 8.0), 0)), func() -> void:
			for i in 4:
				kit.box("painted", Vector3(-s * size.x * 0.125 * (i + 0.5), size.y * 0.5, 0), Vector3(size.x * 0.125 - 0.004, size.y, 0.024), paint * kit.rng.randf_range(0.85, 1.12))
			for y: float in [0.16, 0.84]:
				kit.box("painted", Vector3(-s * size.x * 0.25, size.y * y, 0.02), Vector3(size.x * 0.48, 0.07, 0.022), paint * 0.9))
	kit.box("painted", Vector3(0, -0.03, 0.05), Vector3(size.x + 0.20, 0.06, 0.14), Fronts.BARE)
	kit.box("painted", Vector3(0, size.y + 0.04, 0.04), Vector3(size.x + 0.20, 0.09, 0.12), Fronts.BARE)


func _build_ground() -> void:
	var ground := _group("Earth")
	var trails: Array = []
	for link: Array in Ways.LINKS:
		var a: Vector3 = Ways.POINTS[link[0]]
		var b: Vector3 = Ways.POINTS[link[1]]
		if maxf(a.z, b.z) > 9.5 or minf(a.x, b.x) > 23.0:
			trails.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	var wet: Array = [[-11.6, 34.6, 1.0, 0.7], [6.4, 35.4, 1.3, 0.8], [-9.9, 17.2, 0.7, 0.55], [27.9, 12.0, 1.4, 0.55], [1.6, 12.6, 0.9, 0.5], [14.4, 37.2, 1.2, 0.6]]
	var at := func(p: Vector2) -> Array:
		var near := 9.0
		for t: Array in trails:
			near = minf(near, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[0], t[1])))
		var r := 0.0
		for w: Array in wet:
			r = maxf(r, float(w[3]) * exp(-pow(p.distance_to(Vector2(w[0], w[1])) / float(w[2]), 2.0)))
		var y := STREET + 0.022 + 0.012 * sin(p.x * 1.3 + 0.7) * cos(p.y * 1.1) + 0.006 * sin(p.x * 3.7 + p.y * 2.9)
		# Two ruts down the cart road and before the station.
		if p.x > 24.6:
			y -= 0.030 * (exp(-pow((p.x - 26.6) / 0.16, 2.0)) + exp(-pow((p.x - 28.0) / 0.16, 2.0)))
		return [y, Color(r, 1.0 - smoothstep(0.5, 3.2, near), 0.55 * smoothstep(1.2, 4.0, near), 1.0)]
	Ground.stretch(ground, "street", Rect2(-26.0, 10.0, 57.4, 30.2), 0.6 if Gather.wanted() else 0.42, at)
	Ground.stretch(ground, "street", Rect2(24.0, -10.4, 7.4, 20.4), 0.6 if Gather.wanted() else 0.42, at)
	Ground.stretch(ground, "street", Rect2(12.0, 40.2, 19.4, 13.0), 0.7, at)


# ---------------------------------------------------------------- the building

func _build_front() -> void:
	var kit := _kit(1860)
	# The middle, with the way in and the clock.
	kit.set_at(Craft.place(MIDDLE, 0, FRONT, Vector3(0, 180, 0)), func() -> void:
		Shapes.arcade(kit, -4.0, 4.0, STREET, 8.2, 0.55, [[-2.55, 0.92, 3.30, FLOOR, 0.92], [0.0, 1.05, 3.45, FLOOR, 1.05], [2.55, 0.92, 3.30, FLOOR, 0.92]])
		for y: float in [5.02, 8.02]:
			kit.box(Shapes.TRIM, Vector3(0, y, 0.03), Vector3(8.0, 0.15, 0.16), Color.WHITE, Vector3.ZERO, 0.014)
		Shapes.battlements(kit, -4.0, 4.0, 8.2, 0.42)
		kit.ring(Shapes.TRIM, Vector3(0, CLOCK.y, 0.02), Vector3.BACK, 1.14, 0.10, Color.WHITE, 36, 8)
		for s: float in [-1.0, 1.0]:
			kit.set_at(Craft.place(s * 5.35, 0, 0.45), func() -> void: Shapes.tower(kit, 0.0, 2.7, 1.5, 11.0)))
	# The wings, with a row of windows behind shutters.
	for wing: Array in [[EAST, MIDDLE + 4.9, [9.9, 7.0, 4.1, 1.2]], [MIDDLE - 4.9, WEST, [-15.6, -18.6, -21.6, -24.6]]]:
		kit.set_at(Craft.place(0, 0, FRONT + 0.25, Vector3(0, 180, 0)), func() -> void:
			var arches: Array = []
			for x: float in wing[2]:
				arches.append([-x, 0.58, 3.0, 1.62, 0.58])
			Shapes.arcade(kit, -float(wing[0]), -float(wing[1]), STREET, 5.15, 0.45, arches)
			kit.box(Shapes.TRIM, Vector3(-(float(wing[0]) + float(wing[1])) * 0.5, 0.42, 0.03), Vector3(float(wing[0]) - float(wing[1]), 0.12, 0.14), Color.WHITE, Vector3.ZERO, 0.012)
			Shapes.battlements(kit, -float(wing[0]), -float(wing[1]), 5.15, 0.36)
			for x: float in wing[2]:
				_louvres(kit, Vector3(-x, 1.62, -0.24), Vector2(1.14, 1.96)))
	# The steps up to the hall, between low cheeks.
	for i in 6:
		var top := STREET + 0.15 * (i + 1)
		var from := FRONT - 2.10 + i * 0.35
		kit.box("stone", Vector3(MIDDLE, (STREET + top) * 0.5, (from + FRONT) * 0.5), Vector3(8.2, top - STREET, FRONT - from), kit.vary(0.08) * 0.95, Vector3.ZERO, 0.022)
	for s: float in [-1.0, 1.0]:
		kit.box(Shapes.BRICK, Vector3(MIDDLE + s * 4.32, 0.34, FRONT - 1.05), Vector3(0.44, 0.92, 2.2), Color.WHITE, Vector3.ZERO, 0.02)
		kit.box("stone", Vector3(MIDDLE + s * 4.32, 0.84, FRONT - 1.05), Vector3(0.56, 0.11, 2.3), Color.WHITE, Vector3.ZERO, 0.014)
	# Pale enamel keeps the station name legible in the tower's shade.
	kit.box("gloss", Vector3(MIDDLE, 5.31, FRONT - 0.032), Vector3(2.59, 0.43, 0.05), Shapes.IRON, Vector3.ZERO, 0.018)
	kit.box("matt", Vector3(MIDDLE, 5.31, FRONT - 0.063), Vector3(2.53, 0.39, 0.018), Shapes.CREAM, Vector3.ZERO, 0.006)
	kit.hang(self, "StationFront")
	var name_plate := Shapes.letters("LAHORE", 0.27, INK)
	name_plate.position = Vector3(MIDDLE, 5.31, FRONT - 0.081)
	name_plate.rotation_degrees.y = 180.0
	add_child(name_plate)
	_hang_clock(Transform3D(Basis(Vector3.UP, PI), CLOCK), 1.02)


## Slats behind a window, one of the leaves pushed open a little.
func _louvres(kit: Craft, foot: Vector3, size: Vector2) -> void:
	kit.box("dark", foot + Vector3(0, size.y * 0.5, -0.10), Vector3(size.x, size.y + 0.3, 0.03))
	for s: float in [-1.0, 1.0]:
		var open := 1.0 if s > 0.0 else 0.0
		kit.set_at(Craft.place(foot.x + s * size.x * 0.5, foot.y, foot.z, Vector3(0, s * 30.0 * open, 0)), func() -> void:
			var half := size.x * 0.5
			for x: float in [0.035, half - 0.035]:
				kit.box("painted", Vector3(-s * x, size.y * 0.5, 0), Vector3(0.07, size.y, 0.045), Fronts.GREEN * 0.9)
			for i in 11:
				kit.box("painted", Vector3(-s * half * 0.5, 0.10 + i * (size.y - 0.16) / 10.5, 0), Vector3(half - 0.12, 0.13, 0.016), Fronts.GREEN * kit.rng.randf_range(0.9, 1.25), Vector3(28, 0, 0), 0.0))


func _hang_clock(at: Transform3D, r: float) -> void:
	var clock := Node3D.new()
	clock.name = "Clock"
	clock.transform = at
	add_child(clock)
	var kit := _kit(3)
	Shapes.clock_face(kit, r)
	kit.hang(clock, "Face")
	var pair: Array = []
	for hand: Array in [[r * 0.52, r * 0.085, 0.030], [r * 0.80, r * 0.058, 0.044]]:
		var one := _kit(4)
		Shapes.clock_hand(one, hand[0], hand[1])
		var made := one.hang(clock, "Hand", 0.0, false)
		made.position.z = hand[2]
		pair.append(made)
	_hands.append(pair)


func _build_hall() -> void:
	var kit := _kit(1861)
	# Towards the platform: three ways through and, along the wings, doors and windows.
	kit.set_at(Craft.place(0, 0, BACK), func() -> void:
		var arches: Array = []
		for x: float in [-24.6, -21.6]:
			arches.append([x, 0.58, 3.0, 1.62, 0.58])
		arches.append([-17.6, 0.72, 2.75, FLOOR, 0.72])
		for x: float in [-11.6, -8.6, -3.6]:
			arches.append([x, 0.95, 2.95, FLOOR, 0.95])
		arches.append([1.2, 0.72, 2.75, FLOOR, 0.72])
		for x: float in [4.1, 7.0, 9.9]:
			arches.append([x, 0.58, 3.0, 1.62, 0.58])
		Shapes.arcade(kit, WEST, EAST, STREET, 5.15, 0.45, arches)
		Shapes.battlements(kit, WEST, EAST, 5.15, 0.36)
		for x: float in [-24.6, -21.6, 4.1, 7.0, 9.9]:
			_louvres(kit, Vector3(x, 1.62, -0.24), Vector2(1.14, 1.96))
		for x: float in [-17.6, 1.2]:
			kit.set_at(Craft.place(x, FLOOR, -0.22), func() -> void:
				kit.box("dark", Vector3(0, 1.35, -0.08), Vector3(1.44, 2.7, 0.03))
				for s: float in [-1.0, 1.0]:
					kit.box("painted", Vector3(s * 0.36, 1.25, 0), Vector3(0.68, 2.5, 0.05), Fronts.GREEN, Vector3.ZERO, 0.008)
					for y: float in [0.55, 1.85]:
						kit.box("painted", Vector3(s * 0.36, y, 0.03), Vector3(0.48, 0.95, 0.03), Fronts.GREEN * 1.2, Vector3.ZERO, 0.010)))
	# The ends of the building, its flat roof, and the hall's own walls, floor and ceiling.
	for x: float in [WEST + 0.2, EAST - 0.2]:
		kit.box(Shapes.BRICK, Vector3(x, 2.5, 43.1), Vector3(0.4, 5.3, 5.7), Color.WHITE, Vector3.ZERO, 0.03)
	kit.box("earth", Vector3((WEST + EAST) * 0.5, 5.12, 43.1), Vector3(EAST - WEST - 0.3, 0.12, 5.7))
	for x: float in [MIDDLE - 6.0, MIDDLE + 6.0]:
		kit.box(Shapes.TRIM, Vector3(x, 2.5, 43.1), Vector3(0.36, 5.2, 5.5), Color.WHITE, Vector3.ZERO, 0.02)
		kit.box("painted", Vector3(x + (0.20 if x < MIDDLE else -0.20), 1.38, 43.1), Vector3(0.03, 1.20, 5.4), Color(0.17, 0.075, 0.045))
	for i in 9:
		for k in 4:
			kit.box("stone", Vector3(MIDDLE - 6.0 + (i + 0.5) * 1.333, FLOOR - 0.06, FRONT + 0.1 + (k + 0.5) * 1.5), Vector3(1.325, 0.12, 1.492), kit.vary(0.10) * 0.88, Vector3.ZERO, 0.006)
	for i in 7:
		kit.box("beam", Vector3(MIDDLE - 5.4 + i * 1.8, 4.92, 43.1), Vector3(0.20, 0.24, 5.5))
	kit.box("timber", Vector3(MIDDLE, 5.02, 43.1), Vector3(12.0, 0.05, 5.6), Color(0.85, 0.82, 0.78))
	kit.set_at(Craft.place(MIDDLE - 5.79, FLOOR, 43.7, Vector3(0, 90, 0)), func() -> void: Shapes.ticket_window(kit))
	# The board with the trains, between two of the ways through.
	kit.set_at(Craft.place(BOARD.x, BOARD.y, BOARD.z, Vector3(0, 180, 0)), func() -> void: Shapes.board(kit, Slate.SIZE))
	for x: float in [MIDDLE + 4.2]:
		kit.set_at(Craft.place(x + 1.2, FLOOR, 43.0, Vector3(0, -90, 0)), func() -> void: Shapes.bench(kit, 2.2))
	kit.hang(self, "Hall")
	_write_board()


## The clerk's fictional slate. Distances in millimetres from the top left,
## then width, height, chalk, pressure and fall per letter.
const TRAINS: Array = [
	["WEDNESDAY 13", 673, 51, 956, 92, "#ac0000", 2.16, -0.7],
	["AMRITSAR", 113, 294, 1110, 195, "#f80000", 2.45, -1.4],
	["8.40", 1414, 223, 753, 229, "#ff0000", 2.76, 0.4],
	["KASUR", 147, 711, 454, 104, "#a40000", 2.21, 0.7],
	["RAWALPINDI", 144, 911, 920, 106, "#9f0000", 2.0, -1.8],
	["MULTAN", 142, 1095, 582, 107, "#9d0000", 2.1, -1.1],
	["NOT RUNNING", 1426, 706, 756, 100, "#a30000", 2.40, -0.3],
	["LATE", 1421, 905, 339, 103, "#a30000", 2.1, -1.5],
	["11.15", 1426, 1085, 385, 109, "#a80000", 2.3, 0.7]
]


func _write_board() -> void:
	var board := Slate.writing(TRAINS)
	board.position = BOARD + Vector3(0, 0, -0.017)
	board.rotation_degrees.y = 180.0
	add_child(board)


# ---------------------------------------------------------------- the platform and the line

func _build_platform() -> void:
	var ground := _group("Platform")
	var long := PLATFORM_EAST - PLATFORM_WEST
	var kit := _kit(1862)
	# Slabs, worn paler where people walk, and the ramp down to the yard.
	for i in 48:
		for k in 5:
			var pale := Color(0.92, 0.94, 0.94) if k in [2, 3] else Color(0.66, 0.705, 0.72)
			kit.box("stone", Vector3(PLATFORM_WEST + (i + 0.5) * long / 48.0, FLOOR - 0.05, BACK + (k + 0.5) * 1.26), Vector3(long / 48.0 - 0.008, 0.10, 1.252),
					kit.vary(0.09) * pale, Vector3.ZERO, 0.005)
	for k in 5:
		kit.box("stone", Vector3(PLATFORM_EAST + 3.52, (FLOOR + STREET) * 0.5 - 0.05, BACK + (k + 0.5) * 1.26), Vector3(7.12, 0.10, 1.252), kit.vary(0.09) * 0.84,
				Vector3(0, 0, -rad_to_deg(atan2(FLOOR - STREET, 7.0))), 0.005)
	var blocks := int(long / 1.42)
	for i in blocks:
		var x := PLATFORM_WEST + (i + 0.5) * long / blocks
		kit.box("stone", Vector3(x, FLOOR - 0.07, EDGE - 0.29), Vector3(long / blocks - 0.012, 0.20, 0.58), kit.vary(0.07) * 1.12, Vector3.ZERO, 0.016)
	kit.box(Shapes.BRICK, Vector3(PLATFORM_WEST + long * 0.5, 0.26, EDGE - 0.20), Vector3(long, 0.80, 0.34), Color(0.75, 0.72, 0.70))
	# The iron roof on its posts.
	Shapes.dado(kit, FLOOR, BACK)
	# A reader in one of the carriages has only a moment to catch it.
	var enamel := Vector3(-14.78, 3.20, BACK)
	kit.set_at(Transform3D(Basis.IDENTITY, enamel), func() -> void: Shapes.wall_plate(kit))
	var plate := Shapes.letters("LAHORE", 0.238, Color(0.974, 0.89, 0.665), false)
	plate.position = enamel + Vector3(0, 0.005, 0.076)
	add_child(plate)
	Shapes.iron_roof(kit, -38.0, 14.0, Vector2(BACK + 0.05, 5.02), Vector2(51.6, 4.42))
	for i in 9:
		kit.set_at(Craft.place(-36.6 + i * 6.1, FLOOR, 50.55, Vector3(0, 180, 0)), func() -> void: Shapes.post(kit, 3.62))
	for b: Array in [[-19.6, 46.75], [-15.0, 46.75], [6.4, 46.75], [16.8, 47.4]]:
		kit.set_at(Craft.place(b[0], FLOOR, b[1]), func() -> void: Shapes.bench(kit, 2.1))
	for x: float in [-41.5, 18.4]:
		kit.set_at(Craft.place(x, FLOOR, 50.6), func() -> void: Shapes.lamp_post(kit))
	# The station's name, for those who arrive.
	kit.set_at(Craft.place(-30.6, FLOOR, 49.3, Vector3(0, 90, 0)), func() -> void: Shapes.name_board(kit, 2.6))
	# Water for the travellers: jars on a stand, in the shade of the wall.
	kit.box("timber", Vector3(-5.2, FLOOR + 0.44, 46.72), Vector3(1.7, 0.06, 0.55), Color(0.9, 0.85, 0.8))
	for x: float in [-5.95, -4.45]:
		for z: float in [46.5, 46.94]:
			kit.box("timber", Vector3(x, FLOOR + 0.21, z), Vector3(0.07, 0.42, 0.07), Color(0.85, 0.8, 0.75))
	kit.set_at(Craft.place(-4.70, FLOOR + 0.47, 46.72), func() -> void: Things.tumbler(kit))
	var things := kit.hang(self, "PlatformThings")
	# The canopy is architecture. Keep its shadow on the lightest preset
	# without drawing the hundreds of separate paving faces a second time.
	things.get_node("rust").remove_from_group(Craft.SMALL)
	things.get_node("glass").remove_from_group(Craft.SMALL)
	things.get_node("glass").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j: Array in [[-5.72, "round"], [-5.18, "jar"]]:
		_put(ground, "ghara", Vector3(j[0], FLOOR + 0.47, 46.72), 30.0, {"shape": j[1], "scale": 0.72})
	for s: float in [-1.0, 1.0]:
		var words := Shapes.letters("LAHORE", 0.40, INK)
		words.position = Vector3(-30.6 + s * 0.034, FLOOR + 1.95, 49.3)
		words.rotation_degrees.y = s * 90.0
		add_child(words)
	# A clock over the platform, to be read from both sides.
	var iron := _kit(9)
	iron.rod("gloss", Vector3(-8.6, 4.50, 49.6), Vector3(-8.6, 3.92, 49.6), 0.025, Shapes.IRON)
	iron.box("gloss", Vector3(-8.6, 3.52, 49.6), Vector3(0.12, 0.80, 0.80), Shapes.IRON, Vector3.ZERO, 0.03)
	iron.hang(self, "ClockCase")
	for s: float in [-1.0, 1.0]:
		_hang_clock(Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(-8.6 + s * 0.10, 3.52, 49.6)), 0.34)


func _build_line() -> void:
	var kit := _kit(1864)
	for z: float in Train.BOTH_TRACKS:
		kit.set_at(Craft.place(0, STREET + 0.004, z), func() -> void: Shapes.track(kit, -150.0, 140.0))
	kit.hang(self, "Rails", 0.0, false)
	var yard := _kit(1865)
	# Leave the centre of the siding clear. This way the last carriage
	# uncovers a platform rather than another wall of rolling stock.
	_across_the_line(yard)
	_beyond_the_platform(yard)
	for i in 6:
		var x := -48.0 + i * 9.4 if i < 3 else 14.8 + (i - 3) * 9.4
		yard.set_at(Craft.place(x, STREET + 0.004, Train.SECOND_TRACK), func() -> void:
			Shapes.wagon(yard, 8.3, [Color(0.13, 0.050, 0.034), Color(0.115, 0.105, 0.095), Color(0.15, 0.060, 0.035), Color(0.10, 0.098, 0.092)][i % 4]))
	yard.set_at(Craft.place(34.6, STREET, 52.0), func() -> void: Shapes.signal_post(yard))
	yard.hang(self, "Yard")
	var arm := _kit(6)
	Shapes.signal_arm(arm)
	signal_arm = arm.hang(self, "SignalArm")
	signal_arm.position = Vector3(34.6, STREET + 5.55, 51.86)
	signal_arm.rotation_degrees.y = 90.0


## Across both tracks, behind the rail the child cannot cross. No crowd
## here. A porter has put a trolley aside, and the bench is empty.
func _across_the_line(kit: Craft) -> void:
	var far := _group("Across")
	kit.box(Shapes.BRICK, Vector3(-10, 0.22, 62.65), Vector3(43.6, 0.73, 2.38), Color(0.78, 0.72, 0.68))
	for i in 32:
		var x := -31.7 + i * 1.36 + 0.68
		kit.box("stone", Vector3(x, FLOOR - 0.10, 62.60), Vector3(1.35, 0.20, 2.55), kit.vary(0.095), Vector3.ZERO, 0.012)
		kit.box("stone", Vector3(x, FLOOR - 0.042, 61.29), Vector3(1.35, 0.112, 0.14), kit.vary(0.055) * 1.32, Vector3.ZERO, 0.008)
	kit.set_at(Craft.place(-12.12, FLOOR, 63.07), func() -> void: Shapes.name_board(kit, 3.46))
	var name_board := Shapes.letters("LAHORE", 0.389, INK)
	name_board.position = Vector3(-12.12, FLOOR + 1.95, 63.033)
	name_board.rotation_degrees.y = 180.0
	add_child(name_board)
	for x: float in [-8.38, -20.8]:
		kit.set_at(Craft.place(x, FLOOR, 63.10, Vector3(0, 180, 0)), func() -> void: Shapes.bench(kit, 2.28))
	kit.set_at(Craft.place(-16.4, FLOOR, 62.36, Vector3(0, -11.0, 0)), func() -> void:
		Shapes.trolley(kit)
		kit.set_at(Craft.place(-0.18, 0.566, 0), func() -> void:
			Things.folded(kit, [Color(0.046, 0.095, 0.144), Shapes.CREAM, Color(0.035, 0.076, 0.121)], Vector2(0.76, 0.49))))
	for x: float in [-4.12, -4.64]:
		_put(far, "ghara", Vector3(x, FLOOR, 62.93), x * 21.0, {"shape": "round" if x < -4.5 else "jar", "scale": 0.91})
	_put(far, "tree", Vector3(-2.46, STREET, 65.48), 105.0, {"tall": 9.4, "spread": 4.72, "seed": 1, "sprays": 66, "spray_size": 0.81}, true)
	_put(far, "tree", Vector3(-20.8, STREET, 65.93), 30.0, {"tall": 6.1, "spread": 3.49, "seed": 2, "sprays": 56, "spray_size": 0.77}, true)
	Shapes.telegraph(kit, 63.52, -23.2, 4, 13.3)


## First the signal, then the wires beside the line, then the trees
## behind the brick boundary. All stay in town when the train leaves.
func _beyond_the_platform(kit: Craft) -> void:
	# Keep this row in a separate batch. The station and the far end of
	# the ride are rarely in the same view.
	var row := Node3D.new()
	row.name = "AlongTheLine"
	add_child(row)
	var fronts := _kit(1940)
	_terrace(row, fronts)
	fronts.hang(row, "Shutters", 0.0, false)
	Gather.join(row, [row], [], row.name)
	Shapes.telegraph(kit, 50.36, 41.0, 7, 14.2, STREET)
	for bank: Array in [[32, 52, 47.2, 1.16], [52, 61, 47.2, 0.67], [61, 92, 47.2, 1.72],
			[92, 126, 47.2, 1.13], [52, 134, 63.9, 1.90]]:
		Shapes.boundary(kit, bank[0], bank[1], bank[2], bank[3])
	var spots: Array[Transform3D] = []
	for t: Array in [[44.1, 45.11, 1.02], [48.5, 45.67, 0.81], [63.8, 45.22, 1.12],
			[79.6, 45.38, 0.84], [84.6, 45.09, 1.04], [94.5, 45.46, 0.92]]:
		spots.append(Craft.place(t[0], STREET, t[1], Vector3(0, t[0] * 9, 0), t[2]))
	row.add_child(AssetFactory.create_grove({"tall": 7.8, "spread": 3.47, "seed": 1, "sprays": 54, "spray_size": 0.82}, spots))


## The last few homes pass the windows much closer than the far town.
## Leave a glimpse down the street between two of the roofs.
func _terrace(row: Node3D, kit: Craft) -> void:
	for house: Array in [[46.0, 38.0, 4.86, Fronts.OCHRE], [52.64, 38.0, 3.12, Fronts.BLUE],
			[59.28, 38.0, 3.76, Fronts.GREEN], [69.6, 39.46, 5.38, Fronts.TEAL], [76.24, 39.46, 3.2, Fronts.OXBLOOD]]:
		var size := Vector3(6.60, house[2], 5.82)
		var at := Vector3(house[0], STREET, house[1])
		var windows := [["door", -1.75], ["window", 0.30], ["window", 1.61]]
		if size.y > 4.5:
			windows.append_array([["window", -1.75, 3.04], ["window", 1.61, 3.04]])
		_put(row, "house", at, 0, {"size": size, "openings": {MeshKit.FRONT: windows}, "eave": size.y < 4, "parapet": 0.48}, true)
		var front := at + Vector3.BACK * size.z * 0.5
		for opening: Array in windows:
			var r := AssetFactory._opening_rect(opening, size.y)
			var sill := front + Vector3(r.get_center().x, r.position.y + size.y * 0.5, 0)
			kit.set_at(Transform3D(Basis.IDENTITY, sill), func() -> void:
				if opening[0] == "door":
					Fronts._panel_door(kit, r.size, house[3], "panels")
				else:
					_shutters(kit, r.size, house[3]))
	_put(row, "cloth_line", Vector3(52.64, STREET + 3.12, 39.45), -8.0,
			{"long": 4.7, "high": 1.85, "posts": true, "slack": 0.14,
			"cloths": [["indigo", 1.0, 1.4, 1.0], ["quilt", 2.53, 1.27, 0.93], ["madder", 3.96, 0.91, 0.72]]}, true)


## The signal's arm lies level until the line is free, then it drops.
func free_line(on: bool) -> void:
	signal_arm.rotation_degrees.z = -42.0 if on else 0.0


# ---------------------------------------------------------------- what stands about, and who

func _build_yard() -> void:
	var yard := _group("Luggage")
	# Belongings in heaps, before the station and on the platform: [asset, x, z, turn, settings].
	for g: Array in [
			["trunk", -14.6, 36.4, 14.0, {}], ["bedroll", -14.0, 35.6, 70.0, {}], ["bundle", -15.3, 35.7, 20.0, {"size": 0.27, "cloth": "madder"}],
			["trunk", 0.6, 37.3, -12.0, {}], ["trunk", 1.7, 37.6, 6.0, {}], ["bundle", 0.9, 36.5, 40.0, {"size": 0.25, "cloth": "indigo"}], ["bedroll", 2.5, 36.9, 96.0, {}],
			["bundle", 8.4, 36.8, 0.0, {"size": 0.26, "cloth": "turmeric"}], ["sack", 9.2, 37.0, 0.0, {"tall": 0.6, "fat": 0.24, "n": 1.0}],
			["sack", 14.6, 43.6, 0.0, {"tall": 0.62, "fat": 0.25, "n": 2.0}], ["sack", 15.2, 43.9, 0.0, {"tall": 0.58, "fat": 0.24, "n": 3.0}], ["sack", 15.9, 43.5, 0.0, {"tall": 0.6, "fat": 0.25, "n": 4.0}], ["sack", 15.3, 43.1, 0.0, {"tall": 0.55, "fat": 0.25, "n": 5.0}],
			["trunk", -17.2, 50.0, 80.0, {}], ["bedroll", -17.0, 49.2, 100.0, {}], ["bundle", -16.4, 50.6, 0.0, {"size": 0.26, "cloth": "khes"}],
			["trunk", -3.0, 50.8, 10.0, {}], ["bundle", -2.1, 50.9, 70.0, {"size": 0.24, "cloth": "madder"}], ["bedroll", -3.4, 50.0, 12.0, {}],
			["trunk", 6.4, 50.6, 95.0, {}], ["bundle", 6.9, 49.6, 10.0, {"size": 0.28, "cloth": "indigo"}], ["trunk", -26.2, 50.7, 20.0, {}], ["bundle", -25.405, 50.9, 60.0, {"size": 0.25, "cloth": "turmeric"}],
			["bedroll", -26.6, 49.9, 40.0, {}]]:
		var y := FLOOR if float(g[2]) > BACK else STREET + 0.02
		_put(yard, g[0], Vector3(g[1], y, g[2]), g[3], g[4])
		Solid.box(self, Vector3(g[1], y + 0.3, g[2]), Vector3(0.75, 0.6, 0.55), deg_to_rad(g[3]), EDGE_LAYER)
	for c: Array in [[11.6, 38.2, 74.0], [28.9, 24.6, 4.0], [26.0, 40.6, -30.0]]:
		_put(yard, "cart", Vector3(c[0], STREET, c[1]), c[2])
		Solid.box(self, Vector3(c[0], 0.6, c[1]), Vector3(1.8, 1.4, 2.8), deg_to_rad(c[2]))
	var kit := Craft.new(1866)
	# Hired two-wheelers, their horses led into the shade.
	for t: Array in [[-0.9, 34.2, 104.0, Fronts.OXBLOOD], [-17.76, 37.02, 4.0, Fronts.GREEN], [15.2, 35.6, 200.0, Fronts.BLUE]]:
		kit.set_at(Craft.place(t[0], STREET + 0.01, t[1], Vector3(0, t[2], 0)), func() -> void: Shapes.tonga(kit, t[3]))
		Solid.box(self, Vector3(t[0], 0.6, t[1]), Vector3(1.6, 1.4, 2.6), deg_to_rad(t[2]))
	# A stall with tea, under a reed roof by the road.
	kit.set_at(Craft.place(-11.9, STREET + 0.02, 30.9, Vector3(0, 90, 0)), func() -> void:
		Shapes.stall(kit)
		kit.set_at(Craft.place(-0.45, 0.80, 0.0), func() -> void: Things.stove(kit, false))
		kit.set_at(Craft.place(-0.45, 1.06, 0.02), func() -> void: Things.pot(kit, 1.0))
		for i in 5:
			kit.set_at(Craft.place(0.10 + i * 0.13, 0.80, 0.16 - 0.10 * (i % 2)), func() -> void: Things.tumbler(kit)))
	Solid.box(self, Vector3(-11.9, 0.5, 30.9), Vector3(0.9, 1.4, 2.0))
	for b: Array in [[-12.55, 25.4, 82.0], [8.65, 30.2, 94.0], [12.9, 39.25, 8.0]]:
		kit.set_at(Craft.place(b[0], STREET + 0.02, b[1], Vector3(0, b[2], 0)), func() -> void: Things.bicycle(kit))
		Solid.box(self, Vector3(b[0], 0.4, b[1]), Vector3(1.5, 0.9, 0.3), deg_to_rad(b[2]), EDGE_LAYER)
	for b: Array in [[2.9, 37.4, 0.24, 0.26], [-2.4, 49.9, 0.22, 0.24], [7.6, 50.9, 0.25, 0.28]]:
		kit.set_at(Craft.place(b[0], FLOOR if b[1] > BACK else STREET + 0.02, b[1]), func() -> void: Things.basket(kit, b[2], b[3]))
	kit.hang(self, "Wayside", 70.0)


const UNDYED := Color(0, 0, 0)
const EARTHY := Color(-0.30, -0.38, -0.46)
const GREYED := Color(-0.38, -0.36, -0.33)
const REDDISH := Color(-0.18, -0.50, -0.55)
const GREENISH := Color(-0.45, -0.31, -0.46)
const BLUISH := Color(-0.48, -0.38, -0.20)
const YELLOWISH := Color(-0.04, -0.18, -0.50)

## Strangers before the station: [figure, x, z, turn, dye].
const OUTSIDE: Array = [
	["keeper", -14.9, 34.8, 30.0, EARTHY], ["aunt", -13.6, 34.9, -40.0, REDDISH], ["girl_up", -13.9, 36.3, -80.0, YELLOWISH],
	["reader", 0.2, 36.4, 80.0, GREYED], ["aunt", 1.6, 36.4, 150.0, BLUISH], ["elder_up", 2.4, 35.9, -130.0, UNDYED], ["girl_up", 1.0, 35.8, 40.0, REDDISH],
	["lampman", 9.6, 35.9, -60.0, EARTHY], ["aunt", 8.6, 35.8, 60.0, GREENISH],
	["keeper", -12.7, 30.9, 90.0, UNDYED], ["reader", -11.0, 30.2, -70.0, EARTHY], ["elder_up", -10.9, 31.7, -110.0, GREYED],
	["lampman", -11.9, 22.6, 40.0, GREYED], ["keeper", 5.9, 26.9, -10.0, GREENISH], ["reader", 28.4, 20.9, 190.0, GREYED],
	["lampman", 13.2, 36.6, 110.0, UNDYED], ["elder_up", -4.6, 38.8, 20.0, EARTHY], ["aunt", -12.0, 38.6, -20.0, YELLOWISH],
]
## And on the platform.
const WAITING: Array = [
	["reader", -17.8, 50.9, -20.0, GREYED], ["aunt", -16.2, 49.9, -60.0, REDDISH], ["girl_up", -15.8, 51.0, 200.0, BLUISH], ["keeper", -18.4, 49.8, 60.0, UNDYED],
	["elder_up", -2.6, 51.6, 170.0, UNDYED], ["aunt", -1.6, 50.2, -100.0, GREENISH], ["lampman", -3.9, 51.4, 30.0, EARTHY], ["reader", -0.7, 51.4, -150.0, BLUISH],
	["keeper", 5.6, 50.2, 60.0, EARTHY], ["aunt", 7.4, 50.3, -70.0, YELLOWISH], ["lampman", 5.4, 51.5, 20.0, GREYED], ["girl_up", 6.9, 51.6, -170.0, REDDISH],
	["aunt", -24.7, 50.0, 40.0, BLUISH], ["elder_up", -26.9, 51.3, 110.0, GREYED], ["reader", -25.6, 51.7, 10.0, UNDYED], ["keeper", -24.0, 51.4, -80.0, GREENISH],
	["lampman", -34.4, 50.4, 90.0, GREYED], ["aunt", -36.0, 51.2, 70.0, REDDISH], ["reader", -20.6, 47.4, 10.0, EARTHY], ["elder_up", 10.6, 47.4, 20.0, EARTHY],
	["keeper", 16.0, 50.6, 40.0, UNDYED], ["lampman", -12.6, 46.9, 0.0, Color(-0.18, -0.07, -0.29)],
	["lampman", 14.4, 51.75, 80.0, EARTHY],
]
## Who of them is who, counted from 0.
const WOMAN := 1
const PORTER := 21
const DRIVER := 22
## The driver stands beside his engine between these two minutes.
const DRIVER_ABOUT: Array = [8 * 60 + 9, 8 * 60 + 34]
## Who gets in: number among those who wait, the minute, then carriage, place in it (x, z) and turn.
const BOARDING: Array = [
	[3, 8 * 60 + 11, 1, 0.0, -0.40, 20.0], [WOMAN, 8 * 60 + 12, 1, 3.15, -0.237, 75.0], [2, 8 * 60 + 12.5, 1, 2.45, 0.55, 150.0], [0, 8 * 60 + 14, 1, -2.4, -0.50, 160.0],
	[12, 8 * 60 + 13, 2, 2.4, -0.237, 150.0], [15, 8 * 60 + 15, 2, 3.13, -0.237, 120.0], [13, 8 * 60 + 18, 2, 0.0, 0.40, 90.0], [14, 8 * 60 + 21, 2, -2.3, -0.50, 190.0],
	[4, 8 * 60 + 16, 0, 5.4, -0.60, 200.0], [5, 8 * 60 + 17, 0, 2.3, 0.40, 90.0], [6, 8 * 60 + 22, 0, -0.2, -0.22, 170.0], [7, 8 * 60 + 27, 0, -2.6, 0.50, 160.0],
	[11, 8 * 60 + 19, 0, -5.03, -0.33, 180.0], [9, 8 * 60 + 19.5, 0, -5.6, 0.20, 150.0], [8, 8 * 60 + 25, 0, 3.22, -0.251, 160.0], [10, 8 * 60 + 29, 2, 4.853, -0.453, 200.0],
	[17, 8 * 60 + 24, 3, 2.2, 0.30, 120.0], [16, 8 * 60 + 26, 3, 3.0, -0.50, 170.0],
]
## Who already sits or stands in the train when it comes in: [figure, carriage, x, z, turn, dye].
const TRAVELLERS: Array = [
	["elder", 0, 1.57, 0.45, 90.0, EARTHY], ["elder", 0, -3.16, 1.00, 90.0, UNDYED], ["elder", 0, 3.16, 1.05, -90.0, GREYED], ["keeper", 0, -3.32, -0.245, 170.0, BLUISH],
	["elder", 1, -3.16, 0.45, 90.0, GREENISH], ["elder", 1, -1.57, 1.00, -90.0, GREYED], ["aunt", 1, -5.6, 0.10, 120.0, GREENISH],
	["elder", 2, 1.57, 1.00, 90.0, GREYED], ["elder", 2, -1.57, 0.45, -90.0, EARTHY], ["aunt", 2, -5.3, -0.6, 170.0, YELLOWISH],
	["elder", 3, 3.16, 0.50, -90.0, UNDYED], ["reader", 3, -0.1, -0.6, 180.0, EARTHY], ["aunt", 3, 5.7, -0.5, 190.0, BLUISH],
]


func _build_people() -> void:
	for group: Array in [["Outside", OUTSIDE], ["Waiting", WAITING]]:
		var who: Array = []
		for p: Array in group[1]:
			var y := FLOOR if float(p[2]) > BACK else (STREET + 0.02 if float(p[2]) < FRONT - 2.0 else STREET + 0.15 * (1.0 + floorf((float(p[2]) - FRONT + 2.10) / 0.35)))
			who.append([p[0], Vector3(p[1], y, p[2]), p[3], p[4]])
		waiting = Crowd.gather(self, group[0], who, 75.0,true,true)
	Crowd.be(waiting, DRIVER, false)


## People for the train: those who came with it, and room for those who get in here.
func _fill_train() -> void:
	aboard = passengers(train,true)
	for i in BOARDING.size():
		Crowd.be(aboard, i, false)


## A fresh arrival has exactly the same passengers as a continuous
## ride from Lahore. Only the family can leave places empty.
static func passengers(engine: Train, solid := false) -> Node3D:
	var who: Array = []
	for b: Array in BOARDING:
		var one: Array = WAITING[b[0]]
		who.append([one[0], _in_train(b[2], b[3], b[4]), b[5], one[4]])
	for t: Array in TRAVELLERS:
		who.append([t[0], _in_train(t[1], t[2], t[3]), t[4], t[5]])
	return Crowd.gather(engine,"Aboard",who,75.,solid,true)


static func _in_train(carriage: int, x: float, z: float) -> Vector3:
	return Vector3(Train.middle(carriage) + x, TrainShapes.FLOOR, z)


## The same walk is reconstructed at any time, even in full view.
func move_people(minute: float, child: Vector3) -> void:
	boarding.move(self,minute,child)


func driver_here() -> bool:
	return Crowd.is_here(waiting,DRIVER)


## Nobody in the family's carriage stands in the way once it moves.
func let_go() -> void:
	# Also used when a save is opened after the train has left.
	move_people(Train.LEAVES,Vector3.INF)
	for one: Dictionary in aboard.get_meta("each"):
		(one["post"] as StaticBody3D).collision_layer = 0


func has_boarded(who: int) -> bool:
	return boarding.aboard(who)


# ---------------------------------------------------------------- what stops feet

func _build_solids() -> void:
	# The front: the piers between the ways in, the towers, the wings.
	for p: Array in [[-14.7, -11.47], [-9.63, -9.05], [-6.95, -6.37], [-4.53, -1.3]]:
		Solid.masonry(self, Vector3((p[0] + p[1]) * 0.5, 2.4, FRONT + 0.27), Vector3(p[1] - p[0], 5.2, 0.55))
	for s: float in [-1.0, 1.0]:
		Solid.masonry(self, Vector3(MIDDLE + s * 5.35, 3.0, FRONT + 0.3), Vector3(2.7, 6.4, 1.5))
		Solid.masonry(self, Vector3(MIDDLE + s * 4.32, 0.34, FRONT - 1.05), Vector3(0.44, 1.0, 2.2))
		Solid.masonry(self, Vector3(MIDDLE + s * 6.0, 2.6, 43.1), Vector3(0.36, 5.2, 5.5))
	Solid.masonry(self, Vector3((EAST + MIDDLE + 4.9) * 0.5, 2.6, FRONT + 0.47), Vector3(EAST - MIDDLE - 4.9, 5.4, 0.45))
	Solid.masonry(self, Vector3((WEST + MIDDLE - 4.9) * 0.5, 2.6, FRONT + 0.47), Vector3(MIDDLE - 4.9 - WEST, 5.4, 0.45))
	for x: float in [WEST + 0.2, EAST - 0.2]:
		Solid.masonry(self, Vector3(x, 2.5, 43.1), Vector3(0.4, 5.3, 6.0))
	# The side of the platform.
	for p: Array in [[WEST, -12.55], [-10.65, -9.55], [-7.65, -4.55], [-2.65, EAST]]:
		Solid.masonry(self, Vector3((p[0] + p[1]) * 0.5, 2.6, BACK - 0.22), Vector3(p[1] - p[0], 5.4, 0.45))
	Solid.masonry(self, Vector3(-3.1, FLOOR + 0.4, 43.0), Vector3(0.6, 0.9, 2.3), 0.0, EDGE_LAYER)
	# Floors, the steps as a slope, and the ramp.
	Solid.box(self, Vector3((PLATFORM_WEST + PLATFORM_EAST) * 0.5, FLOOR - 0.5, (BACK - 0.1 + EDGE) * 0.5), Vector3(PLATFORM_EAST - PLATFORM_WEST, 1.0, EDGE - BACK + 0.1))
	Solid.box(self, Vector3(MIDDLE, FLOOR - 0.5, 43.0), Vector3(12.0, 1.0, 6.0))
	_slope(Vector3(MIDDLE, STREET, FRONT - 2.20), Vector3(MIDDLE, FLOOR, FRONT + 0.02), 8.2)
	_slope(Vector3(29.1, STREET, 49.4), Vector3(PLATFORM_EAST, FLOOR, 49.4), 6.6)
	# Unseen edges: along the track, at the far ends, and round the quarter.
	var stop := PLATFORM_WEST + 5.0
	for d: float in [Train.door(Train.OURS, 0).x, Train.door(Train.OURS, 1).x]:
		_edge(Vector3((stop + d - 0.46) * 0.5, FLOOR + 1.0, EDGE - 0.02), Vector3(d - 0.46 - stop, 2.4, 0.16))
		_doorway.append(_edge(Vector3(d, FLOOR + 1.0, EDGE - 0.02), Vector3(0.94, 2.4, 0.16)))
		stop = d + 0.46
	_edge(Vector3((stop + 31.2) * 0.5, FLOOR + 1.0, EDGE - 0.02), Vector3(31.2 - stop, 2.4, 0.16))
	_edge(Vector3(PLATFORM_WEST + 5.0, FLOOR + 1.0, 49.4), Vector3(0.3, 2.4, 7.4))
	_edge(Vector3(-23.0, 1.0, 39.6), Vector3(8.6, 2.4, 0.3))
	for i in 9:
		Solid.post(self, Vector3(-36.6 + i * 6.1, FLOOR, 50.55), 0.10, 3.4)
	for b: Array in [[-19.6, 46.75], [-15.0, 46.75], [6.4, 46.75], [16.8, 47.4], [-5.2, 46.72]]:
		_edge(Vector3(b[0], FLOOR + 0.4, b[1]), Vector3(2.1, 0.8, 0.6))
	_edge(Vector3(-30.6, FLOOR + 1.0, 49.3), Vector3(0.3, 2.0, 2.6))


## On other days nobody gets near them, so the stage puts them up without anything to walk into.
func _harden_streets(stage: Node3D) -> void:
	for h: Array in stage.STREETS:
		if NEARBY.has_point(Vector2(h[1], h[2])):
			var size: Vector3 = stage.HOUSES[h[0]]["size"]
			Solid.masonry(self, Vector3(h[1], STREET + size.y * 0.5, h[2]), size, deg_to_rad(h[3] * 90.0 + h[4]))


func _edge(at: Vector3, size: Vector3) -> StaticBody3D:
	return Solid.box(self, at, size, 0.0, EDGE_LAYER)


## A floor that rises from `low` to `high`, `wide` metres across: feet cannot climb steps.
func _slope(low: Vector3, high: Vector3, wide: float) -> void:
	var along := high - low
	var basis := Basis.looking_at(along.normalized(), Vector3.UP)
	var body := Solid.box(self, Vector3.ZERO, Vector3(wide, 0.4, along.length()))
	body.transform = Transform3D(basis, (low + high) * 0.5 - basis.y * 0.2)
