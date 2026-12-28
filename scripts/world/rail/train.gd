extends Node3D
## The morning train. Where it is depends on the clock alone: it comes in, stands for half an hour and
## leaves on the minute, whoever is on it and whoever is not. People and things that belong to it are
## its children, and go where it goes.

const Boiler := preload("boiler.gd")
const Motion := preload("steam_motion.gd")
const Drive := preload("drive_side.gd")
const Wheelsets := preload("wheelsets.gd")
const Air := preload("res://scripts/world/detail/air.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")
const Solid := preload("res://scripts/world/solid.gd")
const StationShapes := preload("res://scripts/world/rail/station_shapes.gd")

signal bowls_touched(at: Vector3)
signal puffed(at: Vector3, speed: float)

## Minutes after midnight: when it has come to a stand, and when it leaves.
const COMES := 8 * 60 + 8
const LEAVES := 8 * 60 + 40
## Its movements are worked out in seconds of an unhurried clock.
const SECONDS := 8.0  # to a minute

const TRACK := 54.5
const SECOND_TRACK := 60.2
const BOTH_TRACKS := [TRACK,SECOND_TRACK]
const RAIL := 0.14
const FIRST := 3.65  ## Drawbar nearest the tender. Also fixes the halt in passage_time.gd.
const FRONT := FIRST + 18.32  ## Front beam, excluding buffers.
const CHIMNEY := Vector3(FRONT,0,0)+Boiler.STACK
const WHISTLE := Vector3(FRONT,0,0)+Boiler.WHISTLE
const DRAIN := Vector3(FRONT,0,0)+Boiler.DRAIN
const CRANK := Vector3(FRONT+Motion.MIDDLE.x,Motion.DRIVER+RAIL,-Drive.PISTON)
const CARRIAGES := 4
## The carriage that the family looks for, counted from the engine, and its door.
const OURS := 1
const BRAKES := 0.36
const PULLS := 0.27
const FASTEST := 9.0
const OUT_OF_SIGHT := 172.0
const GILT := Color(0.66, 0.55, 0.32)

var speed := 0.0
## How far it is from where it stands; below 0 it is still coming.
var gone := 0.0
var standing := false

var basket: Node3D
var _bowls: Array[Node3D] = []
var wheels: Array[Wheelsets] = []
var sides: Array[Drive] = []
var crew: Node3D
var oil: Node3D
var _drawn := INF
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
	if visible and gone != _gone_before:
		position.x = lerpf(_gone_before, gone, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
		_running_gear(position.x)


## The middle of a carriage while the train stands.
static func middle(carriage: int) -> float:
	return FIRST - Shapes.PITCH * (carriage + 0.5)


## A door of a carriage, at the height of its floor. 0 is the door further from the engine.
static func door(carriage: int, which: int) -> Vector3:
	return Vector3(middle(carriage) + Shapes.DOORS[which], RAIL + Shapes.FLOOR, TRACK - Shapes.HALF)


func build() -> void:
	name = "Train"
	position = Vector3(0, RAIL, TRACK)
	var engine := Node3D.new()
	engine.name = "Engine"
	engine.position.x = FRONT
	add_child(engine)
	Boiler.new().make(engine)
	# The driver can come down to the platform. The fireman stays in
	# the cab. Both positions move with the train all the way east.
	crew = Crowd.gather(engine,"Crew",[
		["lampman",Vector3(-9.604,1.718,-.887),126.,Color(-.30,-.38,-.46)],
		["keeper",Vector3(-9.578,1.718,.772),127.,Color(-.39,-.36,-.28)]],54.,false,true)
	_axles(engine,"Leading",Motion.LEAD,Motion.BOGIE)
	_axles(engine,"Coupled",Motion.DRIVER,Motion.AXLES,true)
	_axles(engine,"Tender",Motion.TRAILING,Motion.TENDER)
	for s: float in [-1.,1.]:
		var gear := Drive.new()
		gear.build(engine,s)
		sides.append(gear)
	var cars := Craft.new(1947)
	cars.steady = true
	var rolling := []
	for i in CARRIAGES:
		cars.set_at(Craft.place(middle(i), 0, 0), func() -> void: Shapes.coach(cars, i == OURS, true))
		for bogie: float in [-4.7,4.7]:
			for x: float in [-.92,.92]:
				rolling.append(middle(i)+bogie+x)
	cars.set_at(Craft.place(middle(OURS), 0, 0), func() -> void: Shapes.inside_frame(cars))
	cars.hang(self, "Carriages")
	_axles(self,"Coach",Wheelsets.COACH,rolling,false,true)
	_luggage()
	_oiler()
	for i in CARRIAGES:
		var class_mark := StationShapes.letters("III", 0.24, GILT)
		class_mark.position = Vector3(middle(i), Shapes.FLOOR + 0.52, -Shapes.HALF - 0.035)
		class_mark.rotation_degrees.y = 180.0
		add_child(class_mark)
	Air._smoke(self, "ChimneySmoke", CHIMNEY, 7.5, 0.55)
	_smoke = get_node("ChimneySmoke")
	_dress(_smoke, 2.9, 5.0, Color(0.30, 0.28, 0.27))
	Air._smoke(self, "Steam", DRAIN, 1.7, 0.42)
	_steam = get_node("Steam")
	_dress(_steam, 1.7, 2.6, Color(0.88, 0.87, 0.85))
	_build_floor()
	visible = false


func _axles(parent: Node3D, title: String, r: float, xs: Array, driven := false, disc := false) -> void:
	var pair := Wheelsets.new()
	pair.build(parent,title,r,xs,driven,disc)
	wheels.append(pair)


func _running_gear(distance: float) -> void:
	if _drawn==distance:
		return
	_drawn = distance
	for set_of_wheels in wheels:
		set_of_wheels.roll(distance)
	for gear in sides:
		gear.move(distance)


## A bead at the edge of the middle crankpin. The shape fills, draws
## into a thread and breaks free. The clock fixes the phase on reload.
const DRIP := 3.183
const LIP := Vector3(CRANK.x+.048,Motion.DRIVER+Motion.CRANK-.066,-1.264)
const BEARING := Vector3(.0,RAIL,TRACK)+LIP


func _oiler() -> void:
	var k := Craft.new(145)
	k.steady = true
	k.turned("gloss",Transform3D.IDENTITY,[[.0,-.057],[.011,-.054],[.016,-.043],
		[.015,-.032],[.006,-.011],[.003,.003],[.0,.009]],14,Color(.477,.173,.021))
	k.lump("brassware",Vector3(.006,-.036,-.014),Vector3(.008,.013,.005),Color(1.73,1.55,.981),9)
	oil = k.hang(self,"Drop",12.,false)
	oil.position = LIP


func _bead(minute: float) -> void:
	oil.visible = standing
	if not standing:
		return
	var age := fposmod(minute-COMES+.846,DRIP)
	var size := lerpf(.35,1.,smoothstep(.0,DRIP-.734,age))
	var falling := maxf(.0,age-DRIP+.396)
	var neck := smoothstep(.0,.073,falling)
	var stretch := sin(PI*neck)
	oil.position = LIP-Vector3.UP*(4.905*falling*falling+.107*neck)
	oil.scale = Vector3(1.-.25*stretch,1.+1.217*stretch-.437*neck,1.-.25*stretch)*size


func _luggage() -> void:
	var inside := Craft.new(745)
	inside.steady = true
	Shapes.inside(inside)
	var trim := inside.hang(self,"Inside",33.0,false)
	trim.position.x = middle(OURS)
	var cane := Craft.new(922)
	cane.steady = true
	Things.basket(cane,0.279,0.117)
	Things.folded(cane,[Color(0.46,0.27,0.12),Color(0.64,0.50,0.32),Color(0.85,0.71,0.52),Color(0.73,0.24,0.07)],Vector2(0.425,0.375))
	basket = cane.hang(self,"Brass",34.0,false)
	basket.position = Vector3(middle(OURS)+0.33, Shapes.FLOOR+1.996,1.084)
	for s: float in [-1.0,1.0]:
		var brass := Craft.new(540)
		brass.steady = true
		Things.bowl(brass,0.116)
		var bowl := brass.hang(basket,"Katori",32.0,false)
		bowl.position = Vector3(0.119*s,0.196,-0.111)
		bowl.rotation.x = -0.22
		_bowls.append(bowl)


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
	if after > 0.0:
		gone = _way(after, PULLS)
		speed = minf(after * PULLS, FASTEST)
	elif until > 0.0:
		gone = -_way(until, BRAKES)
		speed = minf(until * BRAKES, FASTEST)
	else:
		gone = 0.0
		speed = 0.0
	_update(before, absf(gone) < OUT_OF_SIGHT, gone == 0.0)
	_bead(minute)


func travel(motion: Vector2, level: float) -> void:
	var before := gone
	_gone_before = gone
	gone = motion.x
	speed = motion.y
	position.y = RAIL + level
	oil.visible = false
	_update(before, true, false)


func _update(before: float, in_sight: bool, stands: bool) -> void:
	if absf(gone - before) > 6.0:
		_gone_before = gone
	visible = in_sight
	position.x = gone
	if stands != standing:
		standing = stands
		_open_floor(stands)
	if not visible:
		return
	_running_gear(gone)
	if gone == before:
		return
	# The bowls sway towards one another over a joint in the track.
	var sway := smoothstep(0.14,3.0,speed)
	var joint := fposmod(gone,12.0)
	var rock := sin(joint*2.31)*exp(-0.51*joint)*sway
	for i in _bowls.size():
		_bowls[i].rotation.z = (-1.0 if i==0 else 1.0)*(0.015+0.103*rock)
	if gone>before and gone-before<1.35 and floorf((before-0.45)/12.0)<floorf((gone-0.45)/12.0) and speed>1.3:
		bowls_touched.emit(basket.global_position)
	var turn := gone / Motion.DRIVER
	(_smoke as MultiMeshInstance3D).material_override.set_shader_parameter("lean", Vector3(0.25 - speed * 0.30, 0, 0.16))
	# Four puffs to each turn of the big wheels.
	var quarter := turn / (PI * 0.5)
	if floorf(quarter) != floorf(_turned) and gone>before and gone-before<1.35:
		puffed.emit(global_position + CHIMNEY, speed)
	_turned = quarter


## How far it gets in `seconds` from a stand, pulled up to its fastest.
static func _way(seconds: float, pull: float) -> float:
	var to_full := FASTEST / pull
	if seconds <= to_full:
		return 0.5 * pull * seconds * seconds
	return 0.5 * FASTEST * to_full + FASTEST * (seconds - to_full)
