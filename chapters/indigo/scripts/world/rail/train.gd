extends Node3D
## The morning train. Where it is depends on the clock alone: it comes in, stands for half an hour and
## leaves on the minute, whoever is on it and whoever is not. People and things that belong to it are
## its children, and go where it goes.

const Air := preload("res://scripts/world/detail/air.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")
const Solid := preload("res://scripts/world/solid.gd")
const StationShapes := preload("res://scripts/world/rail/station_shapes.gd")

signal puffed(at: Vector3, speed: float)

## Minutes after midnight: when it has come to a stand, and when it leaves.
const COMES := 8 * 60 + 8
const LEAVES := 8 * 60 + 40
## Its movements are worked out in seconds of an unhurried clock.
const SECONDS := 8.0  # to a minute

const TRACK := 54.5
const RAIL := 0.14
const FRONT := 19.0  ## Where the engine's front stands.
const CARRIAGES := 4
## The carriage that the family looks for, counted from the engine, and its door.
const OURS := 1
const BRAKES := 0.36
const PULLS := 0.27
const FASTEST := 9.0
const OUT_OF_SIGHT := 172.0
const GILT := Color(0.66, 0.55, 0.32)

# Only the train carrying the viewpoint needs the stretch beyond the platform.
const COAST_END := 18.0
const HALT := COAST_END + COAST_END * PULLS / BRAKES
var riding := false
var resumed_at := INF

var speed := 0.0
## How far it is from where it stands; below 0 it is still coming.
var gone := 0.0
var standing := false

var _wheels: Array[Node3D] = []
var _rods: Array[Node3D] = []
var _smoke: Node3D
var _steam: Node3D
var _floor: Array[StaticBody3D] = []
var _turned := 0.0
var _gone_before := 0.0


func _init() -> void:
	# Before the child's eyes, which may be aboard.
	process_priority = -10


## The clock moves on in steps. Between two of them the train is drawn where it would be by then.
func _process(_delta: float) -> void:
	if gone != _gone_before:
		position.x = lerpf(_gone_before, gone, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))


## The middle of a carriage while the train stands.
static func middle(carriage: int) -> float:
	return FRONT - 15.35 - Shapes.PITCH * (carriage + 0.5)


## A door of a carriage, at the height of its floor. 0 is the door further from the engine.
static func door(carriage: int, which: int) -> Vector3:
	return Vector3(middle(carriage) + Shapes.DOORS[which], RAIL + Shapes.FLOOR, TRACK - Shapes.HALF)


func build() -> void:
	name = "Train"
	position = Vector3(0, RAIL, TRACK)
	var kit := Craft.new(8401)
	kit.steady = true
	kit.set_at(Craft.place(FRONT, 0, 0), func() -> void:
		Shapes.engine(kit)
		kit.set_at(Craft.place(-9.25, 0, 0), func() -> void: Shapes.tender(kit)))
	kit.hang(self, "Engine")
	# Keep one shared mesh while handing each coach its own frame.
	var cars := Craft.new(1947)
	cars.steady = true
	for i in CARRIAGES:
		await get_tree().process_frame
		cars.set_at(Craft.place(middle(i), 0, 0), func() -> void: Shapes.coach(cars))
	await get_tree().process_frame
	cars.hang(self, "Carriages")
	for x in Shapes.AXLES:
		var axle := Craft.new(7)
		axle.steady = true
		Shapes.drivers(axle)
		var made := axle.hang(self, "Drivers")
		made.position = Vector3(FRONT + x, Shapes.DRIVER, 0)
		_wheels.append(made)
	for s: float in [1.0, -1.0]:
		var tie := Craft.new(5)
		tie.steady = true
		Shapes.rod(tie)
		_rods.append(tie.hang(self, "Rod"))
	var words := StationShapes.letters("N W R", 0.42, GILT, false)
	words.position = Vector3(FRONT - 12.35, 1.72, -1.325)
	words.rotation_degrees.y = 180.0
	add_child(words)
	for i in CARRIAGES:
		var class_mark := StationShapes.letters("III", 0.24, GILT)
		class_mark.position = Vector3(middle(i), Shapes.FLOOR + 0.52, -Shapes.HALF - 0.035)
		class_mark.rotation_degrees.y = 180.0
		add_child(class_mark)
	Air._smoke(self, "ChimneySmoke", Vector3(FRONT - 1.42, 4.0, 0), 7.5, 0.55)
	_smoke = get_node("ChimneySmoke")
	_dress(_smoke, 2.9, 5.0, Color(0.30, 0.28, 0.27))
	Air._smoke(self, "Steam", Vector3(FRONT - 1.2, 0.55, -1.25), 1.7, 0.42)
	_steam = get_node("Steam")
	_dress(_steam, 1.7, 2.6, Color(0.88, 0.87, 0.85))
	_build_floor()
	visible = false


static func _dress(smoke: Node3D, wide: float, seconds: float, colour: Color) -> void:
	var m := (smoke as MultiMeshInstance3D).material_override as ShaderMaterial
	m.set_shader_parameter("wide", wide)
	m.set_shader_parameter("seconds", seconds)
	m.set_shader_parameter("colour", colour)
	(smoke as MultiMeshInstance3D).visibility_range_end = 0.0


## The family's carriage can be walked in while it stands: floor, walls and benches, and a small ramp
## at each open door.
func _build_floor() -> void:
	var x := middle(OURS)
	var tall := Shapes.EAVES - Shapes.FLOOR
	var add := func(at: Vector3, size: Vector3) -> void: _floor.append(Solid.box(self, at, size))
	add.call(Vector3(x, Shapes.FLOOR - 0.10, 0), Vector3(Shapes.LONG, 0.20, Shapes.HALF * 2.0))
	add.call(Vector3(x, Shapes.FLOOR + tall * 0.5, Shapes.HALF - 0.03), Vector3(Shapes.LONG, tall, 0.12))
	for s: float in [-1.0, 1.0]:
		add.call(Vector3(x + s * Shapes.LONG * 0.5, Shapes.FLOOR + tall * 0.5, 0), Vector3(0.12, tall, Shapes.HALF * 2.0))
	var from := -Shapes.LONG * 0.5
	for d in Shapes.DOORS + [Shapes.LONG]:
		var to := minf(d - Shapes.DOOR_HALF, Shapes.LONG * 0.5)
		if to > from:
			add.call(Vector3(x + (from + to) * 0.5, Shapes.FLOOR + tall * 0.5, -Shapes.HALF + 0.03), Vector3(to - from, tall, 0.12))
		from = d + Shapes.DOOR_HALF
		if d < Shapes.LONG * 0.5:
			var ramp := Solid.box(self, Vector3(x + d, Shapes.FLOOR - 0.24, -Shapes.HALF - 0.42), Vector3(Shapes.DOOR_HALF * 2.0, 0.2, 1.05))
			ramp.rotation.x = -0.235
			_floor.append(ramp)
	for b in Shapes.BENCHES:
		add.call(Vector3(x + b, Shapes.FLOOR + 0.55, 0.74), Vector3(1.0, 1.1, 1.36))
	_open_floor(false)


func _open_floor(on: bool) -> void:
	for body in _floor:
		body.collision_layer = Solid.Layer.WORLD if on else 0


## Moves the train to where it is at this minute of the day.
func stand_at(minute: float) -> void:
	var before := gone
	_gone_before = gone
	var after := (minute - LEAVES) * SECONDS
	var until := (COMES - minute) * SECONDS
	if riding and after >= COAST_END:
		var travel := beyond_station(after, resumed_at)
		gone = travel.x
		speed = travel.y
	elif after > 0.0:
		gone = _way(after, PULLS)
		speed = minf(after * PULLS, FASTEST)
	elif until > 0.0:
		gone = -_way(until, BRAKES)
		speed = minf(until * BRAKES, FASTEST)
	else:
		gone = 0.0
		speed = 0.0
	if absf(gone - before) > 6.0:
		_gone_before = gone
	visible = riding or absf(gone) < OUT_OF_SIGHT
	position.x = gone
	var stands := gone == 0.0
	if stands != standing:
		standing = stands
		_open_floor(stands)
	if gone == before or not visible:
		return
	var turn := gone / Shapes.DRIVER
	for wheel in _wheels:
		wheel.rotation.z = -turn
	for i in _rods.size():
		var s := 1.0 if i == 0 else -1.0
		var crank := Vector2(1, 0) if s > 0.0 else Vector2(0, 1)
		crank = crank.rotated(-turn) * Shapes.CRANK
		_rods[i].position = Vector3(FRONT + Shapes.AXLES[1] + crank.x, Shapes.DRIVER + crank.y, s * 1.03)
	(_smoke as MultiMeshInstance3D).material_override.set_shader_parameter("lean", Vector3(0.25 - speed * 0.30, 0, 0.16))
	# Four puffs to each turn of the big wheels.
	var quarter := turn / (PI * 0.5)
	if floorf(quarter) != floorf(_turned):
		puffed.emit(global_position + Vector3(FRONT - 1.4, 4.0, 0), speed)
	_turned = quarter


## How far it gets in `seconds` from a stand, pulled up to its fastest.
static func _way(seconds: float, pull: float) -> float:
	var to_full := FASTEST / pull
	if seconds <= to_full:
		return 0.5 * pull * seconds * seconds
	return 0.5 * FASTEST * to_full + FASTEST * (seconds - to_full)


## Distance and speed during braking, the unscheduled stop and the second start.
static func beyond_station(seconds: float, restart: float) -> Vector2:
	var initial := COAST_END * PULLS
	var braking := clampf(seconds - COAST_END, 0.0, HALT - COAST_END)
	var distance := _way(COAST_END, PULLS) + initial * braking - 0.5 * BRAKES * braking * braking
	var running := maxf(0.0, seconds - restart)
	var remaining := 0.0 if seconds >= HALT else maxf(0.0, initial - BRAKES * braking)
	return Vector2(distance + _way(running, PULLS), remaining + minf(FASTEST, running * PULLS))


## A hand reaches up from the footboard and curls over the second bar.
func hand_at_window(child: Vector3) -> Node3D:
	var x := to_local(child).x - middle(OURS)
	var window := 0.59
	for w in Shapes.WINDOWS:
		# The folded doors cover two of the windows.
		if w != -2.95 and w != 5.85 and absf(w - x) < absf(window - x):
			window = w
	var kit := Craft.new()
	var skin := Color("ac6846")
	kit.rod("cloth", Vector3(0.09, -0.58, -0.24), Vector3(0.02, -0.16, -0.08), 0.061, Color("487675"), 12)
	kit.rod("matt", Vector3(0.02, -0.17, -0.08), Vector3(0, -0.08, -0.042), 0.032, skin, 12)
	for y: float in [-0.15, -0.14]:
		kit.ring("brassware", Vector3(0.015, y, -0.07), Vector3(-0.2, 1, 0.4), 0.037, 0.003)
	kit.lump("matt", Vector3(0, -0.054, -0.038), Vector3(0.091, 0.112, 0.051), skin, 16)
	kit.rod("matt", Vector3(-0.027, -0.065, -0.035), Vector3(-0.051, -0.018, -0.01), 0.013, skin, 10)
	var hand := Node3D.new()
	hand.name = "AtTheBars"
	add_child(hand)
	hand.position = Vector3(middle(OURS) + window, Shapes.FLOOR + Shapes.SILL + 0.29, -Shapes.HALF + 0.03)
	for i in 4:
		var u := (i - 1.5) * 0.021
		kit.rod("matt", Vector3(u, -0.016, -0.036), Vector3(u, 0.021, -0.016), 0.010, skin, 10)
		kit.lump("matt", Vector3(u, 0.021, -0.016), Vector3.ONE * 0.021, skin)
	var palm := kit.hang(hand, "Palm")
	for i in 4:
		var finger := Craft.new()
		var end := Vector3(0, [-0.046, -0.052, -0.047, -0.033][i], 0.037)
		var bend := Vector3(0, 0, 0.031)
		finger.rod("matt", Vector3.ZERO, bend, 0.010, skin, 10)
		finger.lump("matt", bend, Vector3.ONE * 0.020, skin)
		var joint := finger.hang(palm, "Finger%d" % i)
		joint.position = Vector3((i - 1.5) * 0.021, 0.021, -0.016)
		var tip := Craft.new()
		end -= bend
		tip.rod("matt", Vector3.ZERO, end, 0.010, skin, 10)
		tip.lump("matt", end, Vector3(0.020, 0.022, 0.020), skin)
		tip.lump("matt", end + Vector3(0, 0.003, 0.009), Vector3(0.012, 0.014, 0.004), Color("d99b79"))
		var second := tip.hang(joint, "Tip")
		second.position = bend
	pose_hand(hand, 0.0)
	return hand


## The fingers clear the bar before the palm drops. Keep the sound origin fixed.
static func pose_hand(hand: Node3D, reach: float) -> void:
	var palm := hand.get_node("Palm") as Node3D
	var lift := smoothstep(0.0, 0.52, reach)
	var touch := smoothstep(0.44, 0.76, reach)
	palm.position = Vector3(0.09 * (1.0 - lift), -0.445 * (1.0 - lift), -0.115 * (1.0 - touch))
	palm.rotation.z = -0.24 * (1.0 - lift)
	for i in 4:
		var curl := smoothstep(0.74 + i * 0.025, 0.925 + i * 0.025, reach)
		(palm.get_node("Finger%d" % i) as Node3D).rotation.x = -1.38 * (1.0 - curl)


## Count the two buffaloes on the rail. Leave the other fingers hooked for support.
static func count_two(hand: Node3D, elapsed: float) -> void:
	for i in 2:
		var t := elapsed - i * 0.32
		var lift := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(1.04, 1.40, t))
		var straighten := smoothstep(0.06, 0.30, t) * (1.0 - smoothstep(0.94, 1.32, t))
		var finger := hand.get_node("Palm/Finger%d" % i) as Node3D
		finger.rotation.x = -0.88 * lift
		(finger.get_node("Tip") as Node3D).rotation.x = -1.12 * straighten
