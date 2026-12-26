extends Node3D
## The roof over the two north rooms, used for sleeping on hot nights.
## The bed and jars already belonged to the house. Fit the parapets,
## room and bedding to them so the player can walk among them.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Solid := preload("res://scripts/world/solid.gd")
const FLOOR := 3.345
const BED := Vector3(3.20,FLOOR,-7.40)
const WALL := 4.045
const MUMTI := Vector3(-3.30,FLOOR,-8.60)
const CREAM := Color(.79,.62,.42)
const RED := Color(.39,.035,.018)
const BLUE := Color(.028,.114,.177)
const GREEN := Color(.039,.165,.131)
const CLAY := Color(.49,.196,.108)
const YELLOW := Color(.812,.435,.106)
const MUD := Color(.19,.085,.036)
const SHORE := Rect2(-4.66,-9.565,9.32,4.51)

var bedclothes: Node3D


static func upstairs(at: Vector3) -> bool:
	return absf(at.y-FLOOR)<.12 and SHORE.grow(.044).has_point(Vector2(at.x,at.z))


func build() -> void:
	name = "NorthRoof"
	for z: float in [-9.93,-4.67]:
		Solid.box(self,Vector3(0,3.685,z),Vector3(10.40,.72,.338))
	for x: float in [-5.03,5.03]:
		Solid.box(self,Vector3(x,3.685,-7.30),Vector3(.338,.72,5.44))
	Solid.masonry(self,MUMTI+Vector3.UP*1.070,Vector3(1.75,2.14,1.75))
	Solid.box(self,BED+Vector3.UP*.236,Vector3(1.98,.472,1.02),deg_to_rad(82.))
	for pot in [[.30,-8.90,.235,.604],[.90,-9.3,.202,.448],[1.40,-8.95,.155,.358]]:
		Solid.post(self,Vector3(pot[0],FLOOR,pot[1]),pot[2],pot[3])
	Solid.box(self,Vector3(-.90,3.445,-6.62),Vector3(.29,.2,.885),deg_to_rad(40))
	# The sills, the room and the cot stay when the bedding is taken in.
	var fixed := Craft.new(182)
	_room(fixed)
	_finish(fixed)
	_kindling(fixed)
	fixed.hang(self,"BrickAndTimber",24.)
	var summer := Craft.new(904)
	_bed(summer)
	_dry(summer)
	bedclothes = summer.hang(self,"BeforeSupper",28.)


func _room(k: Craft) -> void:
	# A timber lintel, course of bricks under the cornice, worn red
	# bands round door level, and a pair of limewash lines on the sill.
	k.here = Transform3D(Basis.IDENTITY,MUMTI+Vector3(0,0,.884))
	for x: float in [-.61,.61]:
		k.box("painted",Vector3(x,.112,.003),Vector3(.48,.22,.016),MUD)
		k.box("matt",Vector3(x,.224,.012),Vector3(.47,.025,.019),CREAM)
	for x: float in [-.489,.489]:
		k.box("painted",Vector3(x,.908,.006),Vector3(.122,1.75,.057),GREEN)
		k.rod("painted",Vector3(x,.145,.039),Vector3(x,1.78,.039),.019,BLUE,8)
		for h: float in [.118,.218,1.61,1.69]:
			k.box("painted",Vector3(x,h,.03),Vector3(.156,.042,.067),GREEN*1.21)
	k.box("painted",Vector3(0,1.82,.014),Vector3(1.19,.164,.111),GREEN)
	for i in 13:
		var x := -.522+.087*i
		k.box("painted",Vector3(x,1.819,.071),Vector3(.049,.049,.016),YELLOW if i%2==0 else CREAM,Vector3(0,0,45))
		k.rod("painted",Vector3(x,1.82,.073),Vector3(x,1.82,.091),.012,RED,8)
	k.box("brickwork",Vector3(0,.043,.097),Vector3(1.14,.09,.32),Color(.78,.70,.61))
	for j in 2:
		var y := .069+.048*j
		k.box("matt",Vector3(0,y-.002*j,.255-.082*j),Vector3(1.13,.012,.018),CREAM)
	k.here = Transform3D(Basis.IDENTITY,MUMTI+Vector3(.885,0,0))*Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
	k.box("painted",Vector3(0,.11,.003),Vector3(1.75,.22,.016),MUD)
	k.box("matt",Vector3(0,.23,.01),Vector3(1.73,.025,.02),CREAM)
	k.box("timber",Vector3(0,1.53,.03),Vector3(1.33,.096,.064))
	for x: float in [-.43,-.16,.3,.52]:
		k.rod("timber",Vector3(x,1.51,.04),Vector3(x,1.53,.16),.021)
	k.set_at(Craft.place(-.43,1.52,.108),func() -> void: Things.on_peg(k,RED,.48,1.18))
	k.set_at(Craft.place(.31,1.52,.115),func() -> void: Things.on_peg(k,CREAM,.55,.89))
	k.here = Transform3D.IDENTITY


func _finish(k: Craft) -> void:
	# Brick coping along the far edge of the roof and a patch where
	# a pair of rain channels have been cleared in the mud plaster.
	for side: float in [-1,1]:
		for i in 20:
			var x := side*(.189+i*.244)
			k.box("brickwork",Vector3(x,4.066,-9.93),Vector3(.237,.057,.345),k.vary(.19,Color(.91,.78,.63)),
				Vector3(k.rng.randf_range(-.6,.8),k.rng.randf_range(-.9,1.1),0.),.009)
	for i in 17:
		var x := -4.62+i*.23
		k.box("matt",Vector3(x,3.372,-9.742),Vector3(.229,.064,.079),k.vary(.12,Color(.39,.218,.114)))
	for x: float in [-4.,1.93]:
		k.box("rust",Vector3(x,3.412,-9.756),Vector3(.197,.108,.05))
		k.box("matt",Vector3(x,3.415,-9.72),Vector3(.156,.057,.023),Color(.031,.021,.012))
	# Long tied reeds beside the string and a low woven mat.
	k.set_at(Craft.place(-2.93,FLOOR+.025,-6.13,Vector3(0,4,0)),func() -> void:
		Things.rug(k,Vector2(1.88,1.25),[BLUE,CREAM,RED,CREAM,GREEN,YELLOW,BLUE,YELLOW]))
	k.set_at(Craft.place(-4.54,FLOOR,-6.68,Vector3(-15,75,-6)),func() -> void: Things.broom(k))
	k.set_at(Craft.place(4.57,FLOOR,-5.45,Vector3(0,-12,0)),func() -> void: Things.bucket(k))
	Solid.post(self,Vector3(4.57,FLOOR,-5.45),.164,.32)


# The bundle is bound in two places and fits its collision volume.
func _kindling(k: Craft) -> void:
	k.here = Craft.place(-.90,FLOOR+.132,-6.62,Vector3(0,40.,0))
	for j in 28:
		var home := Vector3.RIGHT.rotated(Vector3.BACK,j*2.399)*sqrt(j/28.)*.095
		var stem := k.rng.randf_range(.011,.021)
		var a := home+Vector3.FORWARD*k.rng.randf_range(.32,.49)
		var b := home+Vector3.BACK*k.rng.randf_range(.31,.49)
		a.x += k.rng.randf_range(-.05,.074)
		b.y += k.rng.randf_range(-.01,.037)
		k.pole("twig",[a,home+Vector3.UP*.008,b],[stem,.92*stem,stem*.77],7,k.vary(.22,Color(.78,.76,.72)))
		k.rod("matt",b,b+Vector3.BACK*.003,stem*.71,k.vary(.16,CREAM),7)
	for z: float in [-.206,.194]:
		for j in 3:
			k.ring("rope",Vector3(.0,.004,z+.010*j),Vector3.FORWARD,.107,.0076,k.vary(.09),22,6)
		k.lump("rope",Vector3(.0,.115,z+.01),Vector3(.017,.013,.021))
		k.wire("rope",[Vector3(0,.123,z+.01),Vector3(-.03,.141,z-.021),Vector3(-.087,.087,z-.076)],.006)
	k.here = Transform3D.IDENTITY


func _bed(k: Craft) -> void:
	k.here = Transform3D(Basis(Vector3.UP,deg_to_rad(82.)), BED+Vector3.UP*.453)
	k.soft_box("cloth",Craft.place(.64,.073,0,Vector3(1,-4,1)),Vector3(.36,.158,.73),{"edge":.078,"cell":.054,"color":CREAM})
	for z: float in [-.32,-.285,.275,.31]:
		k.box("cloth",Vector3(.64-z*.08,.152-.014*z,z),Vector3(.245,.003,.013),BLUE,Vector3(1,-4,1))
	# The corner is over the rail, instead of clipping through it.
	var rows := []
	for j in 24:
		var t := j/23.
		var z := lerpf(-.39,.50,t)
		if j>=20:
			z += .069*(j-20.)
		var row := []
		for i in 14:
			var u := i/13.
			var rise := .009*sin(u*17.+t*4.)+.005*sin(t*23.-u)+.006*cos(t*9.+.47)
			row.append(Vector3(-.51+.48*u+.04*t,.038+rise-.139*maxf(0.,j-21),minf(z,.568+.012*cos(u*23.))))
		rows.append(row)
	k.sheet("quilted",rows,Color(.96,.86,.72),.018)
	k.set_at(Craft.place(-.27,.063,-.01,Vector3(0,-6,0)),func() -> void:
		Things.folded(k,[RED,CREAM,BLUE],Vector2(.35,.41)))
	k.here = Transform3D.IDENTITY


func _dry(k: Craft) -> void:
	# A tray of broken chillies, seed and skin separated by hand.
	k.here = Craft.place(-3.25,FLOOR+.041,-6.2,Vector3(0,-11,0))
	Things.basket(k,.30,.07)
	for i in 54:
		var turn := k.rng.randf()*TAU
		var pos := Vector3.RIGHT.rotated(Vector3.UP,turn)*(.223*sqrt(k.rng.randf()))
		pos.y += .023+k.rng.randf()*.021
		var angle := k.rng.randf()*TAU
		var tip := pos+Vector3.RIGHT.rotated(Vector3.UP,angle)*k.rng.randf_range(.048,.099)
		k.pole("matt",[pos,pos.lerp(tip,.51)+Vector3.UP*.013,tip],[.0115,.012,.002],5,k.vary(.29,RED.lerp(CLAY,k.rng.randf()*.67)))
		k.rod("matt",pos,pos.lerp(tip,-.15),.0034,k.vary(.23,YELLOW*.84))
	for i in 27:
		var seed := Vector3(k.rng.randf_range(.33,.51),.006,k.rng.randf_range(-.12,.105))
		k.lump("grain",seed,Vector3(.008,.003,.008),CREAM,5)
	k.set_at(Craft.place(.53,0,.05),func() -> void: Things.bowl(k,.135,"brassware"))
	k.here = Transform3D.IDENTITY
