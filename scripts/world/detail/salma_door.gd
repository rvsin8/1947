extends Node3D
## Farida used the edge of a wooden rule and pressed hard. The paper
## lifts over each cut, leaving a pale line in the graphite.
const Craft := preload("craft.gd")
const Offer := preload("offer.gd")
const Marks := preload("height_marks.gd")
const Reel := preload("reel.gd")
const Graphite := preload("res://shaders/doorpost.gdshader")
const Birds := preload("res://assets/prints/birds.svg")
const Flecks := preload("res://assets/textures/materials/noise.png")
const HEIGHTS := [Vector3(.778,-.041,.031),Vector3(.861,-.047,.043),
	Vector3(.942,-.039,.021),Vector3(1.034,-.026,.037),
	Vector3(1.109,-.047,.041),Vector3(1.162,-.044,.012)]
const WIDTH := .124
const TALL := .177
const LOWER := .774
const UPPER := 1.171
const HERE := Vector3(.766,.0,.178)
const NEAR := Vector3(-.026,.0,.506)
const INK := Color(.019,.085,.154)
const PINE := Color(.415,.198,.071)
const BRASS := Color(.582,.299,.058)
const DULL := Color(.145,.062,.023)
const AXIS := Vector3(-.744,-.103,-.66)
var slip: MeshInstance3D
var pencil: Node3D
var fist: Offer
var support: Node3D
var arms: Array[Node3D] = []
var stub: Node3D
var spare: MeshInstance3D
var hands: Node3D


static func caught(level: float) -> Array[int]:
	var lines: Array[int] = []
	for i in HEIGHTS.size():
		if absf(HEIGHTS[i].x-level)<=TALL*.437:
			lines.append(i)
	return lines


static func _panel(parent: Node, extent: Vector2, at: float, kind: String) -> MeshInstance3D:
	var board := MeshInstance3D.new()
	board.name = kind
	var mesh := QuadMesh.new()
	mesh.size = extent
	var m := ShaderMaterial.new()
	m.shader = Graphite
	m.set_shader_parameter("marks",PackedVector3Array(HEIGHTS))
	m.set_shader_parameter("birds",Birds)
	m.set_shader_parameter("flecks",Flecks)
	m.set_shader_parameter("at_height",at)
	m.set_shader_parameter("size",extent)
	m.set_shader_parameter("bird",kind=="TheBerry")
	m.set_shader_parameter("paper",kind=="Rubbing")
	mesh.material = m
	board.mesh = mesh
	board.visibility_range_end = 32. if kind=="TheBerry" else 12.
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(board)
	return board


static func sheet(parent: Node, at: float, filled := true) -> MeshInstance3D:
	var piece := _panel(parent,Vector2(WIDTH,TALL),at,"Rubbing")
	piece.mesh.material.set_shader_parameter("rubbed",1.1 if filled else -.1)
	return piece


func build() -> void:
	name = "OneBlueDoor"
	var k := Craft.new(734)
	k.steady = true
	# Painted leaves with a faded bird at a child's height. The block
	# has the same size and faces the same way as the mark on the cloth.
	for d: float in [-1.,1.]:
		for pair: float in [-1.,1.]:
			k.box("painted",Vector3(.369*d+pair*.307,1.178,.114),Vector3(.035,1.956,.038),INK)
			for h: float in [.238,1.035,1.25,2.113]:
				var at := Vector3(.37*d+.267*pair,h,.144)
				k.lump("metal",at,Vector3(.012,.012,.007),BRASS,7)
		for h: float in [.238,1.035,1.25,2.113]:
			k.box("painted",Vector3(.37*d,h,.113),Vector3(.606,.035,.038),INK)
		for h: float in [.64,1.68]:
			k.box("painted",Vector3(.37*d,h,.114),Vector3(.547,.67,.021),INK)
	var bird := _panel(self,Vector2(.265,.265),1.51,"TheBerry")
	bird.position = Vector3(.46,1.534,.127)
	bird.rotation.z = -.071
	k.box("matt",Vector3(.766,1.03,.17),Vector3(.116,.714,.015),PINE)
	for y in [.695,1.346]:
		k.lump("metal",Vector3(.769,y,.181),Vector3(.006,.006,.002),DULL,9)
		k.rod("matt",Vector3(.766,y+.002,.183),Vector3(.772,y-.002,.183),.00093,BRASS)
	for y in [.26,1.916]:
		k.box("timber",Vector3(.766,y,.188),Vector3(.174,.024,.073))
		k.box("timber",Vector3(.766,y+.021,.188),Vector3(.153,.016,.055))
	# An offcut of wrapping paper folded in the gap under the shutter.
	k.box("timber",Vector3(1.345,.927,.124),Vector3(.314,.034,.245))
	k.box("beam",Vector3(1.345,.95,.242),Vector3(.334,.048,.015))
	spare = sheet(self,.0,false)
	spare.position = Vector3(1.363,1.036,.16)
	spare.rotation_degrees = Vector3(-13.,1.,-14.)
	stub = Marks.make_pencil(self)
	stub.position = Vector3(1.247,.958,.219)
	stub.rotation.z = 1.56
	k.hang(self,"PaintAndBrass",35.)
	var post := _panel(self,Vector2(.112,.666),1.019,"SixLines")
	post.position = Vector3(.766,1.019,.179)
	# Reflected daylight from the sunlit plaster opposite the shutter.
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(-.1,1.78,1.6)
	bounce.light_color = Color("ffdfba")
	bounce.omni_range = 3.46
	bounce.light_energy = .71
	bounce.light_specular = .22
	bounce.distance_fade_enabled = true
	bounce.distance_fade_begin = 9.
	bounce.distance_fade_length = 6.
	add_child(bounce)


func empty(used: bool) -> void:
	spare.visible = not used and not is_instance_valid(hands)
	stub.visible = not is_instance_valid(hands)


func _make_hands() -> void:
	hands = Node3D.new()
	hands.name = "ThePencilOnItsSide"
	hands.position = HERE
	add_child(hands)
	slip = sheet(hands,.0,false)
	pencil = Marks.make_pencil(hands)
	var wood := Reel.wound(pencil,false)
	wood.position.y = -.086
	fist = Offer.new(true,true)
	pencil.add_child(fist)
	fist.rotation.y = 2.973
	fist.scale = Vector3.ONE*.84
	fist.position.y = -.122
	fist.visible = true
	for i in 4:
		arms.append(Offer.sleeve(hands,i%2==0))
	support = corner_hand(hands)
	empty(false)


func release(used: bool) -> void:
	if is_instance_valid(hands):
		hands.queue_free()
	hands = null
	arms.clear()
	empty(used)


## The left index holds the paper flat. The thumb pins the lower
## corner. The last three fingers brace against the edge of the frame.
static func corner_hand(parent: Node3D) -> Node3D:
	var k := Craft.new(257)
	k.steady = true
	var skin := Offer.SKIN
	var sections := []
	for v in [[-125,-93,101,21,21],[-120,-83,86,19,18],[-114,-62,61,22,17],
			[-107,-42,43,31,15],[-101,-26,33,32,14],[-96,-21,30,29,11],
			[-96,-17,30,27,6]]:
		var row := []
		for n in 22:
			var t := n*TAU/21.
			var x: float = v[3]*cos(t)
			row.append(Vector3(x+v[0],v[1]+x*.23,v[2]+v[4]*sin(t))*.001)
		sections.append(row)
	k.sheet("palm",sections,skin)
	for i in 4:
		var reach: float = [.043,.045,.032,.009][i]
		var start := Vector3(-.076-.014*i,-.024-.004*i,.033)
		var tip := Vector3(-.052-.019*i,reach,.008+.004*i)
		var toward := tip-start
		var arch := Vector3(-.004,.0,.012)
		var path := [start, start+toward*.26+arch*.6, start+toward*.51+arch*.65,
			start+toward*.714+arch*.4, tip-toward*.097,tip,tip+toward*.055]
		k.pole("palm",path,[.0087,.0085,.0081,.0074,.0074,.0051,.00062],12,skin)
		k.lump("palm",tip+Vector3(0.,-.004,.0068),Vector3(.0046,.0062,.002),Offer.NAIL,9)
	k.pole("palm",[Vector3(-.106,-.058,.054),Vector3(-.083,-.054,.044),Vector3(-.061,-.05,.027),
		Vector3(-.052,-.045,.012),Vector3(-.048,-.043,.01),Vector3(-.044,-.042,.009)],
		[.016,.014,.0105,.0082,.0064,.002],14,skin)
	k.lump("palm",Vector3(-.052,-.045,.018),Vector3(.0056,.0057,.002),Offer.NAIL,10)
	k.ring("cloth",Vector3(-.125,-.092,.099),Vector3(-.35,-.56,.72),.023,.0048,Offer.ROSE,27)
	k.ring("cloth",Vector3(-.127,-.097,.104),Vector3(-.35,-.56,.72),.0234,.0035,Offer.YARN,27)
	return k.hang(parent,"AtTheCorner",5.,false)


func hold(level: float, down: float, rubbed: float, take: float, cuff: bool) -> void:
	if not is_instance_valid(hands):
		_make_hands()
	var actual := clampf(rubbed,.0,1.)
	var away := 1.-down
	var base := Vector3(-.024*away,level-.285*away,.004+.141*away)
	slip.position = base
	slip.rotation.x = -away*.7
	slip.mesh.material.set_shader_parameter("at_height",level)
	slip.mesh.material.set_shader_parameter("rubbed",rubbed)
	var stroke := cos(TAU*7.5*actual)*.048
	var on := smoothstep(-.11,.012,rubbed)*(1.-take)
	var tip := base+Vector3(lerpf(.105,stroke,on),lerpf(-.086,(actual-.5)*.151,on),
		.0007+.081*(1.-on))
	var axis := AXIS.normalized()
	var across := axis.cross(Vector3.UP).normalized()
	pencil.transform = Transform3D(Basis(across,axis,across.cross(axis)),tip)
	var shoulder := Vector3(.132,1.013,.49)
	fist.wear_low(cuff,true)
	fist.fit_arm(arms[0],arms[1],hands.to_global(shoulder),hands.global_basis*Vector3(.75,-1.,.07))
	support.position = base
	support.rotation.x = slip.rotation.x
	var at := support.to_global(Vector3(-.127,-.098,.104))
	var left := hands.to_global(Vector3(-.155,1.013,.493))
	var length := left-at
	var pole := (hands.global_basis*Vector3(-.81,-1.,.18)).slide(length.normalized()).normalized()
	var elbow := at.lerp(left,.5)+pole*sqrt(maxf(.001,.228*.228-length.length_squared()*.25))
	Offer._join(arms[2],elbow,left)
	Offer._join(arms[3],at,elbow)
