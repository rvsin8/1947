extends Node3D
## A strip of wood nailed to the right post of the north door.
## Heights are in metres above the very same stone in both months.
const Craft := preload("res://scripts/world/detail/craft.gd")
const BASE := Vector3(2.695,0.,-4.396)
const HERE := BASE+Vector3.UP*1.215
const LITTLE := 1.135
const SALMA := 1.22
const GRAPHITE := Color(.063,.032,.015)
const RED := Color(.33,.039,.013)
const BLUE := Color(.011,.112,.324)
const OAK := Color(.47,.275,.125)
const NAIL := Color(.104,.073,.041)
const TALL := [1.046,1.112,1.175,1.263,1.325,1.390,1.478]
const SHORT := [.818,.905,.984,1.067,LITTLE]
var line: Node3D
var pencil: Node3D


func build() -> void:
	name = "Doorpost"
	position = BASE
	var k := Craft.new(18)
	k.steady = true
	k.box("matt",Vector3(0,1.104,-.015),Vector3(.127,.955,.029),OAK,Vector3.ZERO,.0028)
	# Plane marks, flecks of the door's paint, two tarnished tacks.
	for i in 118:
		var x := k.rng.randf_range(-.061,.061)
		var y := k.rng.randf_range(.65,1.57)
		var length := minf(y-.634,k.rng.randf_range(.004,.261))
		var c := OAK*k.rng.randf_range(.72,1.12)
		if absf(x)>.057:
			c = Color(.069,.133,.103)
		k.rod("matt",Vector3(x,y,-.0009),Vector3(x+.001,y-length,-.0009),k.rng.randf_range(.0007,.00146),c,4)
	for y in [.697,1.548]:
		k.lump("matt",Vector3(0.,y,.0004),Vector3(.0082,.007,.002),GRAPHITE,11)
		k.lump("metal",Vector3(.0009,y,.002),Vector3(.0055,.0058,.002),NAIL,12)
		k.rod("metal",Vector3(-.003,y+.001,.0035),Vector3(.004,y-.002,.0035),.00072,GRAPHITE)
	# One child on each half. The smudged sloping line was struck out.
	for i in TALL.size():
		var y: float = TALL[i]
		_pencil(k,-.058,y,.012 if i>3 else -.004,GRAPHITE,1.+.09*i)
		_star(k,-.039,y+.017,GRAPHITE)
	for i in SHORT.size():
		var y: float = SHORT[i]
		_pencil(k,-.006,y,.057,RED,1.+.10*i)
		k.ring("matt",Vector3(.042,y+.016,.002),Vector3.BACK,.0075,.0016,RED,13,4)
	_ink(k,[[-.056,1.294],[-.033,1.302],[-.003,1.317]],GRAPHITE*2.7,.0017)
	for dir: float in [-1.,1.]:
		_ink(k,[[-.033,1.305-dir*.009],[-.015,1.305+dir*.009]],GRAPHITE,.0011)
	k.hang(self,"TheGirls",10.,false)
	var b := Craft.new(114)
	b.steady = true
	_pencil(b,-.057,.0,.058,BLUE,2.07)
	line = b.hang(self,"Salma",14.,false)
	line.position.y = SALMA
	line.visible = false
	# A narrow lip retains the pencil when someone grows.
	k = Craft.new(197)
	k.steady = true
	k.box("matt",Vector3(.0,1.576,.008),Vector3(.133,.012,.019),OAK*.74)
	k.box("matt",Vector3(.0,1.58,.017),Vector3(.133,.012,.004),OAK*.82)
	k.hang(self,"Ledge",10.,false)
	pencil = make_pencil(self)
	pencil.position = Vector3(-.068,1.588,.007)
	pencil.rotation.z = PI*.5


## Origin at the lead, +Y points out of the sharpened end.
static func make_pencil(parent: Node3D) -> Node3D:
	var k := Craft.new(56)
	k.steady = true
	k.rod("matt",Vector3.DOWN*.141,Vector3.DOWN*.015,.0057,BLUE,6)
	k.rod("matt",Vector3.DOWN*.134,Vector3.DOWN*.131,.00586,Color(.926,.651,.182),6)
	k.turned("matt",Transform3D.IDENTITY,[[.0057,-.0152],[.0019,-.0035]],6,Color(.8,.547,.241))
	k.turned("matt",Transform3D.IDENTITY,[[.002,-.004],[.0006,.0002]],8,BLUE)
	return k.hang(parent,"TheBluePencil",9.,false)


static func _pencil(k: Craft, x: float, y: float, end: float, colour: Color, thick: float) -> void:
	var dots := []
	for j in 6:
		dots.append([lerpf(x,end,j/5.),y+k.rng.randf_range(-.001,.001)])
	_ink(k,dots,colour,.00174*thick)


static func _ink(k: Craft, points: Array, colour: Color, weight: float) -> void:
	var path := []
	for p in points:
		path.append(Vector3(p[0],p[1],.002))
	k.wire("matt",path,weight,colour,5)


static func _star(k: Craft, x: float, y: float, colour: Color) -> void:
	var dots := []
	for i in 6:
		var angle := i*TAU*.40-.19
		dots.append([x+.010*sin(angle),y+.010*cos(angle)])
	_ink(k,dots,colour,.00125)


func mark(u: float) -> void:
	line.visible = u>0.
	var length := clampf(u,.0001,1.)
	line.scale.x = length
	line.position.x = -.057*(1.-length)


func look(s: Node) -> void:
	var words := "The circles are my sister's. The little stars are mine. Mother crossed one out when she caught me standing on my toes."
	if s.doings.measure=="mark":
		words = "The blue one is Salma's. My sister keeps checking how far she has to grow."
	if words!=s.hud.spoken and not words in s._thoughts:
		s.think(words)
