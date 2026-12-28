extends RefCounted
## A brass ring rides on the taut cotton. A spool hangs by its axle
## below it. Speeds and accelerations use metres and seconds.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Phone := preload("res://scripts/world/detail/string_phone.gd")
const BLUE := Color(.024,.204,.613)
const INDIGO := Color(.008,.044,.213)
const WOOD := Color(.562,.301,.118)
const BRASS := Color(.708,.394,.134)
const END := .021
const FRICTION := .105
const G := 9.81
var ring: Node3D
var spool: Node3D
var along := 0.
var speed := 0.
var low := false
var drop := 0.
var swing := .0
var velocity := .0
var _last := -1


static func wound(parent: Node3D, full := true) -> Node3D:
	var k := Craft.new(892)
	k.steady = true
	k.turned("matt",Transform3D.IDENTITY,[[.005,-.035],[.026,-.035],[.029,-.033],
		[.029,-.028],[.027,-.026],[.013 if full else .026,-.026],[.013 if full else .026,.026],[.027,.026],[.029,.028],
		[.029,.033],[.026,.035],[.005,.035],[.005,-.035]],28,WOOD)
	for y in [-.031,.031]:
		k.ring("matt",Vector3.UP*y,Vector3.UP,.0289,.0012,INDIGO,24,5)
	if full:
		for i in 17:
			var y := -.024+.003*i
			var r := .022+sin(i*.432+.14)*.0011
			var c := BLUE*k.rng.randf_range(.54,1.28)
			k.ring("matt",Vector3.UP*y,Vector3.UP,r,.0027,c,30,5)
		var winding := []
		for i in 73:
			var a := i*TAU/32.
			winding.append(Vector3(sin(a)*.0242,.023-.046*i/72.,cos(a)*.0242))
		k.wire("matt",winding,.00173,BLUE*1.49)
		k.wire("matt",[winding[-1],Vector3(.018,-.044,.009),Vector3(.021,-.059,.015),Vector3(.018,-.072,.027)],.002,BLUE)
		k.lump("matt",Vector3(.019,-.042,.009),Vector3(.006,.008,.006),INDIGO,7)
	return k.hang(parent,"TheBlueThread",15.,false)


func hang(toy: Phone) -> void:
	if not is_instance_valid(ring):
		var k := Craft.new(932)
		k.steady = true
		k.ring("metal",Vector3(0,-.017,0),Vector3.BACK,.019,.0037,BRASS,26,7)
		k.ring("metal",Vector3(0,-.041,0),Vector3.RIGHT,.008,.0022,BRASS,15,6)
		k.rod("metal",Vector3(0,-.046,0),Vector3(0,-.124,0),.003,BRASS)
		k.lump("metal",Vector3(0,-.121,0),Vector3(.008,.005,.008),BRASS,9)
		ring = k.hang(toy,"AlongTheTelephone",21.,false)
		spool = wound(ring)
		spool.position.y = -.083
	ring.visible = true
	_pose(toy)


func _pose(toy: Phone) -> void:
	var pos := lerpf(1.-END,END,along)
	ring.position = toy.point(pos)
	var toward := (toy.end_b-toy.end_a).normalized()
	var axis := Vector3(toward.x,.0,toward.z).normalized()
	ring.basis = Basis.looking_at(axis,Vector3.UP)*Basis(Vector3.RIGHT,swing)
	spool.rotation.y = along*17.


func advance(s: Node, toy: Phone, dt: float) -> bool:
	if not is_instance_valid(ring):
		hang(toy)
	drop = move_toward(drop,1. if low else .0,dt*1.36)
	var length := maxf(toy.span,.01)
	var slope := (toy.end_b.y-toy.end_a.y)/length
	# Static friction holds the ring at the window. Raising our hand
	# again brakes a moving spool without pulling it back uphill.
	var traction := slope-FRICTION*sqrt(maxf(.0,1.-slope*slope))
	var first := speed
	speed = maxf(.0,speed+(G*traction-.21*speed)*dt)
	along = minf(1.,along+(speed+first)*.5*dt/(length*(1.-2.*END)))
	if not Settings.steady_view:
		velocity -= (speed-first)/.084
		velocity -= dt*(swing*G/.084+2.5*velocity)
		swing = clampf(swing+velocity*dt,-.34,.34)
	_pose(toy)
	var tooth := floori(along*9.)
	if tooth!=_last and tooth>0 and along<.993:
		s.sounds.play("thread",ring.global_position,-11.+along*3.,8.)
	_last = tooth
	return along>=1.


func record() -> Array:
	return [along,speed,low,drop,swing,velocity]


func read(data: Variant) -> void:
	if not data is Array or data.size()!=6 or not data[2] is bool:
		return
	for i in [0,1,3,4,5]:
		if (not data[i] is float and not data[i] is int) or not is_finite(data[i]):
			return
	along = clampf(data[0],.0,1.)
	speed = clampf(data[1],.0,3.5)
	low = data[2]
	drop = clampf(data[3],.0,1.)
	swing = clampf(data[4],-.34,.34)
	velocity = clampf(data[5],-7.,7.)
